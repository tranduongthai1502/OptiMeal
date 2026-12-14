import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

class RecipeSuggestion {
  final String title;
  final String description;
  final int prepMinutes;
  final int cookMinutes;
  final List<String> ingredients;
  final List<String> steps;
  final List<String> safetyNotes;

  const RecipeSuggestion({
    required this.title,
    required this.description,
    required this.prepMinutes,
    required this.cookMinutes,
    required this.ingredients,
    required this.steps,
    required this.safetyNotes,
  });

  factory RecipeSuggestion.fromJson(Map<String, dynamic> json) {
    List<String> strings(String key) =>
        (json[key] as List<dynamic>? ?? const [])
            .map((value) => value.toString())
            .toList();

    return RecipeSuggestion(
      title: json['title']?.toString() ?? 'Món ăn gợi ý',
      description: json['description']?.toString() ?? '',
      prepMinutes: (json['prepMinutes'] as num?)?.toInt() ?? 0,
      cookMinutes: (json['cookMinutes'] as num?)?.toInt() ?? 0,
      ingredients: strings('ingredients'),
      steps: strings('steps'),
      safetyNotes: strings('safetyNotes'),
    );
  }
}

class GeminiRecipeService {
  GeminiRecipeService({http.Client? client})
      : _client = client ?? http.Client();

  static String get _apiBaseUrl =>
      (dotenv.env['RECIPE_API_BASE_URL'] ?? 'http://localhost:3000')
          .replaceFirst(RegExp(r'/+$'), '');

  final http.Client _client;

  void close() => _client.close();

  Future<String> sendMessage({
    required String message,
    required List<Map<String, String>> history,
    required String languageCode,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw const GeminiRecipeException('Vui lòng đăng nhập để hỏi trợ lý.');
    }
    final token = await user.getIdToken();
    if (token == null || token.isEmpty) {
      throw const GeminiRecipeException('Phiên đăng nhập đã hết hạn.');
    }
    final response = await _client
        .post(
          Uri.parse('$_apiBaseUrl/api/chat'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token'
          },
          body: jsonEncode({
            'message': message,
            'history': history,
            'languageCode': languageCode
          }),
        )
        .timeout(const Duration(seconds: 100));
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final error = body['error'] as Map<String, dynamic>?;
      throw GeminiRecipeException(
          error?['message']?.toString() ??
              'Backend trả lỗi (${response.statusCode}).',
          quotaExhausted: error?['quotaExhausted'] == true);
    }
    final answer = body['answer']?.toString().trim() ?? '';
    if (answer.isEmpty) {
      throw const GeminiRecipeException(
          'Trợ lý chưa trả lời. Vui lòng thử lại.');
    }
    return answer;
  }

  Future<List<RecipeSuggestion>> generateRecipes({
    required List<String> ingredients,
    required int servings,
    required String languageCode,
  }) async {
    final firebaseUser = FirebaseAuth.instance.currentUser;
    if (firebaseUser == null) {
      throw const GeminiRecipeException(
        'Vui lòng đăng nhập để sử dụng gợi ý công thức.',
      );
    }

    final idToken = await firebaseUser.getIdToken();
    if (idToken == null || idToken.isEmpty) {
      throw const GeminiRecipeException(
        'Không xác thực được phiên đăng nhập. Vui lòng đăng nhập lại.',
      );
    }

    final response = await _client
        .post(
          Uri.parse('$_apiBaseUrl/api/recipes'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $idToken',
          },
          body: jsonEncode({
            'ingredients': ingredients,
            'servings': servings,
            'languageCode': languageCode,
          }),
        )
        .timeout(const Duration(seconds: 100));

    final decoded = jsonDecode(response.body) as Map<String, dynamic>? ?? {};
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final error = decoded['error'] as Map<String, dynamic>?;
      throw GeminiRecipeException(
        error?['message']?.toString() ??
            'Backend trả lỗi (${response.statusCode}). Vui lòng thử lại.',
        quotaExhausted: error?['quotaExhausted'] == true,
      );
    }

    final recipes = decoded['recipes'] as List<dynamic>? ?? const [];
    if (recipes.isEmpty) {
      throw const GeminiRecipeException('Backend không trả về công thức nào.');
    }
    return recipes
        .whereType<Map<String, dynamic>>()
        .map(RecipeSuggestion.fromJson)
        .toList();
  }
}

class GeminiRecipeException implements Exception {
  final String message;
  final bool quotaExhausted;

  const GeminiRecipeException(this.message, {this.quotaExhausted = false});

  @override
  String toString() => message;
}
