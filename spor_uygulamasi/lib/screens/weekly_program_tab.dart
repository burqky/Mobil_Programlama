import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../data/app_state_data.dart';
import '../models/assigned_exercise.dart';
import '../services/firebase_service.dart';
import '../widgets/day_selector_bar.dart';
import '../widgets/exercise_guide_sheet.dart';
import 'catalog_screen.dart';

class WeeklyProgramTab extends StatefulWidget {
  const WeeklyProgramTab({super.key});

  @override
  State<WeeklyProgramTab> createState() => _WeeklyProgramTabState();
}

class _WeeklyProgramTabState extends State<WeeklyProgramTab> {
  String _selectedDay = AppStateData.weekDays.first;

  Future<void> _openCatalogForDay() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CatalogScreen(targetDay: _selectedDay),
      ),
    );
    if (!mounted) return;
    setState(() {});
  }

  // Hedef ağırlık/süre düzenleme penceresi (5. Hafta PDF Syf 19: AlertDialog kalıbı)
  void _editTargetDialog(AssignedExercise item) {
    final lastWeekCtrl = TextEditingController(
      text: item.lastWeekValue.toStringAsFixed(0),
    );
    final targetCtrl = TextEditingController(
      text: item.targetValue.toStringAsFixed(0),
    );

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
            // 1. Hafta PDF Syf 95 & 2. Hafta PDF Syf 50-51: try - on FormatException catch - finally
            try {
              final double lw = double.parse(lastWeekCtrl.text.trim());
              final double tg = double.parse(targetCtrl.text.trim());
              setState(() {
                item.lastWeekValue = lw;
                item.targetValue = tg;
              });
              FirebaseService.updateAssignedExercise(item);
              Navigator.pop(dialogContext);
            } on FormatException catch (e) {
              debugPrint('Sayısal dönüşüm hatası: $e');
              final snackBar = SnackBar(
                duration: const Duration(seconds: 3),
                content: const Text('Lütfen geçerli bir sayı giriniz!'),
                backgroundColor: Colors.red,
                action: SnackBarAction(
                  textColor: Colors.white,
                  label: 'TAMAM',
                  onPressed: () {},
                ),
              );
              ScaffoldMessenger.of(context).showSnackBar(snackBar);
            } catch (e) {
              debugPrint('Beklenmeyen hata: $e');
            } finally {
              debugPrint('Hedef güncelleme kontrolü tamamlandı.');
            }
          },
          child: const Text('Kaydet'),
        );

        AlertDialog alert = AlertDialog(
          title: Text(item.exercise.name),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: lastWeekCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Geçen Hafta (${item.exercise.unitLabel})',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: targetCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Hedef (${item.exercise.unitLabel})',
                  border: const OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [iptalButonu, kaydetButonu],
        );

        return alert;
      },
    );
  }

  // 1. Hafta PDF Syf 40-42 (Uygulama-12): indexOf ve removeAt kullanarak silme
  void _deleteAssignedExercise(AssignedExercise item) {
    setState(() {
      final int index = AppStateData.assignedExercises.indexOf(item);
      if (index != -1) {
        AppStateData.assignedExercises.removeAt(index);
      }
    });
    FirebaseService.deleteAssignedExercise(item.id);
  }

  @override
  Widget build(BuildContext context) {
    // 1. Hafta PDF Syf 41 & 75: for-in döngüsü ve add() ile seçili günün listesini oluşturma
    List<AssignedExercise> dayExercises = [];
    for (AssignedExercise item in AppStateData.assignedExercises) {
      if (item.day == _selectedDay) {
        dayExercises.add(item);
      }
    }

    return Column(
      children: [
        // Yatay gün seçici (lib/widgets/day_selector_bar.dart)
        DaySelectorBar(
          days: AppStateData.weekDays,
          selectedDay: _selectedDay,
          onDaySelected: (String day) {
            setState(() {
              _selectedDay = day;
            });
          },
        ),

        // Üst aksiyon butonları (4. Hafta PDF: OutlinedButton, ElevatedButton.icon; 10. Hafta PDF: pushNamed)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.primary),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onPressed: () async {
                    await Navigator.pushNamed(context, '/catalog');
                    setState(() {});
                  },
                  child: const Text('Hareket Havuzu'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onPressed: _openCatalogForDay,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Güne Hareket Ekle'),
                ),
              ),
            ],
          ),
        ),

        // Seçili günün hareket listesi (6. Hafta PDF Syf 7-13: ListView.builder)
        Expanded(
          child: dayExercises.isEmpty
              ? const Center(
                  child: Text(
                    'Bu güne henüz hareket eklenmemiş.',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: dayExercises.length,
                  itemBuilder: (context, index) {
                    final item = dayExercises[index];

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
                        leading: CircleAvatar(
                          radius: 16,
                          backgroundColor: AppColors.background,
                          child: Text(
                            '${index + 1}',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        title: Text(
                          item.exercise.name,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit_outlined, size: 20),
                              onPressed: () => _editTargetDialog(item),
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.delete_outline,
                                size: 20,
                                color: AppColors.error,
                              ),
                              onPressed: () => _deleteAssignedExercise(item),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
