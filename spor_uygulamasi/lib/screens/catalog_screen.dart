import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../data/app_state_data.dart';
import '../models/assigned_exercise.dart';
import '../models/catalog_exercise.dart';
import '../services/exercise_database_service.dart';
import '../services/firebase_service.dart';
import '../widgets/exercise_guide_sheet.dart';

class CatalogScreen extends StatefulWidget {
  final String? targetDay;

  const CatalogScreen({
    super.key,
    this.targetDay,
  });

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedFilterRegion = 'Tümü';
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _ensureLoaded();
  }

  Future<void> _ensureLoaded() async {
    if (ExerciseDatabaseService.isLoaded) return;
    setState(() => _isLoading = true);
    try {
      await ExerciseDatabaseService.loadExercises();
    } catch (e) {
      debugPrint('Hareket havuzu yüklenemedi: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool _isExerciseInDay(CatalogExercise exercise, String day) {
    for (final AssignedExercise item in AppStateData.assignedExercises) {
      if (item.day == day && item.exercise.id == exercise.id) {
        return true;
      }
    }
    return false;
  }

  void _addExerciseToDay(CatalogExercise exercise, String day) {
    if (_isExerciseInDay(exercise, day)) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 2),
            content: Text('${exercise.name} zaten $day gününde ekli.'),
            backgroundColor: AppColors.error,
          ),
        );
      return;
    }

    final AssignedExercise newItem = AssignedExercise.fromCatalog(
      id: 'asg_${DateTime.now().millisecondsSinceEpoch}',
      exercise: exercise,
      day: day,
    );
    setState(() {
      AppStateData.assignedExercises.add(newItem);
    });
    FirebaseService.addAssignedExercise(newItem);

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 3),
          content: Text('${exercise.name} $day gününe eklendi.'),
          backgroundColor: AppColors.success,
          action: SnackBarAction(
            textColor: Colors.white,
            label: 'TAMAM',
            onPressed: () {},
          ),
        ),
      );

    if (widget.targetDay != null) {
      Navigator.pop(context, true);
    }
  }

  // 5. Hafta PDF Syf 21-27: SimpleDialog ile gün seçerek programa ekleme
  void _handleAddPressed(CatalogExercise exercise) {
    if (widget.targetDay != null) {
      _addExerciseToDay(exercise, widget.targetDay!);
      return;
    }

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        final List<Widget> secenekler = [];
        for (final String day in AppStateData.weekDays) {
          secenekler.add(
            SimpleDialogOption(
              onPressed: () {
                Navigator.pop(dialogContext);
                _addExerciseToDay(exercise, day);
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text(
                  day,
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
              ),
            ),
          );
        }
        secenekler.add(
          SimpleDialogOption(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Padding(
              padding: EdgeInsets.symmetric(vertical: 4),
              child: Text(
                'İptal',
                style: TextStyle(
                  color: AppColors.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        );

        return SimpleDialog(
          title: const Text('Hangi Güne Eklensin?'),
          children: secenekler,
        );
      },
    );
  }

  // Yatay filtreleme butonlarını for döngüsü ile oluşturma
  List<Widget> _filtreButonlariniOlustur(List<String> filterOptions) {
    final List<Widget> butonlar = [];
    for (final String region in filterOptions) {
      final bool isSelected = _selectedFilterRegion == region;
      butonlar.add(
        Padding(
          padding: const EdgeInsets.only(right: 8.0),
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
              backgroundColor:
                  isSelected ? AppColors.primary : AppColors.surface,
              side: BorderSide(
                color: isSelected ? AppColors.primary : AppColors.border,
              ),
            ),
            onPressed: () {
              setState(() {
                _selectedFilterRegion = region;
              });
            },
            child: Text(
              region,
              style: TextStyle(
                color: isSelected ? Colors.white : AppColors.textPrimary,
                fontSize: 13,
              ),
            ),
          ),
        ),
      );
    }
    return butonlar;
  }

  @override
  Widget build(BuildContext context) {
    // 1. Hafta PDF: Spread (...) yerine for-in döngüsü ve add() kullanımı
    final List<String> filterOptions = ['Tümü'];
    for (final String bolge in AppStateData.targetRegions) {
      filterOptions.add(bolge);
    }

    final List<CatalogExercise> filteredCatalog =
        ExerciseDatabaseService.searchExercises(
      query: _searchQuery,
      region: _selectedFilterRegion,
    );

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text(
          widget.targetDay != null
              ? '${widget.targetDay} • Hareket Ekle'
              : 'Hareket Havuzu',
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _searchController,
                onChanged: (String value) {
                  setState(() {
                    _searchQuery = value;
                  });
                },
                decoration: InputDecoration(
                  labelText: 'Hareket Ara',
                  hintText: 'Örn: Bench Press, Göğüs, Dambıl...',
                  prefixIcon: const Icon(Icons.search),
                  border: const OutlineInputBorder(),
                  isDense: true,
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          tooltip: 'Temizle',
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {
                              _searchQuery = '';
                            });
                          },
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 12),

              // Yatay bölge filtreleme çubuğu (6. Hafta PDF: ListView Axis.horizontal)
              SizedBox(
                height: 38,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: _filtreButonlariniOlustur(filterOptions),
                ),
              ),
              const SizedBox(height: 10),

              Text(
                _isLoading
                    ? 'Hareket veritabanı yükleniyor...'
                    : '${filteredCatalog.length} hareket bulundu (detay için dokunun)',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),

              // Egzersiz listesi (6. Hafta PDF Syf 7-13: ListView.builder)
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : filteredCatalog.isEmpty
                        ? const Center(
                            child: Text(
                              'Aramanızla eşleşen hareket bulunamadı.',
                              style: TextStyle(color: AppColors.textSecondary),
                            ),
                          )
                        : ListView.builder(
                            itemCount: filteredCatalog.length,
                            itemBuilder: (context, index) {
                              final CatalogExercise item =
                                  filteredCatalog[index];
                              final String equipText = item.equipment.isNotEmpty
                                  ? ' • ${item.equipment}'
                                  : '';
                              final bool alreadyInTargetDay =
                                  widget.targetDay != null &&
                                      _isExerciseInDay(item, widget.targetDay!);

                              return Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                child: ListTile(
                                  onTap: () {
                                    ExerciseGuideSheet.show(
                                      context,
                                      exercise: item,
                                      targetDay: widget.targetDay,
                                      isAlreadyAdded: alreadyInTargetDay,
                                      onAddPressed: () =>
                                          _handleAddPressed(item),
                                    );
                                  },
                                  leading: CircleAvatar(
                                    radius: 18,
                                    backgroundColor: AppColors.primaryLight,
                                    child: const Icon(
                                      Icons.play_circle_outline,
                                      color: AppColors.primary,
                                      size: 20,
                                    ),
                                  ),
                                  title: Text(
                                    item.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  subtitle: Text(
                                    '${item.region}$equipText • ${item.level}',
                                    style: const TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 12,
                                    ),
                                  ),
                                  trailing: IconButton(
                                    tooltip: alreadyInTargetDay
                                        ? '${widget.targetDay} gününde ekli'
                                        : (widget.targetDay != null
                                            ? '${widget.targetDay} gününe ekle'
                                            : 'Programa ekle'),
                                    icon: Icon(
                                      alreadyInTargetDay
                                          ? Icons.check_circle
                                          : Icons.add_circle_outline,
                                      color: alreadyInTargetDay
                                          ? AppColors.success
                                          : AppColors.primary,
                                    ),
                                    onPressed: () => _handleAddPressed(item),
                                  ),
                                ),
                              );
                            },
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
