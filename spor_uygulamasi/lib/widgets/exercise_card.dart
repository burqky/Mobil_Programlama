import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../models/assigned_exercise.dart';
import 'exercise_guide_sheet.dart';

/// Günün programında aktif ve tamamlanan hareketleri gösteren kart widget'ı.
/// Karta dokunulduğunda hareketin animasyonlu yapılış rehberini açar.
class ExerciseCard extends StatelessWidget {
  final AssignedExercise item;
  // 2. Hafta PDF Syf 24: Parametre olarak Function tipi kullanımı
  final Function onActionPressed;

  const ExerciseCard({
    super.key,
    required this.item,
    required this.onActionPressed,
  });

  @override
  Widget build(BuildContext context) {
    // Henüz tamamlanmamış hareket kartı (Madde b: aktif listede gösterilir)
    if (!item.isCompleted) {
      return Card(
        margin: const EdgeInsets.only(bottom: 8),
        child: ListTile(
          onTap: () {
            ExerciseGuideSheet.show(
              context,
              exercise: item.exercise,
              assigned: item,
            );
          },
          leading: const Icon(
            Icons.play_circle_outline,
            color: AppColors.primary,
          ),
          title: Text(
            item.exercise.name,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          trailing: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              widgetOnAction();
            },
            icon: const Icon(Icons.check, size: 16),
            label: const Text('Tamamla'),
          ),
        ),
      );
    }

    // Tamamlanmış hareket kartı (3. Hafta PDF Syf 11: TextDecoration.lineThrough ile üstü çizili)
    final bool warn = item.hasPerformanceWarning;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: () {
          ExerciseGuideSheet.show(
            context,
            exercise: item.exercise,
            assigned: item,
          );
        },
        leading: Icon(
          warn ? Icons.warning_amber_rounded : Icons.check_circle,
          color: warn ? AppColors.error : AppColors.success,
        ),
        title: Text(
          item.exercise.name,
          style: const TextStyle(
            decoration: TextDecoration.lineThrough,
            color: AppColors.textSecondary,
          ),
        ),
        trailing: OutlinedButton(
          onPressed: () {
            widgetOnAction();
          },
          child: const Text('Tekrarla'),
        ),
      ),
    );
  }

  void widgetOnAction() {
    onActionPressed();
  }
}
