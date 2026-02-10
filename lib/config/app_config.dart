// ==========================================================
// 앱 설정 (수강생이 직접 채워야 하는 부분!)
// ==========================================================
// 아래 TODO 부분을 각자의 API 키로 교체하세요.
// 자세한 발급 방법은 README.md를 참고하세요.

class AppConfig {
  // ============================================
  // 카카오 설정
  // ============================================

  /// 카카오 개발자 콘솔 > 앱 설정 > 앱 키 > Native app key
  static const String kakaoNativeAppKey = 'YOUR_KAKAO_NATIVE_APP_KEY';

  // ============================================
  // 구글 설정
  // ============================================

  /// Google Cloud Console > OAuth 2.0 Client ID (iOS 키)
  static const String googleClientIdIOS = 'YOUR_GOOGLE_CLIENT_ID_IOS';

  /// Google Cloud Console > OAuth 2.0 Client ID (브라우저 키)
  static const String googleClientIdWeb = 'YOUR_GOOGLE_CLIENT_ID_WEB';
}
