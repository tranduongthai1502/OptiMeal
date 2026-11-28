import 'dart:convert';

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

  static String get _apiKey => dotenv.env['GEMINI_API_KEY'] ?? '';
  static const _model = 'gemini-3.8-flash';

  final http.Client _client;

  void close() => _client.close();

  Future<List<RecipeSuggestion>> generateRecipes({
    required List<String> ingredients,
    required int servings,
    required String languageCode,
  }) async {
    if (_apiKey.isEmpty) {
      throw const GeminiRecipeException(
        'Chưa cấu hình Gemini API key trong gemini_recipe_service.dart.',
      );
    }

    final uri = Uri.https(
      'generativelanguage.googleapis.com',
      '/v1beta/interactions',
    );
    final responseLanguage = languageCode == 'en' ? 'English' : 'Vietnamese';
    final prompt = '''
Bạn là trợ lý gợi ý món ăn tại Việt Nam. Hãy tạo đúng 3 công thức thực tế,
an toàn và phù hợp cho $servings người ăn, ưu tiên dùng thực phẩm sau.
Danh sách có thể gồm nguyên liệu tươi hoặc món ăn đã nấu chín người dùng nhận được;
nếu là món chín, hãy gợi ý cách kết hợp hoặc biến tấu phù hợp:
${ingredients.map((item) => '- $item').join('\n')}

Trả lời hoàn toàn bằng $responseLanguage. Các nguyên liệu/định lượng nên phù hợp khẩu phần.
Không tự khẳng định thực phẩm còn an toàn nếu người dùng không cung cấp hạn dùng.
''';

    final response = await _client
        .post(
          uri,
          headers: {
            'Content-Type': 'application/json',
            'x-goog-api-key': _apiKey,
          },
          body: jsonEncode({
            'model': _model,
            'input': prompt,
            'response_format': {
              'type': 'text',
              'mime_type': 'application/json',
              'schema': {
                'type': 'object',
                'properties': {
                  'recipes': {
                    'type': 'array',
                    'items': {
                      'type': 'object',
                      'properties': {
                        'title': {'type': 'string'},
                        'description': {'type': 'string'},
                        'prepMinutes': {'type': 'integer'},
                        'cookMinutes': {'type': 'integer'},
                        'ingredients': {
                          'type': 'array',
                          'items': {'type': 'string'},
                        },
                        'steps': {
                          'type': 'array',
                          'items': {'type': 'string'},
                        },
                        'safetyNotes': {
                          'type': 'array',
                          'items': {'type': 'string'},
                        },
                      },
                      'required': [
                        'title',
                        'description',
                        'prepMinutes',
                        'cookMinutes',
                        'ingredients',
                        'steps',
                        'safetyNotes',
                      ],
                    },
                  },
                },
                'required': ['recipes'],
              },
            },
          }),
        )
        .timeout(const Duration(seconds: 45));

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final error = decoded['error'] as Map<String, dynamic>?;
      final message = error?['message']?.toString() ?? 'Không gọi được Gemini.';
      final lowerMessage = message.toLowerCase();
      final isQuota = error?['status'] == 'RESOURCE_EXHAUSTED' ||
          lowerMessage.contains('quota') ||
          lowerMessage.contains('daily limit');
      throw GeminiRecipeException(
        isQuota
            ? 'Đã hết hạn mức miễn phí của AI. App đã dừng tạo gợi ý; thử lại sau khi quota được cấp lại.'
            : response.statusCode == 429
                ? 'Gemini đang giới hạn tần suất gọi. Vui lòng đợi một chút rồi thử lại.'
                : 'Gemini trả lỗi (${response.statusCode}): $message',
        quotaExhausted: isQuota,
      );
    }

    final steps = decoded['steps'] as List<dynamic>? ?? const [];
    final outputText = steps
        .whereType<Map<String, dynamic>>()
        .where((step) => step['type'] == 'model_output')
        .expand((step) => step['content'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .where((part) => part['type'] == 'text')
        .map((part) => part['text']?.toString() ?? '')
        .join();
    if (outputText.isEmpty) {
      throw const GeminiRecipeException('Gemini không trả về công thức nào.');
    }
    final result = jsonDecode(outputText) as Map<String, dynamic>;
    final recipes = result['recipes'] as List<dynamic>? ?? const [];
    if (recipes.isEmpty) {
      throw const GeminiRecipeException('Gemini không tạo được công thức.');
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
