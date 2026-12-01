// ADDED: AI repository using backend endpoints
import 'package:dio/dio.dart';
import 'api_client.dart';
import '../utils/api_config.dart';

class AiRepository {
  final ApiClient _client;

  AiRepository(this._client);

  Future<String> summarize(String text, {int maxLength = 150}) async {
    if (text.trim().isEmpty) return '';
    final response = await _client.dio.post(
      ApiConfig.aiSummarize,
      data: {'text': text, 'max_length': maxLength},
    );
    return (response.data['result'] as String?) ?? 'No summary generated.';
  }

  Future<List<String>> extractActionItems(String text) async {
    if (text.trim().isEmpty) return [];
    final response = await _client.dio.post(
      ApiConfig.aiActionItems,
      data: {'text': text},
    );
    final raw = (response.data['result'] as String?) ?? '';
    return raw
        .split('\n')
        .map((e) => e.replaceAll(RegExp(r'^[-*•\d.]+\s*'), '').trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  Future<String> generateFlashcards(String text, {int count = 5}) async {
    final response = await _client.dio.post(
      ApiConfig.aiFlashcards,
      data: {'text': text, 'count': count},
    );
    return (response.data['result'] as String?) ?? '';
  }
}
