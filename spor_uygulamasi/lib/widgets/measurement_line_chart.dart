import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';

/// Vücut ölçümlerindeki ilerlemeyi net şekilde göstermek için
/// harici paket gerektirmeden Flutter'ın kendi `CustomPaint` & `Path`
/// (5. Hafta PDF) çizim yapısıyla oluşturulmuş çizgi grafik widget'ı.
class MeasurementLineChart extends StatelessWidget {
  final List<double> values;
  final List<String> labels;
  final String unit;

  const MeasurementLineChart({
    super.key,
    required this.values,
    required this.labels,
    required this.unit,
  });

  @override
  Widget build(BuildContext context) {
    if (values.isEmpty) {
      return const SizedBox(
        height: 170,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.show_chart_rounded,
                size: 36,
                color: AppColors.textSecondary,
              ),
              SizedBox(height: 8),
              Text(
                'Grafiği görmek için ilk ölçümünü ekle.',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 175,
          width: double.infinity,
          child: CustomPaint(
            painter: _LineChartPainter(
              values: values,
              labels: labels,
            ),
          ),
        ),
        if (values.length == 1)
          const Padding(
            padding: EdgeInsets.only(top: 4),
            child: Text(
              'Değişim çizgisi için en az 2 ölçüm ekleyin',
              style: TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
            ),
          ),
      ],
    );
  }
}

class _LineChartPainter extends CustomPainter {
  final List<double> values;
  final List<String> labels;

  const _LineChartPainter({
    required this.values,
    required this.labels,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const double leftPad = 42.0;
    const double rightPad = 18.0;
    const double topPad = 24.0;
    const double bottomPad = 26.0;

    final double chartWidth = size.width - leftPad - rightPad;
    final double chartHeight = size.height - topPad - bottomPad;
    if (chartWidth <= 0 || chartHeight <= 0 || values.isEmpty) {
      return;
    }

    double minVal = values.first;
    double maxVal = values.first;
    for (final double v in values) {
      if (v < minVal) minVal = v;
      if (v > maxVal) maxVal = v;
    }

    // Küçük değişimlerin bile net görünmesi için dinamik Y ekseni aralığı
    double minAxis;
    double maxAxis;
    if ((maxVal - minVal).abs() < 0.01) {
      minAxis = minVal - 1.0;
      maxAxis = maxVal + 1.0;
    } else {
      final double pad = (maxVal - minVal) * 0.18;
      minAxis = minVal - pad;
      maxAxis = maxVal + pad;
    }
    final double range = maxAxis - minAxis;

    // 1. Yatay ızgara çizgileri ve Y ekseni değerleri (3 seviye: üst, orta, alt)
    final Paint gridPaint = Paint()
      ..color = AppColors.border
      ..strokeWidth = 1.0;

    for (int i = 0; i <= 2; i++) {
      final double ratio = i / 2.0;
      final double y = topPad + chartHeight * ratio;
      canvas.drawLine(
        Offset(leftPad, y),
        Offset(leftPad + chartWidth, y),
        gridPaint,
      );

      final double axisVal = maxAxis - (range * ratio);
      _drawText(
        canvas,
        axisVal.toStringAsFixed(1),
        Offset(0, y - 7),
        maxWidth: leftPad - 6,
        alignRight: true,
        color: AppColors.textSecondary,
        fontSize: 10,
      );
    }

    // 2. Veri noktalarının ekran koordinatlarını hesapla
    final List<Offset> points = [];
    for (int i = 0; i < values.length; i++) {
      final double x = values.length == 1
          ? leftPad + (chartWidth / 2)
          : leftPad + (chartWidth * i / (values.length - 1));
      final double norm = (values[i] - minAxis) / range;
      final double y = topPad + chartHeight - (norm * chartHeight);
      points.add(Offset(x, y));
    }

    // 3. Çizgi ve alt dolgu alanı (2+ nokta olduğunda)
    if (points.length >= 2) {
      final Path linePath = Path()..moveTo(points.first.dx, points.first.dy);
      final Path areaPath = Path()
        ..moveTo(points.first.dx, topPad + chartHeight)
        ..lineTo(points.first.dx, points.first.dy);

      for (int i = 1; i < points.length; i++) {
        linePath.lineTo(points[i].dx, points[i].dy);
        areaPath.lineTo(points[i].dx, points[i].dy);
      }

      areaPath
        ..lineTo(points.last.dx, topPad + chartHeight)
        ..close();

      final Paint areaPaint = Paint()
        ..color = AppColors.primary.withValues(alpha: 0.12)
        ..style = PaintingStyle.fill;
      canvas.drawPath(areaPath, areaPaint);

      final Paint linePaint = Paint()
        ..color = AppColors.primary
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;
      canvas.drawPath(linePath, linePaint);
    }

    // 4. Noktalar, üstündeki değerler ve X ekseni tarih etiketleri
    final Paint dotOuterPaint = Paint()
      ..color = AppColors.primary
      ..style = PaintingStyle.fill;
    final Paint dotInnerPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    for (int i = 0; i < points.length; i++) {
      final Offset pt = points[i];
      canvas.drawCircle(pt, 5.0, dotOuterPaint);
      canvas.drawCircle(pt, 2.5, dotInnerPaint);

      // Nokta üstü sayısal değer
      _drawText(
        canvas,
        values[i].toStringAsFixed(1),
        Offset(pt.dx - 22, pt.dy - 19),
        maxWidth: 44,
        alignCenter: true,
        color: AppColors.textPrimary,
        fontSize: 11,
        fontWeight: FontWeight.bold,
      );

      // X ekseni etiketini çiz (taşmayı önlemek için uzun etiketleri kısalt)
      final String rawLabel = i < labels.length ? labels[i] : '';
      final String shortLabel =
          rawLabel.length > 9 ? '${rawLabel.substring(0, 8)}…' : rawLabel;
      _drawText(
        canvas,
        shortLabel,
        Offset(pt.dx - 30, topPad + chartHeight + 6),
        maxWidth: 60,
        alignCenter: true,
        color: AppColors.textSecondary,
        fontSize: 10,
      );
    }
  }

  void _drawText(
    Canvas canvas,
    String text,
    Offset offset, {
    required double maxWidth,
    required Color color,
    required double fontSize,
    FontWeight fontWeight = FontWeight.normal,
    bool alignCenter = false,
    bool alignRight = false,
  }) {
    final TextPainter tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: fontWeight,
        ),
      ),
      textAlign: alignCenter
          ? TextAlign.center
          : (alignRight ? TextAlign.right : TextAlign.left),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout(minWidth: maxWidth, maxWidth: maxWidth);
    tp.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(covariant _LineChartPainter oldDelegate) {
    return true;
  }
}
