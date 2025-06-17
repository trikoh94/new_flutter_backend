
class AIConfig {
  // API 기본 URL
  static const String baseUrl = String.fromEnvironment(
    'AI_API_BASE_URL',
    defaultValue: 'https://ideation-hub-backend.vercel.app/api',
  );

  // API 엔드포인트
  static String get quickIdeaEndpoint => '$baseUrl/groq/quick-ideas';
  static String get generateIdeaEndpoint => '$baseUrl/groq/generate-ideas';
  static String get analyzeIdeasEndpoint => '$baseUrl/groq/analyze-ideas';
  static String get generatePortfolioEndpoint =>
      '$baseUrl/groq/generate-portfolio';
  static String get editPortfolioEndpoint => '$baseUrl/groq/edit-portfolio';

  // API 요청 헤더
  static Map<String, String> get headers {
    const apiKey = String.fromEnvironment('GROQ_API_KEY', defaultValue: '');
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $apiKey',
    };
  }

  // 에러 메시지
  static const Map<String, String> errorMessages = {
    'timeout': '요청 시간이 초과되었습니다. 다시 시도해주세요.',
    'network_error': '네트워크 연결에 문제가 있습니다. 인터넷 연결을 확인해주세요.',
    'api_error': 'API 서버에 문제가 발생했습니다. 잠시 후 다시 시도해주세요.',
    'invalid_response': '서버로부터 잘못된 응답을 받았습니다. 다시 시도해주세요.',
    'unauthorized': '인증에 실패했습니다. API 키를 확인해주세요.',
  };

  // Request configuration
  static const int timeout = 30; // seconds
  static const int maxRetries = 3;

  // Model configuration
  static const String defaultModel = 'llama-3.3-70b-versatile';
  static const double defaultTemperature = 0.7;
  static const int maxTokens = 2000;

  // Feature flags
  static const bool enableStreaming = true;
  static const bool enableCache = true;

  // Cache configuration
  static const Map<String, dynamic> cacheConfig = {
    'duration': Duration(hours: 1),
    'maxSize': 100,
  };
}
