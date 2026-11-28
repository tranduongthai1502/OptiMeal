import 'package:flutter/material.dart';
import 'package:optimeal/core/localization/app_text.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/routing/route_paths.dart';
import '../../data/services/gemini_recipe_service.dart';
import '../../data/services/recipe_history_service.dart';
import '../../data/services/received_food_service.dart';

class RecipeCopilotScreen extends ConsumerStatefulWidget {
  const RecipeCopilotScreen({super.key});

  @override
  ConsumerState<RecipeCopilotScreen> createState() =>
      _RecipeCopilotScreenState();
}

class _RecipeCopilotScreenState extends ConsumerState<RecipeCopilotScreen> {
  int _selectedBatchSize = 2;
  bool _isGenerating = false;
  bool _isGeneratedSuccess = false;
  bool _quotaExhausted = false;
  bool _isLoadingReceivedFoods = true;
  bool _isLoadingRecipeHistory = true;
  final GeminiRecipeService _geminiRecipeService = GeminiRecipeService();
  final RecipeHistoryService _recipeHistoryService = RecipeHistoryService();
  final ReceivedFoodService _receivedFoodService = ReceivedFoodService();

  final List<Map<String, dynamic>> _ingredients = [];
  List<RecipeHistoryEntry> _recipeHistory = [];

  @override
  void initState() {
    super.initState();
    _loadReceivedFoods();
    _loadRecipeHistory();
  }

  Future<void> _loadRecipeHistory() async {
    try {
      final history = await _recipeHistoryService.loadHistory();
      if (!mounted) return;
      setState(() => _recipeHistory = history);
    } catch (_) {
      // Recipe generation remains available if history cannot be loaded.
    } finally {
      if (mounted) setState(() => _isLoadingRecipeHistory = false);
    }
  }

  Future<void> _loadReceivedFoods() async {
    try {
      final foods = await _receivedFoodService.getCompletedReceivedFoods();
      if (!mounted) return;
      setState(() {
        _ingredients.addAll(foods.map((food) => {
              'name': food['name']!,
              'description': food['description']!,
              'qty': food['qty']!,
              'allergens': food['allergens']!,
              'icon': Icons.restaurant_rounded,
            }));
        _isLoadingReceivedFoods = false;
      });
    } catch (_) {
      // Người dùng vẫn có thể nhập nguyên liệu bằng nút Thêm.
      if (mounted) setState(() => _isLoadingReceivedFoods = false);
    }
  }

  @override
  void dispose() {
    _geminiRecipeService.close();
    super.dispose();
  }

  Future<void> _handleGenerateMenu() async {
    if (_quotaExhausted) return;
    if (_ingredients.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: AppText('Hãy thêm ít nhất một nguyên liệu trước.')),
      );
      return;
    }
    final ingredients = _ingredients.map((item) {
      final name = item['name'] as String;
      final quantity = item['qty'] as String? ?? '';
      final allergens = item['allergens'] as String? ?? '';
      final note = item['description'] as String? ?? '';
      final description = quantity.isEmpty ? name : '$name ($quantity)';
      return [
        description,
        if (note.isNotEmpty) note,
        if (allergens.isNotEmpty) 'Chú ý dị ứng: $allergens',
      ].join('; ');
    }).toList();
    setState(() {
      _isGenerating = true;
      _isGeneratedSuccess = false;
    });
    try {
      final recipes = await _geminiRecipeService.generateRecipes(
        ingredients: ingredients,
        servings: _selectedBatchSize,
        languageCode: Localizations.localeOf(context).languageCode,
      );
      if (!mounted) return;
      var savedSuccessfully = false;
      try {
        final historyEntry = await _recipeHistoryService.saveGeneration(
          recipes: recipes,
          ingredients: ingredients,
          servings: _selectedBatchSize,
        );
        if (!mounted) return;
        setState(() {
          _recipeHistory = [historyEntry, ..._recipeHistory];
          if (_recipeHistory.length > 20) _recipeHistory.removeLast();
          _isGeneratedSuccess = true;
        });
        savedSuccessfully = true;
      } catch (_) {
        if (mounted) setState(() => _isGeneratedSuccess = true);
      }
      await _showGeneratedRecipes(recipes);
      if (mounted) {
        setState(() => _isGeneratedSuccess = false);
        if (!savedSuccessfully) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: AppText(
                'Đã tạo công thức nhưng chưa lưu được trên thiết bị.',
              ),
              duration: const Duration(seconds: 5),
            ),
          );
        }
      }
    } on GeminiRecipeException catch (error) {
      if (!mounted) return;
      if (error.quotaExhausted) setState(() => _quotaExhausted = true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: AppText(error.message),
          backgroundColor: error.quotaExhausted
              ? const Color(0xFF9B1C1C)
              : const Color(0xFF5D4037),
          duration: const Duration(seconds: 5),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: AppText('Không thể tạo gợi ý lúc này: $error')),
      );
    } finally {
      if (mounted) setState(() => _isGenerating = false);
    }
  }

  Future<void> _showGeneratedRecipes(List<RecipeSuggestion> recipes) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const AppText('Gợi ý món ăn từ Gemini'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.separated(
            shrinkWrap: true,
            itemCount: recipes.length,
            separatorBuilder: (_, __) => const Divider(height: 24),
            itemBuilder: (context, index) {
              final recipe = recipes[index];
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(recipe.title,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  AppText(recipe.description),
                  AppText(
                      'Sơ chế ${recipe.prepMinutes} phút • Nấu ${recipe.cookMinutes} phút'),
                  const SizedBox(height: 8),
                  const AppText('Nguyên liệu',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  ...recipe.ingredients.map((item) => AppText('• $item')),
                  const SizedBox(height: 8),
                  const AppText('Cách làm',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  ...recipe.steps.asMap().entries.map(
                        (entry) => AppText('${entry.key + 1}. ${entry.value}'),
                      ),
                  if (recipe.safetyNotes.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    const AppText('Lưu ý an toàn',
                        style: TextStyle(fontWeight: FontWeight.w600)),
                    ...recipe.safetyNotes.map((note) => AppText('• $note')),
                  ],
                ],
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const AppText('Đóng'),
          ),
        ],
      ),
    );
  }

  void _addNewIngredient() {
    final textController = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const AppText(
            'Thêm nguyên liệu',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          content: TextField(
            controller: textController,
            autofocus: true,
            decoration: InputDecoration(
              hintText: localizeAppText(context, 'Ví dụ: Bí đỏ 500 g'),
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const AppText('Hủy'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF006B2C),
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                final text = textController.text.trim();
                if (text.isNotEmpty) {
                  setState(() {
                    _ingredients.add({
                      'name': text,
                      'qty': '',
                      'allergens': '',
                      'icon': Icons.eco_rounded,
                    });
                  });
                }
                Navigator.pop(context);
              },
              child: const AppText('Thêm'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // Tailwind Design Tokens
    const bgSurface = Color(0xFFFAF8FF);
    const surfaceLowest = Color(0xFFFFFFFF);
    const surfaceContainer = Color(0xFFEAEDFF);
    const surfaceHigh = Color(0xFFE2E7FF);
    const primary = Color(0xFF006B2C);
    const primaryFixed = Color(0xFF7FFC97);
    const onSurface = Color(0xFF131B2E);
    const onSurfaceVariant = Color(0xFF3E4A3D);

    return Scaffold(
      backgroundColor: bgSurface,
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          // Scrollable Page Content
          SingleChildScrollView(
            padding: const EdgeInsets.only(
              top: 72,
              bottom: 90,
              left: 16,
              right: 16,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Headline
                const AppText(
                  'Gợi ý công thức với AI',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: onSurface,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 2),
                const AppText(
                  'Tạo công thức từ món bạn đã nhận hoặc nguyên liệu tự nhập.',
                  style: TextStyle(
                    fontSize: 13,
                    color: onSurfaceVariant,
                    height: 1.3,
                  ),
                ),

                const SizedBox(height: 16),

                _buildRecipeHistorySection(context),

                // User ingredients and completed received meals
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: surfaceLowest,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 10,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: surfaceContainer,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(
                                  Icons.kitchen_rounded,
                                  color: primary,
                                  size: 18,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const AppText(
                                    'Món đã nhận & nguyên liệu',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                      color: onSurface,
                                    ),
                                  ),
                                  Row(
                                    children: [
                                      Container(
                                        width: 6,
                                        height: 6,
                                        decoration: const BoxDecoration(
                                          color: primary,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      const AppText(
                                        'Món đã nhận hoàn tất được đồng bộ',
                                        style: TextStyle(
                                          fontSize: 10,
                                          color: onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: AppText(
                              '${_ingredients.length} mục',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Fluid Chip List
                      Wrap(
                        spacing: 6,
                        runSpacing: 8,
                        children: [
                          if (_isLoadingReceivedFoods)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 8),
                              child: SizedBox(
                                width: 20,
                                height: 20,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              ),
                            )
                          else if (_ingredients.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 4),
                              child: AppText(
                                'Chưa có món nhận hoàn tất. Bạn có thể tự thêm nguyên liệu.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: onSurfaceVariant,
                                ),
                              ),
                            ),
                          ..._ingredients.map((item) {
                            final quantity = item['qty'] as String? ?? '';
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: surfaceContainer,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    item['icon'] as IconData? ??
                                        Icons.eco_rounded,
                                    size: 15,
                                    color: primary,
                                  ),
                                  const SizedBox(width: 4),
                                  AppText(
                                    item['name'] as String,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: onSurface,
                                    ),
                                  ),
                                  if (quantity.isNotEmpty) ...[
                                    const SizedBox(width: 4),
                                    AppText(
                                      quantity,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: onSurface,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            );
                          }), // Add Item Button
                          InkWell(
                            onTap: _addNewIngredient,
                            borderRadius: BorderRadius.circular(20),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: surfaceHigh,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.add,
                                    size: 15,
                                    color: onSurfaceVariant,
                                  ),
                                  SizedBox(width: 4),
                                  AppText(
                                    'Thêm nguyên liệu',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: onSurfaceVariant,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Number of people eating
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.group_rounded, color: primary, size: 18),
                        SizedBox(width: 6),
                        AppText(
                          'Số người ăn',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: onSurface,
                          ),
                        ),
                      ],
                    ),
                    AppText(
                      'Gợi ý cho $_selectedBatchSize người',
                      style: const TextStyle(
                        fontSize: 11,
                        color: onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: surfaceContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [1, 2, 4].map((servings) {
                      final isSelected = _selectedBatchSize == servings;
                      return Expanded(
                        child: GestureDetector(
                          onTap: () {
                            setState(() {
                              _selectedBatchSize = servings;
                            });
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(
                              color: isSelected ? primary : Colors.transparent,
                              borderRadius: BorderRadius.circular(8),
                              boxShadow: isSelected
                                  ? [
                                      BoxShadow(
                                        color: primary.withValues(alpha: 0.3),
                                        blurRadius: 4,
                                        offset: const Offset(0, 2),
                                      ),
                                    ]
                                  : null,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                AppText(
                                  '$servings',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: isSelected
                                        ? Colors.white
                                        : onSurfaceVariant,
                                  ),
                                ),
                                AppText(
                                  'người',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: isSelected
                                        ? Colors.white.withValues(alpha: 0.9)
                                        : onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),

                const SizedBox(height: 6),
                const Row(
                  children: [
                    Icon(Icons.verified, size: 13, color: primary),
                    SizedBox(width: 4),
                    Expanded(
                      child: AppText(
                        'Món đã nhận được lấy từ lịch sử nhận món hoàn tất của bạn.',
                        style: TextStyle(fontSize: 11, color: onSurfaceVariant),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // AI Generate Action Button
                SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _isGenerating || _quotaExhausted
                        ? null
                        : _handleGenerateMenu,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 2,
                    ),
                    child: _quotaExhausted
                        ? const AppText(
                            'Đã hết quota miễn phí — tạm dừng AI',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          )
                        : _isGenerating
                            ? const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.2,
                                      color: Colors.white,
                                    ),
                                  ),
                                  SizedBox(width: 8),
                                  AppText(
                                    'Đang tạo gợi ý món ăn...',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              )
                            : _isGeneratedSuccess
                                ? const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.check_circle,
                                        color: primaryFixed,
                                        size: 20,
                                      ),
                                      SizedBox(width: 8),
                                      AppText(
                                        'Đã tạo gợi ý!',
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  )
                                : const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.auto_awesome, size: 20),
                                      SizedBox(width: 8),
                                      AppText(
                                        'Tạo gợi ý công thức ✨',
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                  ),
                ),

                const SizedBox(height: 16),
              ],
            ),
          ),

          // Fixed app header
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: _buildFixedHeader(context),
          ),

          // Fixed Bottom Navigation Bar
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: _buildBottomNavigationBar(context),
          ),
        ],
      ),
    );
  }

  Widget _buildRecipeHistorySection(BuildContext context) {
    if (!_isLoadingRecipeHistory && _recipeHistory.isEmpty) {
      return const SizedBox.shrink();
    }

    const primary = Color(0xFF006B2C);
    const onSurface = Color(0xFF131B2E);
    final isEnglish = Localizations.localeOf(context).languageCode == 'en';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.history_rounded, color: primary, size: 20),
              const SizedBox(width: 8),
              AppText(
                'Công thức đã tạo',
                style: const TextStyle(
                  color: onSurface,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          if (_isLoadingRecipeHistory)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            )
          else ...[
            const SizedBox(height: 8),
            ..._recipeHistory.map((entry) {
              final dateLabel =
                  DateFormat('dd/MM/yyyy HH:mm').format(entry.createdAt);
              final detailLabel = isEnglish
                  ? '${entry.recipes.length} recipes · ${entry.servings} servings${dateLabel.isEmpty ? '' : ' · $dateLabel'}'
                  : '${entry.recipes.length} món · ${entry.servings} người${dateLabel.isEmpty ? '' : ' · $dateLabel'}';
              return ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                leading: const CircleAvatar(
                  radius: 18,
                  backgroundColor: Color(0xFFE8F5E9),
                  child: Icon(Icons.restaurant_menu_rounded,
                      color: primary, size: 18),
                ),
                title: AppText(
                  entry.recipes.first.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: onSurface,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: AppText(
                  detailLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _showGeneratedRecipes(entry.recipes),
              );
            }),
          ],
        ],
      ),
    );
  }

  Widget _buildFixedHeader(BuildContext context) {
    const bgSurface = Color(0xFFFAF8FF);
    const primary = Color(0xFF006B2C);

    return Container(
      decoration: BoxDecoration(
        color: bgSurface.withValues(alpha: 0.95),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              Image.asset(
                'assets/images/logo.png',
                height: 38,
                errorBuilder: (context, error, stackTrace) => const Icon(
                  Icons.eco_rounded,
                  color: primary,
                  size: 28,
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip: localizeAppText(context, 'Hồ sơ'),
                icon: const Icon(Icons.person_outline_rounded),
                onPressed: () => context.push(RoutePaths.profile),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomNavigationBar(BuildContext context) {
    const bgSurface = Color(0xFFFAF8FF);
    const primary = Color(0xFF006B2C);
    const primaryContainer = Color(0xFF00873A);

    return Container(
      decoration: BoxDecoration(
        color: bgSurface.withValues(alpha: 0.95),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildNavItem(
                    icon: Icons.eco_rounded,
                    label: 'Trang chủ',
                    isActive: false,
                    onTap: () => context.go(RoutePaths.home),
                  ),
                  _buildNavItem(
                    icon: Icons.near_me_rounded,
                    label: 'Bản đồ',
                    isActive: false,
                    onTap: () => context.go(RoutePaths.mapSearch),
                  ),
                  // Center Add Listing FAB
                  Transform.translate(
                    offset: const Offset(0, -10),
                    child: GestureDetector(
                      onTap: () => context.push(RoutePaths.createListing),
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: primary,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: primaryContainer.withValues(alpha: 0.4),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.add,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                    ),
                  ),
                  _buildNavItem(
                    icon: Icons.auto_awesome_rounded,
                    label: 'Gợi ý món',
                    isActive: true,
                    onTap: () {},
                  ),
                  _buildNavItem(
                    icon: Icons.person_outline_rounded,
                    label: 'Hồ sơ',
                    isActive: false,
                    onTap: () => context.push(RoutePaths.profile),
                  ),
                ],
              ),
            ),
            // Home indicator pill
            Container(
              width: 120,
              height: 4,
              margin: const EdgeInsets.only(bottom: 6),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required IconData icon,
    required String label,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    const primary = Color(0xFF006B2C);
    const onSurfaceVariant = Color(0xFF3E4A3D);

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 22, color: isActive ? primary : onSurfaceVariant),
            const SizedBox(height: 2),
            AppText(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                color: isActive ? primary : onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
