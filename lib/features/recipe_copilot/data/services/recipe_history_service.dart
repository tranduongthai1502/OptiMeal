import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'gemini_recipe_service.dart';

class RecipeHistoryEntry {
  const RecipeHistoryEntry({
    required this.id,
    required this.recipes,
    required this.ingredients,
    required this.servings,
    required this.createdAt,
  });

  final String id;
  final List<RecipeSuggestion> recipes;
  final List<String> ingredients;
  final int servings;
  final DateTime createdAt;
}

class RecipeHistoryService {
  RecipeHistoryService({FirebaseAuth? auth})
      : _auth = auth ?? FirebaseAuth.instance;

  static const _historyLimit = 20;
  static const _retention = Duration(hours: 24);

  final FirebaseAuth _auth;

  String? get _storageKey {
    final uid = _auth.currentUser?.uid;
    return uid == null ? null : 'recipe_history_$uid';
  }

  Future<List<RecipeHistoryEntry>> loadHistory(
      {int limit = _historyLimit}) async {
    final key = _storageKey;
    if (key == null) return const [];

    final preferences = await SharedPreferences.getInstance();
    final stored = preferences.getString(key);
    if (stored == null || stored.isEmpty) return const [];

    final now = DateTime.now();
    try {
      final decoded = jsonDecode(stored) as List<dynamic>;
      final entries = decoded
          .whereType<Map<String, dynamic>>()
          .map(_entryFromMap)
          .where((entry) => now.isBefore(entry.createdAt.add(_retention)))
          .where((entry) => entry.recipes.isNotEmpty)
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

      final recentEntries = entries.take(limit).toList();
      await preferences.setString(
        key,
        jsonEncode(recentEntries.map(_entryToMap).toList()),
      );
      return recentEntries;
    } on FormatException {
      await preferences.remove(key);
      return const [];
    } on TypeError {
      await preferences.remove(key);
      return const [];
    }
  }

  Future<RecipeHistoryEntry> saveGeneration({
    required List<RecipeSuggestion> recipes,
    required List<String> ingredients,
    required int servings,
  }) async {
    final key = _storageKey;
    if (key == null)
      throw StateError('User must be signed in to save recipes.');

    final preferences = await SharedPreferences.getInstance();
    final createdAt = DateTime.now();
    final entry = RecipeHistoryEntry(
      id: createdAt.microsecondsSinceEpoch.toString(),
      recipes: recipes,
      ingredients: ingredients,
      servings: servings,
      createdAt: createdAt,
    );

    final existing = await loadHistory();
    final updated = [entry, ...existing].take(_historyLimit).toList();
    final saved = await preferences.setString(
      key,
      jsonEncode(updated.map(_entryToMap).toList()),
    );
    if (!saved) throw StateError('Could not save recipe history locally.');

    return entry;
  }

  RecipeHistoryEntry _entryFromMap(Map<String, dynamic> data) {
    final rawRecipes = data['recipes'] as List<dynamic>? ?? const [];
    final recipes = rawRecipes
        .whereType<Map<String, dynamic>>()
        .map(RecipeSuggestion.fromJson)
        .toList();
    final rawIngredients = data['ingredients'] as List<dynamic>? ?? const [];
    final createdAtMs = (data['createdAtMs'] as num?)?.toInt();

    return RecipeHistoryEntry(
      id: data['id']?.toString() ?? '',
      recipes: recipes,
      ingredients: rawIngredients.map((item) => item.toString()).toList(),
      servings: (data['servings'] as num?)?.toInt() ?? 1,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        createdAtMs ?? 0,
      ),
    );
  }

  Map<String, dynamic> _entryToMap(RecipeHistoryEntry entry) => {
        'id': entry.id,
        'recipes': entry.recipes.map(_recipeToMap).toList(),
        'ingredients': entry.ingredients,
        'servings': entry.servings,
        'createdAtMs': entry.createdAt.millisecondsSinceEpoch,
      };

  Map<String, dynamic> _recipeToMap(RecipeSuggestion recipe) => {
        'title': recipe.title,
        'description': recipe.description,
        'prepMinutes': recipe.prepMinutes,
        'cookMinutes': recipe.cookMinutes,
        'ingredients': recipe.ingredients,
        'steps': recipe.steps,
        'safetyNotes': recipe.safetyNotes,
      };
}
