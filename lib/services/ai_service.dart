import 'ai_repository.dart';
import 'api_client.dart';

class AiService {
  // MODIFIED: delegates to backend AiRepository
  late final AiRepository _repo;

  AiService() {
    _repo = AiRepository(ApiClient());
  }

  Future<String> summarize(String text) async {
    return _repo.summarize(text);
  }

  Future<List<String>> extractActionItems(String text) async {
    return _repo.extractActionItems(text);
  }

  Future<String> generateFlashcards(String text, {int count = 5}) async {
    return _repo.generateFlashcards(text, count: count);
  }
}
