import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../data/app_state_data.dart';
import '../models/body_measurement.dart';
import '../models/user_fitness_profile.dart';
import '../services/firebase_service.dart';
import '../services/program_generator_service.dart';
import 'main_navigation_screen.dart';

/// Yeni kayıt olan kullanıcıların (veya Hesabım'dan programını yenilemek isteyenlerin)
/// fiziksel bilgilerine göre kişiye özel antrenman ve diyet planı oluşturduğu ekran.
class OnboardingScreen extends StatefulWidget {
  final bool isReconfigure;

  const OnboardingScreen({
    super.key,
    this.isReconfigure = false,
  });

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late TextEditingController _ageController;
  late TextEditingController _heightController;
  late TextEditingController _weightController;
  late TextEditingController _fatController;
  late TextEditingController _waistController;
  late TextEditingController _armController;

  String _gender = 'Erkek';
  String _goal = 'Form Koruma';
  String _level = 'Başlangıç';
  int _weeklyDays = 3;
  bool _isSaving = false;

  static const List<String> _genders = ['Erkek', 'Kadın'];
  static const List<String> _goals = [
    'Kilo Verme',
    'Form Koruma',
    'Kas Kazanma',
  ];
  static const List<String> _levels = ['Başlangıç', 'Orta', 'İleri'];
  static const List<int> _dayOptions = [3, 4, 5];

  @override
  void initState() {
    super.initState();
    final UserFitnessProfile? existing = AppStateData.userProfile;
    _gender = existing?.gender ?? 'Erkek';
    _goal = existing?.goal ?? 'Form Koruma';
    _level = existing?.level ?? 'Başlangıç';
    _weeklyDays = existing?.weeklyDays ?? 3;

    _ageController = TextEditingController(
      text: (existing?.age ?? 22).toString(),
    );
    _heightController = TextEditingController(
      text: (existing?.heightCm ?? 175).toStringAsFixed(0),
    );
    _weightController = TextEditingController(
      text: (existing?.weightKg ?? 75).toStringAsFixed(0),
    );
    _fatController = TextEditingController(
      text: existing?.bodyFatPercent != null
          ? existing!.bodyFatPercent!.toStringAsFixed(1)
          : '',
    );
    _waistController = TextEditingController(
      text: existing?.waistCm != null
          ? existing!.waistCm!.toStringAsFixed(1)
          : '',
    );
    _armController = TextEditingController(
      text: existing?.armCm != null
          ? existing!.armCm!.toStringAsFixed(1)
          : '',
    );
  }

  @override
  void dispose() {
    _ageController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    _fatController.dispose();
    _waistController.dispose();
    _armController.dispose();
    super.dispose();
  }

  UserFitnessProfile _buildProfileFromInputs() {
    final int age = int.tryParse(_ageController.text.trim()) ?? 22;
    final double height = double.tryParse(_heightController.text.trim()) ?? 175.0;
    final double weight = double.tryParse(_weightController.text.trim()) ?? 75.0;
    final double? fat = double.tryParse(_fatController.text.trim());
    final double? waist = double.tryParse(_waistController.text.trim());
    final double? arm = double.tryParse(_armController.text.trim());

    return UserFitnessProfile(
      gender: _gender,
      age: age.clamp(14, 85),
      heightCm: height.clamp(120.0, 230.0),
      weightKg: weight.clamp(35.0, 220.0),
      goal: _goal,
      level: _level,
      weeklyDays: _weeklyDays,
      bodyFatPercent: (fat != null && fat >= 5 && fat <= 60) ? fat : null,
      waistCm: (waist != null && waist >= 45 && waist <= 160) ? waist : null,
      armCm: (arm != null && arm >= 18 && arm <= 65) ? arm : null,
    );
  }

  Future<void> _generateAndSavePlan() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() => _isSaving = true);
    final UserFitnessProfile profile = _buildProfileFromInputs();
    final bool replaceMeasurements =
        !widget.isReconfigure || AppStateData.bodyMeasurements.isEmpty;
    final String measurementLabel = replaceMeasurements
        ? 'Başlangıç'
        : BodyMeasurement.nextDateLabel(AppStateData.bodyMeasurements);
    final GeneratedPlanResult plan = ProgramGeneratorService.generate(
      profile,
      measurementLabel: measurementLabel,
    );

    await FirebaseService.applyGeneratedPlan(
      plan,
      replaceMeasurements: replaceMeasurements,
    );

    if (!mounted) return;
    setState(() => _isSaving = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 3),
        content: Text(
          'Kişisel programın hazırlandı (${plan.dailyCalorieGoal} kcal • ${plan.splitName}).',
        ),
        backgroundColor: AppColors.success,
      ),
    );

    if (widget.isReconfigure) {
      Navigator.pop(context, true);
    } else {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (context) => MainNavigationScreen(
            userName: AppStateData.currentUserName,
            userEmail: AppStateData.currentUserEmail,
          ),
        ),
        (route) => false,
      );
    }
  }

  Future<void> _startWithEmptyPlan() async {
    setState(() => _isSaving = true);
    await FirebaseService.applyEmptyPlan();

    if (!mounted) return;
    setState(() => _isSaving = false);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        duration: Duration(seconds: 3),
        content: Text(
          'Boş program oluşturuldu. Kendi hareket ve öğünlerini ekleyebilirsin.',
        ),
        backgroundColor: AppColors.primary,
      ),
    );

    if (widget.isReconfigure) {
      Navigator.pop(context, true);
    } else {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (context) => MainNavigationScreen(
            userName: AppStateData.currentUserName,
            userEmail: AppStateData.currentUserEmail,
          ),
        ),
        (route) => false,
      );
    }
  }

  List<Widget> _buildChoicePills({
    required List<String> options,
    required String selected,
    required ValueChanged<String> onSelected,
  }) {
    final List<Widget> widgets = [];
    for (final String option in options) {
      final bool isSelected = option == selected;
      widgets.add(
        OutlinedButton(
          style: OutlinedButton.styleFrom(
            backgroundColor: isSelected ? AppColors.primary : AppColors.surface,
            side: BorderSide(
              color: isSelected ? AppColors.primary : AppColors.border,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          ),
          onPressed: _isSaving ? null : () => onSelected(option),
          child: Text(
            option,
            style: TextStyle(
              fontSize: 13,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              color: isSelected ? Colors.white : AppColors.textPrimary,
            ),
          ),
        ),
      );
    }
    return widgets;
  }

  @override
  Widget build(BuildContext context) {
    final UserFitnessProfile previewProfile = _buildProfileFromInputs();
    final int previewCalories = ProgramGeneratorService.calculateDailyCalories(
      previewProfile,
    );
    final int previewWater = ProgramGeneratorService.calculateDailyWaterGlasses(
      previewProfile.weightKg,
    );
    final String previewSplit = ProgramGeneratorService.getSplitName(
      previewProfile.weeklyDays,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kişisel Program Kurulumu'),
        centerTitle: true,
        automaticallyImplyLeading: widget.isReconfigure,
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Açıklama Kartı
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.assignment_outlined,
                      color: AppColors.primary,
                      size: 26,
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Temel bilgilerine göre günlük kalori, diyet ve haftalık antrenman programını otomatik hazırlayalım.',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // 1. Vücut Bilgileri Kartı
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Vücut Bilgileri',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Cinsiyet',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _buildChoicePills(
                          options: _genders,
                          selected: _gender,
                          onSelected: (val) => setState(() => _gender = val),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _ageController,
                              keyboardType: TextInputType.number,
                              onChanged: (_) => setState(() {}),
                              decoration: const InputDecoration(
                                labelText: 'Yaş',
                                border: OutlineInputBorder(),
                              ),
                              validator: (val) {
                                final int? v = int.tryParse(val?.trim() ?? '');
                                if (v == null || v < 14 || v > 85) {
                                  return '14-85';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextFormField(
                              controller: _heightController,
                              keyboardType: TextInputType.number,
                              onChanged: (_) => setState(() {}),
                              decoration: const InputDecoration(
                                labelText: 'Boy (cm)',
                                border: OutlineInputBorder(),
                              ),
                              validator: (val) {
                                final double? v = double.tryParse(
                                  val?.trim() ?? '',
                                );
                                if (v == null || v < 120 || v > 230) {
                                  return '120-230';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextFormField(
                              controller: _weightController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              onChanged: (_) => setState(() {}),
                              decoration: const InputDecoration(
                                labelText: 'Kilo (kg)',
                                border: OutlineInputBorder(),
                              ),
                              validator: (val) {
                                final double? v = double.tryParse(
                                  val?.trim() ?? '',
                                );
                                if (v == null || v < 35 || v > 220) {
                                  return '35-220';
                                }
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Ölçümler (İsteğe Bağlı — Girilirse hesaplamaya katılır)',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _fatController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              onChanged: (_) => setState(() {}),
                              decoration: const InputDecoration(
                                labelText: 'Yağ (%)',
                                hintText: 'Örn: 18',
                                border: OutlineInputBorder(),
                              ),
                              validator: (val) {
                                final String txt = val?.trim() ?? '';
                                if (txt.isEmpty) return null;
                                final double? v = double.tryParse(txt);
                                if (v == null || v < 5 || v > 60) {
                                  return '5-60';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextFormField(
                              controller: _waistController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              onChanged: (_) => setState(() {}),
                              decoration: const InputDecoration(
                                labelText: 'Bel (cm)',
                                hintText: 'Örn: 84',
                                border: OutlineInputBorder(),
                              ),
                              validator: (val) {
                                final String txt = val?.trim() ?? '';
                                if (txt.isEmpty) return null;
                                final double? v = double.tryParse(txt);
                                if (v == null || v < 45 || v > 160) {
                                  return '45-160';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextFormField(
                              controller: _armController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              onChanged: (_) => setState(() {}),
                              decoration: const InputDecoration(
                                labelText: 'Kol (cm)',
                                hintText: 'Örn: 35',
                                border: OutlineInputBorder(),
                              ),
                              validator: (val) {
                                final String txt = val?.trim() ?? '';
                                if (txt.isEmpty) return null;
                                final double? v = double.tryParse(txt);
                                if (v == null || v < 18 || v > 65) {
                                  return '18-65';
                                }
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // 2. Hedef ve Antrenman Tercihleri Kartı
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Hedef ve Antrenman Tercihi',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Temel Hedefin',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _buildChoicePills(
                          options: _goals,
                          selected: _goal,
                          onSelected: (val) => setState(() => _goal = val),
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Spor Seviyen',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _buildChoicePills(
                          options: _levels,
                          selected: _level,
                          onSelected: (val) => setState(() => _level = val),
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Haftalık Antrenman Günü',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _buildChoicePills(
                          options: _dayOptions.map((d) => '$d Gün').toList(),
                          selected: '$_weeklyDays Gün',
                          onSelected: (val) {
                            final int parsed =
                                int.tryParse(val.split(' ').first) ?? 3;
                            setState(() => _weeklyDays = parsed);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // 3. Canlı Hesaplanan Hedef Özeti Kartı
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.primary, width: 1.2),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Hesaplanan Plan Özeti',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '• Günlük Kalori Hedefi: $previewCalories kcal',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '• Günlük Su Hedefi: $previewWater Bardak',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '• Antrenman Düzeni: $previewSplit',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '• Vücut Kitle İndeksi (VKİ): ${previewProfile.bmi.toStringAsFixed(1)} (${previewProfile.bmiCategory})',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '• Hesaplama Yöntemi: ${ProgramGeneratorService.getFormulaLabel(previewProfile)}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 4. Aksiyon Butonları
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: _isSaving ? null : _generateAndSavePlan,
                icon: const Icon(Icons.check_circle_outline),
                label: Text(
                  _isSaving ? 'Hazırlanıyor...' : 'Programımı Oluştur',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.textPrimary,
                  side: const BorderSide(color: AppColors.border),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                ),
                onPressed: _isSaving ? null : _startWithEmptyPlan,
                child: const Text('Kendim Sıfırdan Oluşturacağım'),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}
