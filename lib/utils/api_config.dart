// ADDED: Centralised API configuration
import 'constants.dart';

class ApiConfig {
  static String get baseUrl => AppConstants.apiBaseUrl;

  static const String authRegister = '/auth/register';
  static const String authLogin = '/auth/login';
  static const String authMe = '/auth/me';

  static const String syncPush = '/sync/push';
  static const String syncPull = '/sync/pull';

  static const String aiSummarize = '/ai/summarize';
  static const String aiActionItems = '/ai/action-items';
  static const String aiFlashcards = '/ai/flashcards';

  static const String health = '/health';
}
