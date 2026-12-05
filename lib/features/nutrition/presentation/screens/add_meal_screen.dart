import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/neu_widgets.dart';
import '../providers/nutrition_provider.dart';

class AddMealScreen extends ConsumerStatefulWidget {
  final int initialTab; // 0 = AI Scan, 1 = Manual
  const AddMealScreen({super.key, this.initialTab = 0});

  @override
  ConsumerState<AddMealScreen> createState() => _AddMealScreenState();
}

class _AddMealScreenState extends ConsumerState<AddMealScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Shared form controllers
  final _nameController = TextEditingController(text: 'My Meal');
  final _caloriesController = TextEditingController();
  final _proteinController = TextEditingController();
  final _carbsController = TextEditingController();
  final _fatController = TextEditingController();
  String _mealType = 'Lunch';

  // AI Scan state
  File? _selectedImage;
  bool _isAnalyzing = false;
  bool _aiResultReady = false;
  String? _scanError;
  Map<String, dynamic>? _originalAiEstimate;
  String? _portionEstimate;
  String? _calorieRange;
  String? _disclaimer;
  double _uncertaintyPct = 0.0;

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTab,
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    _nameController.dispose();
    _caloriesController.dispose();
    _proteinController.dispose();
    _carbsController.dispose();
    _fatController.dispose();
    super.dispose();
  }

  Future<void> _pickAndAnalyze(ImageSource source) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: source,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 85,
    );
    if (picked == null) return;

    setState(() {
      _selectedImage = File(picked.path);
      _isAnalyzing = true;
      _aiResultReady = false;
      _scanError = null;
    });

    try {
      final bytes = await _selectedImage!.readAsBytes();
      final base64Image = base64Encode(bytes);

      final repo = ref.read(nutritionRepositoryProvider);
      final result = await repo.analyzeMealImage(base64Image);

      _nameController.text = result['name'] ?? 'Scanned Meal';
      _caloriesController.text = (result['calories'] ?? 0).toString();
      _proteinController.text = (result['protein'] ?? 0).toString();
      _carbsController.text = (result['carbs'] ?? 0).toString();
      _fatController.text = (result['fat'] ?? 0).toString();

      setState(() {
        _originalAiEstimate = Map<String, dynamic>.from(result);
        _portionEstimate = result['portionEstimate']?.toString();
        _calorieRange = result['calorieRange']?.toString();
        _disclaimer = result['disclaimer']?.toString();
        _uncertaintyPct = (result['uncertaintyPct'] as num?)?.toDouble() ?? 18.0;
        _isAnalyzing = false;
        _aiResultReady = true;
      });
    } catch (e) {
      setState(() {
        _isAnalyzing = false;
        _scanError = 'AI analysis failed: $e';
      });
    }
  }

  Future<void> _saveMeal() async {
    final name = _nameController.text.trim();
    final calories = double.tryParse(_caloriesController.text) ?? 0;
    final protein = double.tryParse(_proteinController.text) ?? 0;
    final carbs = double.tryParse(_carbsController.text) ?? 0;
    final fat = double.tryParse(_fatController.text) ?? 0;

    if (name.isEmpty || calories == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter meal name and calories.')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final repo = ref.read(nutritionRepositoryProvider);
      await repo.quickLogMeal(
        name: name,
        mealType: _mealType,
        calories: calories,
        protein: protein,
        carbs: carbs,
        fat: fat,
        portionEstimate: _portionEstimate,
        uncertaintyPct: _uncertaintyPct,
        foodItems: (_originalAiEstimate?['items'] as List?) ?? const [],
        imageAnalyzed: _aiResultReady,
        originalAiEstimate: _originalAiEstimate,
      );

      // Refresh today's totals
      ref.read(todayNutritionProvider.notifier).refresh();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Row(children: [
            const Icon(Icons.check_circle, color: Colors.black),
            const SizedBox(width: 8),
            Text('$name logged! 🔥', style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
          ]),
          backgroundColor: AppTheme.neonGreen,
        ));
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.darkBg,
      appBar: AppBar(
        backgroundColor: AppTheme.darkBg,
        title: Text(
          'LOG MEAL',
          style: GoogleFonts.orbitron(color: AppTheme.neonGreen, fontSize: 18, fontWeight: FontWeight.bold),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.neonGreen,
          labelColor: AppTheme.neonGreen,
          unselectedLabelColor: Colors.white38,
          labelStyle: GoogleFonts.orbitron(fontSize: 12, fontWeight: FontWeight.bold),
          tabs: const [
            Tab(icon: Icon(Icons.camera_alt), text: 'AI SCAN'),
            Tab(icon: Icon(Icons.edit), text: 'MANUAL'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildAiScanTab(),
          _buildManualTab(),
        ],
      ),
    );
  }

  Widget _buildAiScanTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Image picker card
          GestureDetector(
            onTap: () => _showImageSourceSheet(),
            child: Container(
              height: 220,
              decoration: BoxDecoration(
                color: AppTheme.fieldBg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: _selectedImage != null ? AppTheme.neonGreen : AppTheme.fieldBorder,
                  width: _selectedImage != null ? 2 : 1,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: _selectedImage != null
                  ? Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.file(_selectedImage!, fit: BoxFit.cover),
                        if (_isAnalyzing)
                          Container(
                            color: Colors.black.withOpacity(0.6),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const CircularProgressIndicator(color: AppTheme.neonGreen),
                                const SizedBox(height: 16),
                                Text('AI is analyzing your meal...', style: GoogleFonts.rajdhani(color: Colors.white, fontSize: 16)),
                              ],
                            ),
                          ),
                      ],
                    )
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.camera_alt, size: 60, color: AppTheme.neonGreen.withOpacity(0.5)),
                        const SizedBox(height: 12),
                        Text('TAP TO SCAN YOUR MEAL', style: GoogleFonts.orbitron(color: AppTheme.neonGreen, fontSize: 13, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 6),
                        Text('AI will identify food & estimate macros', style: GoogleFonts.rajdhani(color: Colors.white38, fontSize: 14)),
                      ],
                    ),
            ),
          ),

          const SizedBox(height: 16),

          // Action buttons
          Row(
            children: [
              Expanded(
                child: _OutlineButton(
                  icon: Icons.camera_alt,
                  label: 'CAMERA',
                  onTap: () => _pickAndAnalyze(ImageSource.camera),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _OutlineButton(
                  icon: Icons.photo_library,
                  label: 'GALLERY',
                  onTap: () => _pickAndAnalyze(ImageSource.gallery),
                ),
              ),
            ],
          ),

          if (_scanError != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: Colors.red.withOpacity(0.1), borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.red.withOpacity(0.4))),
              child: Text(_scanError!, style: const TextStyle(color: Colors.red)),
            ),
          ],

          // AI Results (editable with uncertainty notice)
          if (_aiResultReady) ...[
            const SizedBox(height: 20),
            NeuContainer(
              padding: const EdgeInsets.all(14),
              accentColor: Colors.amberAccent,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.auto_awesome, color: AppTheme.neonGreen, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'AI ESTIMATE — EDIT IF NEEDED',
                          style: GoogleFonts.orbitron(color: AppTheme.neonGreen, fontSize: 11.5, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  if (_portionEstimate != null || _calorieRange != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Portion: ${_portionEstimate ?? '~'}  •  Range: ${_calorieRange ?? '~'} (±${_uncertaintyPct.toInt()}%)',
                      style: GoogleFonts.rajdhani(color: Colors.amberAccent, fontSize: 14, fontWeight: FontWeight.bold),
                    ),
                  ],
                  if (_disclaimer != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      _disclaimer!,
                      style: GoogleFonts.rajdhani(color: AppTheme.textMuted, fontSize: 13),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            _buildMealForm(),
          ],
        ],
      ),
    );
  }

  Widget _buildManualTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: _buildMealForm(),
    );
  }

  Widget _buildMealForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildField(_nameController, 'MEAL NAME', Icons.restaurant),
        const SizedBox(height: 12),
        // Meal type dropdown
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          decoration: BoxDecoration(
            color: AppTheme.fieldBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.fieldBorder),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _mealType,
              dropdownColor: AppTheme.fieldBg,
              style: GoogleFonts.rajdhani(color: Colors.white, fontSize: 16),
              icon: const Icon(Icons.arrow_drop_down, color: AppTheme.neonGreen),
              items: ['Breakfast', 'Lunch', 'Dinner', 'Snack'].map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
              onChanged: (v) => setState(() => _mealType = v!),
            ),
          ),
        ),
        const SizedBox(height: 24),
        // Macro row
        Text('MACROS', style: GoogleFonts.orbitron(color: Colors.white54, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 2)),
        const SizedBox(height: 12),
        _buildMacroField(_caloriesController, 'CALORIES', 'kcal', AppTheme.neonGreen),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: _buildMacroField(_proteinController, 'PROTEIN', 'g', Colors.blueAccent)),
            const SizedBox(width: 10),
            Expanded(child: _buildMacroField(_carbsController, 'CARBS', 'g', Colors.orangeAccent)),
            const SizedBox(width: 10),
            Expanded(child: _buildMacroField(_fatController, 'FAT', 'g', Colors.redAccent)),
          ],
        ),
        const SizedBox(height: 28),
        NeuButton(
          height: 54,
          isAccentFilled: true,
          onTap: _isSaving ? null : _saveMeal,
          child: _isSaving
              ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
              : Text('LOG MEAL', style: GoogleFonts.orbitron(color: Colors.black, fontSize: 15, fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }

  Widget _buildField(TextEditingController ctrl, String label, IconData icon) {
    return TextField(
      controller: ctrl,
      style: GoogleFonts.rajdhani(color: Colors.white, fontSize: 16),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.orbitron(color: Colors.white38, fontSize: 11),
        prefixIcon: Icon(icon, color: AppTheme.neonGreen, size: 20),
        filled: true,
        fillColor: AppTheme.fieldBg,
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppTheme.fieldBorder)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.neonGreen, width: 2)),
      ),
    );
  }

  Widget _buildMacroField(TextEditingController ctrl, String label, String unit, Color color) {
    return TextField(
      controller: ctrl,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
      style: GoogleFonts.rajdhani(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.orbitron(color: color.withOpacity(0.7), fontSize: 9),
        suffixText: unit,
        suffixStyle: TextStyle(color: color, fontWeight: FontWeight.bold),
        filled: true,
        fillColor: AppTheme.fieldBg,
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: color.withOpacity(0.3))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: color, width: 2)),
      ),
    );
  }

  void _showImageSourceSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.fieldBg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Choose Image Source', style: GoogleFonts.orbitron(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            ListTile(
              leading: const Icon(Icons.camera_alt, color: AppTheme.neonGreen),
              title: Text('Take Photo', style: GoogleFonts.rajdhani(color: Colors.white, fontSize: 16)),
              onTap: () { Navigator.pop(context); _pickAndAnalyze(ImageSource.camera); },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library, color: AppTheme.neonGreen),
              title: Text('Choose from Gallery', style: GoogleFonts.rajdhani(color: Colors.white, fontSize: 16)),
              onTap: () { Navigator.pop(context); _pickAndAnalyze(ImageSource.gallery); },
            ),
          ],
        ),
      ),
    );
  }
}

class _OutlineButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _OutlineButton({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          border: Border.all(color: AppTheme.neonGreen.withOpacity(0.4)),
          borderRadius: BorderRadius.circular(12),
          color: AppTheme.neonGreen.withOpacity(0.05),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: AppTheme.neonGreen, size: 18),
            const SizedBox(width: 8),
            Text(label, style: GoogleFonts.orbitron(color: AppTheme.neonGreen, fontSize: 11, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}
