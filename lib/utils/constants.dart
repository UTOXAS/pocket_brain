class AppConstants {
  static const String appName = 'PocketBrain';
  // MODIFIED: use a current free-tier Flash model (gemini-1.5-flash is retired)
  static const String geminiModel = 'gemini-2.0-flash-lite';
  // Put your free Gemini API key here (or better: use --dart-define later)
  static const String geminiApiKey = String.fromEnvironment(
    'GEMINI_API_KEY',
    defaultValue: 'YOUR_FREE_GEMINI_KEY_HERE',
  );
  static const Duration syncDebounce = Duration(seconds: 3);

  // ADDED: Backend base URL (overridable via --dart-define=API_BASE_URL=...)
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue:
        'https://main-pocketbrain-backend-abdullahs-workspace.light-cloud.io',
  );
}
