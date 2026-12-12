import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../data/app_state_data.dart';
import '../models/body_measurement.dart';
import '../services/firebase_service.dart';
import '../widgets/measurement_line_chart.dart';
import '../widgets/measurement_metric_card.dart';

class MeasurementsTab extends StatefulWidget {
  const MeasurementsTab({super.key});

  @override
  State<MeasurementsTab> createState() => _MeasurementsTabState();
}

class _MeasurementsTabState extends State<MeasurementsTab> {
  String _selectedMetric = 'Kilo';
  // Tıklanarak detayları açılan ölçüm kayıtlarının ID listesi (1. Hafta PDF: List, indexOf, add, removeAt)
  final List<String> _expandedMeasurementIds = [];

  void _showAddMeasurementDialog() {
    final measurements = AppStateData.bodyMeasurements;
    final String defaultLabel = measurements.isEmpty
        ? 'Başlangıç'
        : '${measurements.length + 1}. Ölçüm';
    final dateController = TextEditingController(text: defaultLabel);
    final weightController = TextEditingController();
    final fatController = TextEditingController();
    final armController = TextEditingController();
    final waistController = TextEditingController();

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        Widget iptalButonu = TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('İptal'),
        );

        Widget kaydetButonu = ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
          ),
          onPressed: () {
            double weight = 0;
            double fat = 0;
            double arm = 0;
            double waist = 0;

            // 1. Hafta PDF Syf 95 & 2. Hafta PDF Syf 50-51: try - on FormatException catch - finally
            try {
              weight = double.parse(weightController.text.trim());
              fat = double.parse(fatController.text.trim());
              arm = double.parse(armController.text.trim());
              waist = double.parse(waistController.text.trim());
              if (weight <= 0 ||
                  fat < 0 ||
                  fat > 70 ||
                  arm <= 0 ||
                  waist <= 0) {
                throw const FormatException('Geçersiz ölçüm aralığı');
              }
            } on FormatException catch (e) {
              debugPrint('Ölçüm sayısal dönüşüm hatası: $e');
              final hataSnackBar = SnackBar(
                duration: const Duration(seconds: 3),
                content: const Text(
                  'Lütfen tüm ölçüm alanlarına geçerli bir sayı girin.',
                ),
                backgroundColor: Colors.red,
                action: SnackBarAction(
                  textColor: Colors.white,
                  label: 'TAMAM',
                  onPressed: () {},
                ),
              );
              ScaffoldMessenger.of(context).showSnackBar(hataSnackBar);
              return;
            } catch (e) {
              debugPrint('Beklenmeyen hata: $e');
              return;
            } finally {
              debugPrint('Ölçüm doğrulama işlemi tamamlandı.');
            }

            final newMeasurement = BodyMeasurement(
              id: 'm_${DateTime.now().millisecondsSinceEpoch}',
              dateLabel: dateController.text.trim().isEmpty
                  ? defaultLabel
                  : dateController.text.trim(),
              weight: weight,
              fatRatio: fat,
              armCircumference: arm,
              waistCircumference: waist,
            );
            setState(() {
              AppStateData.bodyMeasurements.add(newMeasurement);
              AppStateData.userProfile?.weightKg = weight;
            });
            FirebaseService.addBodyMeasurement(newMeasurement);
            Navigator.pop(dialogContext);

            final snackBar = SnackBar(
              duration: const Duration(seconds: 3),
              content: const Text('Yeni vücut ölçümü kaydedildi.'),
              backgroundColor: AppColors.success,
              action: SnackBarAction(
                textColor: Colors.white,
                label: 'TAMAM',
                onPressed: () {},
              ),
            );
            ScaffoldMessenger.of(context).showSnackBar(snackBar);
          },
          child: const Text('Kaydet'),
        );

        // 5. Hafta PDF Syf 19 & 6. Hafta PDF Syf 2: AlertDialog içinde ListView
        AlertDialog alert = AlertDialog(
          title: const Text(
            'Yeni Ölçüm Ekle',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          content: SizedBox(
            width: 300,
            height: 310,
            child: ListView(
              children: [
                TextField(
                  controller: dateController,
                  decoration: const InputDecoration(
                    labelText: 'Dönem / Tarih',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: weightController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Kilo (kg)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: fatController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Yağ Oranı (%)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: armController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Kol Çevresi (cm)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: waistController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Bel Çevresi (cm)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [iptalButonu, kaydetButonu],
        );

        return alert;
      },
    );
  }

  // 1. Hafta PDF Syf 64-65: switch-case yerine if - else if - else yapısı
  double _getMetricValue(BodyMeasurement m) {
    if (_selectedMetric == 'Yağ Oranı') {
      return m.fatRatio;
    } else if (_selectedMetric == 'Kol') {
      return m.armCircumference;
    } else if (_selectedMetric == 'Bel') {
      return m.waistCircumference;
    } else {
      return m.weight;
    }
  }

  String _getMetricUnit() {
    if (_selectedMetric == 'Kilo') return 'kg';
    if (_selectedMetric == 'Yağ Oranı') return '%';
    return 'cm';
  }

  void _deleteMeasurement(BodyMeasurement m) {
    setState(() {
      final int idx =
          AppStateData.bodyMeasurements.indexWhere((item) => item.id == m.id);
      if (idx != -1) {
        AppStateData.bodyMeasurements.removeAt(idx);
      }
      final int expIdx = _expandedMeasurementIds.indexOf(m.id);
      if (expIdx != -1) {
        _expandedMeasurementIds.removeAt(expIdx);
      }
    });
    FirebaseService.deleteBodyMeasurement(m.id);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 2),
        content: Text('${m.dateLabel} ölçümü silindi.'),
        backgroundColor: AppColors.primary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final measurements = AppStateData.bodyMeasurements;
    final BodyMeasurement? latest =
        measurements.isNotEmpty ? measurements.last : null;

    final List<double> metricValues = [];
    final List<String> dateLabels = [];
    for (final BodyMeasurement m in measurements) {
      metricValues.add(_getMetricValue(m));
      dateLabels.add(m.dateLabel);
    }

    String trendText = '';
    Color trendColor = AppColors.textSecondary;
    if (metricValues.length >= 2) {
      final double diff = metricValues.last - metricValues.first;
      final String sign = diff >= 0 ? '+' : '';
      trendText = '$sign${diff.toStringAsFixed(1)} ${_getMetricUnit()}';
      final bool isDownGoal =
          _selectedMetric == 'Yağ Oranı' || _selectedMetric == 'Bel';
      if (diff.abs() < 0.05) {
        trendColor = AppColors.textSecondary;
      } else if (isDownGoal) {
        trendColor = diff < 0 ? AppColors.success : AppColors.error;
      } else if (_selectedMetric == 'Kol') {
        trendColor = diff > 0 ? AppColors.success : AppColors.error;
      } else {
        trendColor = AppColors.primary;
      }
    }

    // 1. Hafta PDF: Spread (...) yerine for-in ve add() ile liste elemanlarını oluşturma
    List<Widget> sayfaElemanlari = [];

    sayfaElemanlari.add(
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'Güncel Ölçümlerim',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            onPressed: _showAddMeasurementDialog,
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Yeni Ölçüm'),
          ),
        ],
      ),
    );
    sayfaElemanlari.add(const SizedBox(height: 12));

    // Taşmayı önleyen esnek 2x2 metrik kart düzeni
    sayfaElemanlari.add(
      Column(
        children: [
          Row(
            children: [
              Expanded(
                child: MeasurementMetricCard(
                  title: 'Kilo',
                  value: latest != null
                      ? '${latest.weight.toStringAsFixed(1)} kg'
                      : '-',
                  icon: Icons.monitor_weight_outlined,
                  isSelected: _selectedMetric == 'Kilo',
                  onTap: () => setState(() => _selectedMetric = 'Kilo'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: MeasurementMetricCard(
                  title: 'Yağ Oranı',
                  value: latest != null
                      ? '%${latest.fatRatio.toStringAsFixed(1)}'
                      : '-',
                  icon: Icons.percent_outlined,
                  isSelected: _selectedMetric == 'Yağ Oranı',
                  onTap: () => setState(() => _selectedMetric = 'Yağ Oranı'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: MeasurementMetricCard(
                  title: 'Kol',
                  value: latest != null
                      ? '${latest.armCircumference.toStringAsFixed(1)} cm'
                      : '-',
                  icon: Icons.fitness_center_outlined,
                  isSelected: _selectedMetric == 'Kol',
                  onTap: () => setState(() => _selectedMetric = 'Kol'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: MeasurementMetricCard(
                  title: 'Bel',
                  value: latest != null
                      ? '${latest.waistCircumference.toStringAsFixed(1)} cm'
                      : '-',
                  icon: Icons.straighten_outlined,
                  isSelected: _selectedMetric == 'Bel',
                  onTap: () => setState(() => _selectedMetric = 'Bel'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
    sayfaElemanlari.add(const SizedBox(height: 16));

    // Çizgi Grafiği Kartı (CustomPaint ile yerli çizgi grafik)
    sayfaElemanlari.add(
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    '$_selectedMetric Değişim Grafiği (${_getMetricUnit()})',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                if (trendText.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      trendText,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: trendColor,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            MeasurementLineChart(
              values: metricValues,
              labels: dateLabels,
              unit: _getMetricUnit(),
            ),
          ],
        ),
      ),
    );
    sayfaElemanlari.add(const SizedBox(height: 16));

    sayfaElemanlari.add(
      const Text(
        'Ölçüm Geçmişi',
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.bold,
          color: AppColors.textPrimary,
        ),
      ),
    );
    sayfaElemanlari.add(const SizedBox(height: 8));

    if (measurements.isEmpty) {
      sayfaElemanlari.add(
        const Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Henüz kayıtlı vücut ölçümü bulunmuyor.',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
        ),
      );
    } else {
      // 1. Hafta PDF Syf 41-42: measurements.reversed ile ters sırada listeleme
      for (BodyMeasurement m in measurements.reversed) {
        final int expandedIdx = _expandedMeasurementIds.indexOf(m.id);
        final bool isExpanded = expandedIdx != -1;

        sayfaElemanlari.add(
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              onTap: () {
                setState(() {
                  if (isExpanded) {
                    _expandedMeasurementIds.removeAt(expandedIdx);
                  } else {
                    _expandedMeasurementIds.add(m.id);
                  }
                });
              },
              leading: const Icon(
                Icons.calendar_month_outlined,
                color: AppColors.primary,
              ),
              title: Text(
                m.dateLabel,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              subtitle: isExpanded
                  ? Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        'Kilo: ${m.weight} kg  •  Yağ: %${m.fatRatio}\nKol: ${m.armCircumference} cm  |  Bel: ${m.waistCircumference} cm',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    )
                  : null,
              isThreeLine: isExpanded,
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.delete_outline,
                      size: 20,
                      color: AppColors.error,
                    ),
                    onPressed: () => _deleteMeasurement(m),
                  ),
                  Icon(
                    isExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),
          ),
        );
      }
    }

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: ListView(
        children: sayfaElemanlari,
      ),
    );
  }
}
