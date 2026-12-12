import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../data/app_state_data.dart';
import '../models/diet_meal.dart';
import '../models/food_item.dart';
import '../services/firebase_service.dart';
import '../services/food_database_service.dart';
import '../widgets/day_selector_bar.dart';

/// Diyet Takibi Sekmesi:
/// Projenin sade açık/mavi teması ve ders PDF kalıplarıyla (DaySelectorBar, Card/ListTile,
/// StreamBuilder, AlertDialog + try-catch doğrulama) uyumlu olarak hazırlanmıştır.
class DietTab extends StatefulWidget {
  const DietTab({super.key});

  @override
  State<DietTab> createState() => _DietTabState();
}

class _DietTabState extends State<DietTab> {
  String _selectedDay = AppStateData.weekDays.first;
  String _selectedMealType = 'Tümü';
  // Tıklanarak makro detayları açılan öğünlerin ID listesi (1. Hafta PDF: List, indexOf, add, removeAt)
  final List<String> _expandedMealIds = [];

  @override
  void initState() {
    super.initState();
    _selectedDay = AppStateData.todayName;
  }

  // Günlük kalori hedefini güncelleme penceresi
  void _showCalorieGoalDialog() {
    final calorieCtrl = TextEditingController(
      text: AppStateData.dailyCalorieGoal.toString(),
    );
    final waterCtrl = TextEditingController(
      text: AppStateData.dailyWaterGoal.toString(),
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
            try {
              final int newCal = int.parse(calorieCtrl.text.trim());
              final int newWater = int.parse(waterCtrl.text.trim());
              if (newCal <= 0 || newWater <= 0) {
                return;
              }
              setState(() {
                AppStateData.dailyCalorieGoal = newCal;
                AppStateData.dailyWaterGoal = newWater;
              });
              FirebaseService.updateDietGoals(
                dailyCalorieGoal: AppStateData.dailyCalorieGoal,
                dailyWaterGoal: AppStateData.dailyWaterGoal,
                waterGlassesByDay: AppStateData.waterGlassesByDay,
              );
              Navigator.pop(dialogContext);

              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  duration: Duration(seconds: 2),
                  content: Text('Günlük diyet hedefleri güncellendi.'),
                  backgroundColor: AppColors.success,
                ),
              );
            } on FormatException catch (e) {
              debugPrint('Hedef sayısal dönüşüm hatası: $e');
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  duration: Duration(seconds: 3),
                  content: Text('Lütfen geçerli tam sayılar giriniz!'),
                  backgroundColor: AppColors.error,
                ),
              );
            } catch (e) {
              debugPrint('Beklenmeyen hata: $e');
            } finally {
              debugPrint('Diyet hedefi güncelleme kontrolü tamamlandı.');
            }
          },
          child: const Text('Kaydet'),
        );

        return AlertDialog(
          title: const Text(
            'Günlük Hedefleri Düzenle',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: calorieCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Günlük Kalori Hedefi (kcal)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: waterCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Günlük Su Hedefi (Bardak)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [iptalButonu, kaydetButonu],
        );
      },
    );
  }

  void _showMealFormDialog({DietMeal? editingMeal}) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return OgunFormDialog(
          selectedDay: _selectedDay,
          editingMeal: editingMeal,
          onSaved: () {
            setState(() {});
          },
        );
      },
    );
  }

  void _toggleMealCompleted(DietMeal meal, bool? value) {
    setState(() {
      meal.isCompleted = value ?? !meal.isCompleted;
    });
    FirebaseService.updateDietMeal(meal);
  }

  void _deleteMeal(DietMeal meal) {
    setState(() {
      final int idx = AppStateData.dietMeals.indexWhere((m) => m.id == meal.id);
      if (idx != -1) {
        AppStateData.dietMeals.removeAt(idx);
      }
    });
    FirebaseService.deleteDietMeal(meal.id);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 2),
        content: Text('${meal.name} silindi.'),
        backgroundColor: AppColors.primary,
      ),
    );
  }

  void _changeWaterCount(int delta) {
    final int current = AppStateData.waterGlassesByDay[_selectedDay] ?? 0;
    final int next = current + delta;
    if (next < 0 || next > 30) return;

    setState(() {
      AppStateData.waterGlassesByDay[_selectedDay] = next;
    });
    FirebaseService.updateDietGoals(
      dailyCalorieGoal: AppStateData.dailyCalorieGoal,
      dailyWaterGoal: AppStateData.dailyWaterGoal,
      waterGlassesByDay: AppStateData.waterGlassesByDay,
    );
  }

  List<Widget> _filtreButonlariniOlustur() {
    List<String> filterOptions = ['Tümü'];
    for (String type in AppStateData.mealTypes) {
      filterOptions.add(type);
    }

    List<Widget> butonlar = [];
    for (String option in filterOptions) {
      final bool isSelected = _selectedMealType == option;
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
                _selectedMealType = option;
              });
            },
            child: Text(
              option,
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

  Widget _makroSutunu(String baslik, double gram, Color renk) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          children: [
            Text(
              baslik,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '${gram.toStringAsFixed(0)} g',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: renk,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDietContent(List<DietMeal> dayMeals) {
    int consumedCalories = 0;
    double totalProtein = 0;
    double totalCarbs = 0;
    double totalFat = 0;

    for (DietMeal meal in dayMeals) {
      if (meal.isCompleted) {
        consumedCalories += meal.calories;
        totalProtein += meal.protein;
        totalCarbs += meal.carbs;
        totalFat += meal.fat;
      }
    }

    final int calorieGoal = AppStateData.dailyCalorieGoal;
    final int remaining = calorieGoal - consumedCalories;
    final bool isOver = remaining < 0;
    double progress = calorieGoal > 0 ? consumedCalories / calorieGoal : 0.0;
    if (progress > 1.0) {
      progress = 1.0;
    }

    final int waterCount = AppStateData.waterGlassesByDay[_selectedDay] ?? 0;

    List<DietMeal> filteredMeals = [];
    for (DietMeal meal in dayMeals) {
      if (_selectedMealType == 'Tümü' || meal.mealType == _selectedMealType) {
        filteredMeals.add(meal);
      }
    }

    List<Widget> listeElemanlari = [];

    // 1. Günlük Kalori ve Makro Özeti Kartı
    listeElemanlari.add(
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
                const Text(
                  'Günlük Kalori Özeti',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                TextButton.icon(
                  onPressed: _showCalorieGoalDialog,
                  icon: const Icon(Icons.tune, size: 16),
                  label: const Text('Hedef'),
                ),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '$consumedCalories / $calorieGoal kcal',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
                Text(
                  isOver
                      ? '${remaining.abs()} kcal aşıldı'
                      : '$remaining kcal kaldı',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isOver ? AppColors.error : AppColors.success,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                backgroundColor: AppColors.primaryLight,
                color: isOver ? AppColors.error : AppColors.primary,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _makroSutunu('Protein', totalProtein, AppColors.primary),
                const SizedBox(width: 8),
                _makroSutunu('Karbonhidrat', totalCarbs, AppColors.success),
                const SizedBox(width: 8),
                _makroSutunu('Yağ', totalFat, AppColors.textPrimary),
              ],
            ),
          ],
        ),
      ),
    );
    listeElemanlari.add(const SizedBox(height: 12));

    // 2. Su Tüketimi Kartı
    listeElemanlari.add(
      Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.water_drop_outlined,
                  color: AppColors.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Su Tüketimi',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      '$waterCount / ${AppStateData.dailyWaterGoal} Bardak',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Azalt',
                icon: const Icon(
                  Icons.remove_circle_outline,
                  color: AppColors.textSecondary,
                ),
                onPressed: () => _changeWaterCount(-1),
              ),
              IconButton(
                tooltip: 'Artır',
                icon: const Icon(
                  Icons.add_circle_outline,
                  color: AppColors.primary,
                ),
                onPressed: () => _changeWaterCount(1),
              ),
            ],
          ),
        ),
      ),
    );
    listeElemanlari.add(const SizedBox(height: 14));

    // 3. Öğün Başlığı ve Öğün Ekle Butonu
    listeElemanlari.add(
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Expanded(
            child: Text(
              'Günün Öğünleri',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            onPressed: () => _showMealFormDialog(),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Öğün Ekle'),
          ),
        ],
      ),
    );
    listeElemanlari.add(const SizedBox(height: 10));

    // 4. Öğün Türü Filtreleme Çubuğu
    listeElemanlari.add(
      SizedBox(
        height: 38,
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: _filtreButonlariniOlustur(),
        ),
      ),
    );
    listeElemanlari.add(const SizedBox(height: 12));

    // 5. Öğün Listesi
    if (filteredMeals.isEmpty) {
      listeElemanlari.add(
        const Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Bu gün için kayıtlı öğün bulunmuyor.',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
        ),
      );
    } else {
      for (DietMeal meal in filteredMeals) {
        final int expandedIdx = _expandedMealIds.indexOf(meal.id);
        final bool isExpanded = expandedIdx != -1;

        listeElemanlari.add(
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              onTap: () {
                setState(() {
                  if (isExpanded) {
                    _expandedMealIds.removeAt(expandedIdx);
                  } else {
                    _expandedMealIds.add(meal.id);
                  }
                });
              },
              leading: Checkbox(
                value: meal.isCompleted,
                activeColor: AppColors.primary,
                onChanged: (bool? val) => _toggleMealCompleted(meal, val),
              ),
              title: Text(
                meal.name,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  decoration: meal.isCompleted
                      ? TextDecoration.lineThrough
                      : TextDecoration.none,
                  color: meal.isCompleted
                      ? AppColors.textSecondary
                      : AppColors.textPrimary,
                ),
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  isExpanded
                      ? '${meal.mealType} • ${meal.calories} kcal\n${meal.macroSummary}'
                      : '${meal.mealType} • ${meal.calories} kcal',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              isThreeLine: isExpanded,
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.edit_outlined,
                      size: 20,
                      color: AppColors.primary,
                    ),
                    onPressed: () => _showMealFormDialog(editingMeal: meal),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.delete_outline,
                      size: 20,
                      color: AppColors.error,
                    ),
                    onPressed: () => _deleteMeal(meal),
                  ),
                ],
              ),
            ),
          ),
        );
      }
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: listeElemanlari,
    );
  }

  @override
  Widget build(BuildContext context) {
    final Stream<QuerySnapshot<Map<String, dynamic>>>? stream =
        FirebaseService.dietMealsStream(_selectedDay);

    return Column(
      children: [
        // Yatay gün seçici (WeeklyProgramTab ile ortak)
        DaySelectorBar(
          days: AppStateData.weekDays,
          selectedDay: _selectedDay,
          onDaySelected: (String day) {
            setState(() {
              _selectedDay = day;
            });
          },
        ),

        // 10. Hafta PDF 3.3.7: Firebase bağlıysa StreamBuilder ile anlık dinleme, değilse yerel liste
        Expanded(
          child: stream != null
              ? StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: stream,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting &&
                        !snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final List<DietMeal> mealsFromDb = [];
                    if (snapshot.hasData) {
                      for (final doc in snapshot.data!.docs) {
                        mealsFromDb.add(
                          DietMeal.fromMap(doc.data(), docId: doc.id),
                        );
                      }
                      mealsFromDb.sort(
                        (a, b) => a.createdAtMs.compareTo(b.createdAtMs),
                      );
                    }
                    return _buildDietContent(mealsFromDb);
                  },
                )
              : _buildDietContent(
                  AppStateData.dietMeals
                      .where((m) => m.day == _selectedDay)
                      .toList(),
                ),
        ),
      ],
    );
  }
}

/// 4. Hafta PDF Syf 24: Öğün ekleme ve düzenleme formu için bağımsız StatefulWidget
class OgunFormDialog extends StatefulWidget {
  final String selectedDay;
  final DietMeal? editingMeal;
  final Function onSaved;

  const OgunFormDialog({
    super.key,
    required this.selectedDay,
    this.editingMeal,
    required this.onSaved,
  });

  @override
  State<OgunFormDialog> createState() => _OgunFormDialogState();
}

class _OgunFormDialogState extends State<OgunFormDialog> {
  late TextEditingController _searchController;
  late TextEditingController _gramsController;
  late TextEditingController _nameController;
  late TextEditingController _calorieController;
  late TextEditingController _proteinController;
  late TextEditingController _carbController;
  late TextEditingController _fatController;
  String _selectedMealType = AppStateData.mealTypes.first;

  List<FoodItem> _searchResults = [];
  FoodItem? _selectedFood;
  double _selectedMultiplier = 1.0;

  @override
  void initState() {
    super.initState();
    final editing = widget.editingMeal;
    final bool isEditing = editing != null;

    _searchController = TextEditingController();
    _gramsController = TextEditingController();
    _nameController = TextEditingController(text: isEditing ? editing.name : '');
    _calorieController = TextEditingController(
      text: isEditing ? editing.calories.toString() : '450',
    );
    _proteinController = TextEditingController(
      text: isEditing ? editing.protein.toStringAsFixed(0) : '30',
    );
    _carbController = TextEditingController(
      text: isEditing ? editing.carbs.toStringAsFixed(0) : '45',
    );
    _fatController = TextEditingController(
      text: isEditing ? editing.fat.toStringAsFixed(0) : '15',
    );
    _selectedMealType =
        isEditing ? editing.mealType : AppStateData.mealTypes.first;

    FoodDatabaseService.loadFoods();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _gramsController.dispose();
    _nameController.dispose();
    _calorieController.dispose();
    _proteinController.dispose();
    _carbController.dispose();
    _fatController.dispose();
    super.dispose();
  }

  Future<void> _onSearchChanged(String query) async {
    if (query.trim().isEmpty) {
      if (!mounted) return;
      setState(() {
        _searchResults = [];
      });
      return;
    }

    final List<FoodItem> matches = await FoodDatabaseService.searchFoods(
      query,
      limit: 5,
    );
    if (!mounted) return;
    setState(() {
      _searchResults = matches;
    });
  }

  void _selectFood(FoodItem food) {
    setState(() {
      _selectedFood = food;
      _selectedMultiplier = 1.0;
      _searchResults = [];
      _searchController.text = food.name;
      _nameController.text = food.name;
      _selectedMealType = food.defaultMealType;
      _applyFoodGrams(food.portionGrams, updateGramsField: true);
    });
  }

  void _clearSelectedFood() {
    setState(() {
      _selectedFood = null;
      _selectedMultiplier = 1.0;
      _searchResults = [];
      _searchController.clear();
      _gramsController.clear();
    });
  }

  void _applyFoodGrams(double grams, {bool updateGramsField = false}) {
    final FoodItem? food = _selectedFood;
    if (food == null || grams <= 0) return;

    if (updateGramsField) {
      _gramsController.text = grams.toStringAsFixed(0);
    }
    _calorieController.text = food.caloriesForGrams(grams).toString();
    _proteinController.text = food.proteinForGrams(grams).toStringAsFixed(0);
    _carbController.text = food.carbsForGrams(grams).toStringAsFixed(0);
    _fatController.text = food.fatForGrams(grams).toStringAsFixed(0);
  }

  List<Widget> _porsiyonButonlari(FoodItem food) {
    const List<double> multipliers = [0.5, 1.0, 1.5, 2.0];
    const List<String> labels = ['0.5x', '1 Porsiyon', '1.5x', '2x'];

    final List<Widget> butonlar = [];
    for (int i = 0; i < multipliers.length; i++) {
      final double mult = multipliers[i];
      final bool isSelected = (_selectedMultiplier - mult).abs() < 0.01;
      butonlar.add(
        OutlinedButton(
          style: OutlinedButton.styleFrom(
            backgroundColor: isSelected ? AppColors.primary : Colors.white,
            side: BorderSide(
              color: isSelected ? AppColors.primary : AppColors.border,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            minimumSize: const Size(0, 32),
          ),
          onPressed: () {
            setState(() {
              _selectedMultiplier = mult;
              _applyFoodGrams(
                food.portionGrams * mult,
                updateGramsField: true,
              );
            });
          },
          child: Text(
            labels[i],
            style: TextStyle(
              fontSize: 12,
              color: isSelected ? Colors.white : AppColors.textPrimary,
            ),
          ),
        ),
      );
    }
    return butonlar;
  }

  List<Widget> _ogunTuruSecenekleri() {
    List<Widget> secenekler = [];
    for (String type in AppStateData.mealTypes) {
      final bool isSelected = _selectedMealType == type;
      secenekler.add(
        GestureDetector(
          onTap: () {
            setState(() {
              _selectedMealType = type;
            });
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: isSelected ? AppColors.primary : AppColors.background,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isSelected ? AppColors.primary : AppColors.border,
              ),
            ),
            child: Text(
              type,
              style: TextStyle(
                fontSize: 12,
                color: isSelected ? Colors.white : AppColors.textPrimary,
              ),
            ),
          ),
        ),
      );
    }
    return secenekler;
  }

  void _kaydet() {
    final String name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Öğün adı boş bırakılamaz.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    int calories = 0;
    double protein = 0;
    double carbs = 0;
    double fat = 0;

    // 1. Hafta PDF Syf 95: try - on FormatException catch - finally
    try {
      calories = int.parse(_calorieController.text.trim());
      protein = double.parse(_proteinController.text.trim());
      carbs = double.parse(_carbController.text.trim());
      fat = double.parse(_fatController.text.trim());
      if (calories < 0 || protein < 0 || carbs < 0 || fat < 0) {
        throw const FormatException('Negatif değer girilemez');
      }
    } on FormatException catch (e) {
      debugPrint('Öğün sayısal dönüşüm hatası: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lütfen kalori ve makro değerlerini doğru giriniz.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    } catch (e) {
      debugPrint('Beklenmeyen hata: $e');
      return;
    } finally {
      debugPrint('Öğün form doğrulaması tamamlandı.');
    }

    final editing = widget.editingMeal;
    if (editing != null) {
      editing.name = name;
      editing.mealType = _selectedMealType;
      editing.calories = calories;
      editing.protein = protein;
      editing.carbs = carbs;
      editing.fat = fat;
      FirebaseService.updateDietMeal(editing);
    } else {
      final DietMeal newMeal = DietMeal(
        id: 'meal_${DateTime.now().millisecondsSinceEpoch}',
        name: name,
        mealType: _selectedMealType,
        day: widget.selectedDay,
        calories: calories,
        protein: protein,
        carbs: carbs,
        fat: fat,
        isCompleted: false,
      );
      AppStateData.dietMeals.add(newMeal);
      FirebaseService.addDietMeal(newMeal);
    }

    widget.onSaved();
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final bool isEditing = widget.editingMeal != null;

    return AlertDialog(
      title: Text(
        isEditing ? 'Öğünü Düzenle' : 'Yeni Öğün Ekle',
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
      content: SizedBox(
        width: 330,
        height: 430,
        child: ListView(
          children: [
            // Akıllı Türkçe Besin Veritabanı Arama Kutusu
            TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                labelText: 'Hazır Yemek Ara',
                hintText: 'Örn: Tavuk pilav, yumurta, köfte...',
                prefixIcon: const Icon(Icons.search, size: 20),
                border: const OutlineInputBorder(),
                suffixIcon: (_searchController.text.isNotEmpty ||
                        _selectedFood != null)
                    ? IconButton(
                        tooltip: 'Temizle',
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: _clearSelectedFood,
                      )
                    : null,
              ),
            ),
            if (_searchResults.isNotEmpty) ...[
              const SizedBox(height: 6),
              Material(
                color: AppColors.background,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                  side: const BorderSide(color: AppColors.border),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: _searchResults.map((FoodItem food) {
                    return ListTile(
                      dense: true,
                      onTap: () => _selectFood(food),
                      title: Text(
                        food.name,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        '${food.portionLabel} (${food.portionGrams.toStringAsFixed(0)}g) • ${food.caloriesForGrams(food.portionGrams)} kcal',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      trailing: const Icon(
                        Icons.add_circle_outline,
                        color: AppColors.primary,
                        size: 18,
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
            if (_selectedFood != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.primary),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Porsiyon (${_selectedFood!.portionLabel}: ${_selectedFood!.portionGrams.toStringAsFixed(0)}g) • ${_calorieController.text} kcal',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: _porsiyonButonlari(_selectedFood!),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _gramsController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      onChanged: (String val) {
                        final double? g = double.tryParse(val.trim());
                        if (g != null && g > 0) {
                          setState(() {
                            _selectedMultiplier =
                                g / _selectedFood!.portionGrams;
                            _applyFoodGrams(g);
                          });
                        }
                      },
                      decoration: const InputDecoration(
                        labelText: 'Özel Gramaj (g)',
                        border: OutlineInputBorder(),
                        isDense: true,
                        fillColor: Colors.white,
                        filled: true,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Öğün Adı (Örn: Izgara Tavuk & Pilav)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Öğün Türü',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: _ogunTuruSecenekleri(),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _calorieController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Kalori (kcal)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _proteinController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Protein (g)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _carbController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Karb (g)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _fatController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Yağ (g)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('İptal'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
          ),
          onPressed: _kaydet,
          child: const Text('Kaydet'),
        ),
      ],
    );
  }
}
