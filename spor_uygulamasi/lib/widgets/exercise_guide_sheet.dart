import 'dart:async';
import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../models/assigned_exercise.dart';
import '../models/catalog_exercise.dart';
import '../services/exercise_database_service.dart';

/// Bir egzersize dokunulduğunda başlangıç/bitiş görsellerini döngüyle oynatarak
/// animasyonlu yapılış rehberi, hedef kaslar ve adım adım talimatları gösteren pencere.
class ExerciseGuideSheet extends StatefulWidget {
  final CatalogExercise exercise;
  final AssignedExercise? assigned;
  final String? targetDay;
  final VoidCallback? onAddPressed;

  const ExerciseGuideSheet({
    super.key,
    required this.exercise,
    this.assigned,
    this.targetDay,
    this.onAddPressed,
  });

  static Future<void> show(
    BuildContext context, {
    required CatalogExercise exercise,
    AssignedExercise? assigned,
    String? targetDay,
    VoidCallback? onAddPressed,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext sheetContext) {
        return ExerciseGuideSheet(
          exercise: exercise,
          assigned: assigned,
          targetDay: targetDay,
          onAddPressed: onAddPressed,
        );
      },
    );
  }

  @override
  State<ExerciseGuideSheet> createState() => _ExerciseGuideSheetState();
}

class _ExerciseGuideSheetState extends State<ExerciseGuideSheet> {
  late CatalogExercise _exercise;
  int _frameIndex = 0;
  bool _isPlaying = true;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _exercise = ExerciseDatabaseService.enrichExercise(widget.exercise);
    _startAnimationTimer();
    _ensureDatabaseLoaded();
  }

  Future<void> _ensureDatabaseLoaded() async {
    if (ExerciseDatabaseService.isLoaded) return;
    try {
      await ExerciseDatabaseService.loadExercises();
      if (!mounted) return;
      setState(() {
        _exercise = ExerciseDatabaseService.enrichExercise(widget.exercise);
      });
    } catch (e) {
      debugPrint('Egzersiz rehberi yüklenemedi: $e');
    }
  }

  void _startAnimationTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 1100), (_) {
      if (!mounted || !_isPlaying || _exercise.images.length < 2) {
        return;
      }
      setState(() {
        _frameIndex = (_frameIndex + 1) % _exercise.images.length;
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _togglePlayPause() {
    setState(() {
      _isPlaying = !_isPlaying;
    });
  }

  void _selectFrame(int index) {
    setState(() {
      _isPlaying = false;
      _frameIndex = index;
    });
  }

  Widget _buildBadge(String text, {Color bg = AppColors.primaryLight, Color fg = AppColors.primary}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }

  List<Widget> _buildMetadataBadges() {
    final List<Widget> badges = [];
    if (_exercise.region.isNotEmpty) {
      badges.add(_buildBadge(_exercise.region));
    }
    if (_exercise.level.isNotEmpty) {
      badges.add(
        _buildBadge(
          _exercise.level,
          bg: AppColors.background,
          fg: AppColors.textPrimary,
        ),
      );
    }
    if (_exercise.equipment.isNotEmpty) {
      badges.add(
        _buildBadge(
          _exercise.equipment,
          bg: AppColors.background,
          fg: AppColors.textSecondary,
        ),
      );
    }
    return badges;
  }

  List<Widget> _buildMuscleChips(List<String> muscles, {bool isPrimary = true}) {
    final List<Widget> chips = [];
    for (final String muscle in muscles) {
      chips.add(
        _buildBadge(
          muscle,
          bg: isPrimary ? AppColors.primaryLight : AppColors.background,
          fg: isPrimary ? AppColors.primary : AppColors.textSecondary,
        ),
      );
    }
    return chips;
  }

  List<Widget> _buildInstructionSteps() {
    final List<Widget> steps = [];
    for (int i = 0; i < _exercise.instructions.length; i++) {
      steps.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 11,
                backgroundColor: AppColors.primaryLight,
                child: Text(
                  '${i + 1}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _exercise.instructions[i],
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
    return steps;
  }

  @override
  Widget build(BuildContext context) {
    final double maxHeight = MediaQuery.of(context).size.height * 0.88;
    final List<String> images = _exercise.images;
    final int safeIndex = images.isEmpty ? 0 : (_frameIndex % images.length);
    final AssignedExercise? assigned = widget.assigned;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 8, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _exercise.name,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Kapat',
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Animasyonlu Görsel Oynatıcı Kartı
                    Container(
                      width: double.infinity,
                      height: 220,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: images.isEmpty
                          ? const Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.fitness_center,
                                    size: 42,
                                    color: AppColors.primary,
                                  ),
                                  SizedBox(height: 8),
                                  Text(
                                    'Bu hareket için görsel bulunamadı.',
                                    style: TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : AnimatedSwitcher(
                              duration: const Duration(milliseconds: 350),
                              child: Image.network(
                                ExerciseDatabaseService.imageUrl(
                                  images[safeIndex],
                                ),
                                key: ValueKey<String>(images[safeIndex]),
                                fit: BoxFit.contain,
                                width: double.infinity,
                                height: double.infinity,
                                loadingBuilder: (context, child, progress) {
                                  if (progress == null) return child;
                                  return const Center(
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                    ),
                                  );
                                },
                                errorBuilder: (context, error, stackTrace) {
                                  return const Center(
                                    child: Padding(
                                      padding: EdgeInsets.all(16),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.fitness_center,
                                            size: 42,
                                            color: AppColors.primary,
                                          ),
                                          SizedBox(height: 8),
                                          Text(
                                            'Önizleme yüklenemedi (internet bağlantınızı kontrol edin)',
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              color: AppColors.textSecondary,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                    ),

                    if (images.length >= 2) ...[
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          OutlinedButton.icon(
                            onPressed: _togglePlayPause,
                            icon: Icon(
                              _isPlaying ? Icons.pause : Icons.play_arrow,
                              size: 18,
                            ),
                            label: Text(_isPlaying ? 'Duraklat' : 'Oynat'),
                          ),
                          OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              backgroundColor: safeIndex == 0
                                  ? AppColors.primary
                                  : AppColors.surface,
                              foregroundColor: safeIndex == 0
                                  ? Colors.white
                                  : AppColors.textPrimary,
                            ),
                            onPressed: () => _selectFrame(0),
                            child: const Text('1. Başlangıç'),
                          ),
                          OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              backgroundColor: safeIndex == 1
                                  ? AppColors.primary
                                  : AppColors.surface,
                              foregroundColor: safeIndex == 1
                                  ? Colors.white
                                  : AppColors.textPrimary,
                            ),
                            onPressed: () => _selectFrame(1),
                            child: const Text('2. Bitiş'),
                          ),
                        ],
                      ),
                    ],

                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _buildMetadataBadges(),
                    ),

                    if (assigned != null) ...[
                      const SizedBox(height: 14),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Program Detayı • ${assigned.exercise.sets}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Geçen Hafta: ${assigned.lastWeekValue.toStringAsFixed(0)} ${assigned.exercise.unitLabel}  •  Hedef: ${assigned.targetValue.toStringAsFixed(0)} ${assigned.exercise.unitLabel}${assigned.isCompleted && assigned.currentValue != null ? '  •  Yapılan: ${assigned.currentValue!.toStringAsFixed(0)} ${assigned.exercise.unitLabel}' : ''}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    if (_exercise.primaryMuscles.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      const Text(
                        'Hedef Kas Grupları',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: _buildMuscleChips(
                          _exercise.primaryMuscles,
                          isPrimary: true,
                        ),
                      ),
                    ],

                    if (_exercise.secondaryMuscles.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      const Text(
                        'Yardımcı Kaslar',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: _buildMuscleChips(
                          _exercise.secondaryMuscles,
                          isPrimary: false,
                        ),
                      ),
                    ],

                    const SizedBox(height: 16),
                    const Text(
                      'Nasıl Yapılır?',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (_exercise.instructions.isEmpty)
                      const Text(
                        'Bu hareket için adım adım açıklama bulunmuyor. Kontrollü tempo ve doğru nefes ile uygulayın.',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      )
                    else
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: _buildInstructionSteps(),
                      ),

                    if (widget.onAddPressed != null) ...[
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 13),
                          ),
                          onPressed: () {
                            Navigator.pop(context);
                            widget.onAddPressed!();
                          },
                          icon: const Icon(Icons.add),
                          label: Text(
                            widget.targetDay != null
                                ? '${widget.targetDay} Gününe Ekle'
                                : 'Programa Ekle',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
