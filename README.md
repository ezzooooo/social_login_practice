# Flutter 소셜 로그인 실습 (구글 + 카카오) - Firebase 방식

구글과 카카오 소셜 로그인을 Firebase Auth로 구현해보는 실습 프로젝트입니다.

---

## 프로젝트 구조

```
lib/
 ├── main.dart                              # 앱 시작점 (Firebase, Google, Kakao 초기화)
 ├── config/
 │    └── app_config.dart                   # API 키 설정 (여기를 수정!)
 ├── services/
 │    └── firebase/
 │         ├── firebase_google_auth_service.dart   # 구글 + Firebase (4-2)
 │         └── kakao_oidc_auth_service.dart        # 카카오 OIDC + Firebase (4-3-1)
 ├── screens/
 │    ├── firebase_login_screen.dart         # 로그인 화면 (구글/카카오 버튼)
 │    └── home_screen.dart                  # 로그인 후 사용자 정보 화면
 └── widgets/
      └── social_login_button.dart           # 로그인 버튼 위젯
```

---

## 사전 준비

시작하기 전에 아래가 설치되어 있어야 합니다:

- Flutter 3.22.0 이상 (`flutter --version`으로 확인)
- Android Studio 또는 Xcode
- 구글 계정
- 카카오 계정

---

## STEP 1: 카카오 개발자 설정

### 1-1. 앱 만들기

1. [카카오 개발자 콘솔](https://developers.kakao.com/)에 접속
2. **로그인** 후 상단의 **[내 애플리케이션]** 클릭
3. **[애플리케이션 추가하기]** 클릭
4. 앱 이름 입력 (예: `소셜로그인실습`) → **저장**

### 1-2. 앱 키 복사

1. 생성된 앱 클릭 → **[앱 설정] > [앱] > [플랫폼 키]**
2. 아래 2개를 복사해두세요:

| 키 이름 | 어디에 사용하나요? |
|---------|-------------------|
| **Native app key** | Flutter 앱 초기화, Android/iOS 설정 |
| **REST API 키** | Firebase OIDC 설정 |

### 1-3. 카카오 로그인 활성화

1. **[카카오 로그인] > [일반]** 메뉴 클릭
2. **활성화 설정** → **ON**

### 1-4. OpenID Connect 활성화 (중요!)

1. **[카카오 로그인] > [일반]** 탭
2. **OpenID Connect 활성화** → **ON**

> 이걸 켜야 ID Token(JWT)이 발급됩니다!

### 1-5. 동의 항목 설정

1. **[카카오 로그인] > [동의항목]** 메뉴
2. 아래 항목을 **필수 동의** 또는 **선택 동의**로 설정:
   - 닉네임
   - 프로필 사진

### 1-6. 플랫폼 등록

**[앱 설정] > [플랫폼 키] > [Default Native AppKey]**메뉴에서:

**Android:**
1. **[Android 플랫폼 등록]** 클릭
2. 패키지명: `com.example.social_login_practice`
3. 키 해시 등록 (아래 명령어로 확인):

```bash
# Mac/Linux
keytool -exportcert -alias androiddebugkey -keystore ~/.android/debug.keystore -storepass android -keypass android | openssl dgst -sha1 -binary | openssl base64

# Windows
keytool -exportcert -alias androiddebugkey -keystore %USERPROFILE%\.android\debug.keystore -storepass android -keypass android | openssl dgst -sha1 -binary | openssl base64
```

> 출력된 값 (예: `XXXXXXXXXXXXXXXXXXXX=`)을 키 해시에 입력!

**iOS:**
1. **[iOS 플랫폼 등록]** 클릭
2. 번들 ID: `com.example.socialLoginPractice`

### 1-7. Client Secret 생성

1. **[앱] > [플랫폼 키] > [Default Rest API Key]** 탭
2. **클라이언트 시크릿** → **카카오 로그인** → **코드 복사** 클릭
3. 네이티브 앱 키, REST API 키 복사해두었던 곳에 저장

### 1-8. Redirect URI 설정

1. **[앱] > [플랫폼 키] > [Default Rest API Key]** 탭
2. **카카오 로그인 리다이렉트 URI** 설정

```
https://YOUR-FIREBASE-PROJECT-ID.firebaseapp.com/__/auth/handler
```

> Firebase 프로젝트 ID는 STEP 2에서 만든 후 확인할 수 있습니다.

---

## STEP 2: Firebase 설정

### 2-1. Firebase 프로젝트 생성

1. [Firebase 콘솔](https://console.firebase.google.com/)에 접속
2. **[새 Firebase 프로젝트 만들기]** 클릭
3. 프로젝트 이름 입력 → **계속** → **프로젝트 만들기**

### 2-2. Firebase에 Flutter 앱 등록

1. Firebase 프로젝트에서 **앱 추가** → **Flutter 아이콘(+)** 클릭
2. **Firebase CLI 설치** (안 했다면):
   ```bash
   npm install -g firebase-tools
   ```
3. **FlutterFire CLI 설치**:
   ```bash
   dart pub global activate flutterfire_cli
   ```
4. 프로젝트 폴더에서 실행:
   ```bash
   flutterfire configure
   ```
5. Firebase 프로젝트 선택 → 플랫폼 선택 (Android, iOS)
6. 자동으로 `firebase_options.dart` 파일이 생성됩니다!

### 2-3. Android SHA-1 디버그 지문 등록 (중요!)

Google 로그인이 Android에서 작동하려면 **SHA-1 디버그 지문**을 Firebase에 등록해야 합니다.

**1) SHA-1 지문 확인:**

```bash
# Mac/Linux
keytool -exportcert -alias androiddebugkey -keystore ~/.android/debug.keystore -storepass android -keypass android | openssl dgst -sha1 | awk '{print $NF}' | sed 's/\(..\)/\1:/g; s/:$//' | tr 'a-f' 'A-F'

# Windows
keytool -exportcert -alias androiddebugkey -keystore %USERPROFILE%\.android\debug.keystore -storepass android -keypass android | openssl dgst -sha1
```

> 출력 형태: `87:89:FF:B6:16:4C:D7:E4:64:4E:B7:40:BF:53:9C:0F:98:6E:BC:25`

**2) Firebase Console에 등록:**

1. [Firebase 콘솔](https://console.firebase.google.com/) → 프로젝트 선택
2. **프로젝트 설정** (톱니바퀴 아이콘) → **일반** 탭
3. **내 앱** 섹션에서 Android 앱 클릭
4. **디지털 지문 추가** 클릭 → 위에서 확인한 SHA-1 값 입력 → **저장**

**3) `google-services.json` 다시 다운로드:**

> SHA-1 등록 후 반드시 다시 다운로드해야 합니다!

1. 같은 페이지(**프로젝트 설정 > 일반**)에서 `google-services.json` **다운로드** 클릭
2. 다운받은 파일을 `android/app/google-services.json`에 **덮어쓰기**

> 다시 받은 파일의 `oauth_client` 배열에 Client ID가 채워져 있어야 정상입니다.
> 비어있다면(`"oauth_client": []`) SHA-1 등록이 안 된 것이니 다시 확인하세요.

### 2-4. Firebase Authentication - 구글 로그인 활성화

1. Firebase 콘솔 → **[빌드]** → **[Authentication]** → **[시작하기]**
2. **[Sign-in method]** 탭
3. **Google** 제공업체 활성화:
   - 프로젝트 지원 이메일 선택 → **저장**

### 2-5. 설정 파일 다시 다운로드 (중요!)

> Google 로그인을 활성화하면 OAuth 클라이언트가 자동 생성됩니다.
> **반드시 설정 파일을 다시 다운로드**해야 OAuth 정보가 포함됩니다!

Firebase 콘솔 → **프로젝트 설정** (톱니바퀴) → **일반** 탭에서:

**Android:** `google-services.json` 다시 다운로드 → `android/app/`에 덮어쓰기
- `oauth_client` 배열에 Client ID가 채워져 있어야 정상

**iOS:** `GoogleService-Info.plist` 다시 다운로드 → `ios/Runner/`에 덮어쓰기
- `CLIENT_ID`와 `REVERSED_CLIENT_ID` 항목이 포함되어 있어야 정상
- `REVERSED_CLIENT_ID` 값은 STEP 3-5에서 iOS URL Scheme 등록에 사용합니다

### 2-6. Firebase Authentication - 카카오 OIDC 설정

1. Firebase 콘솔 → **[빌드]** → **Authentication** → **Sign-in method**
2. **[새 제공업체 추가]** → **OpenID Connect** 선택
3. **[Identity Platform]** 업그레이드
4. 아래 정보 입력:

| 항목 | 값 |
|------|-----|
| 이름 | `kakao` |
| 클라이언트 ID | 카카오 **REST API 키** (STEP 1-2) |
| 발급자 (Issuer) | `https://kauth.kakao.com` |
| 클라이언트 보안 비밀번호 | 카카오 **Client Secret** (STEP 1-7) |

5. **[콜백 URL]** 복사 → **[카카오 로그인 리다이렉트 URI]**에 붙여넣기 후 저장
6. **저장** → Provider ID가 `oidc.kakao`로 자동 생성됩니다.

> Identity Platform 업그레이드가 필요합니다 (무료 한도 내 사용 가능).

---

## STEP 3: 프로젝트 코드 설정

### 3-1. API 키 입력

`lib/config/app_config.dart` 파일을 열고 키를 입력하세요:

```dart
class AppConfig {
  // 카카오 (STEP 1-2에서 복사한 키)
  static const String kakaoNativeAppKey = '여기에_네이티브앱키_입력';

  // 구글 (Google Cloud Console에서 확인)
  static const String googleClientIdIOS = '여기에_iOS_클라이언트ID_입력';
  static const String googleClientIdWeb = '여기에_웹_클라이언트ID_입력';
}
```

> Google Client ID는 [Google Cloud Console](https://console.cloud.google.com/) > API 및 서비스 > 사용자 인증 정보에서 확인할 수 있습니다.
> Firebase 프로젝트를 만들면 자동으로 생성되어 있습니다.

### 3-2. Firebase Options 연결

`lib/main.dart`에서 import를 추가하세요:

```dart
import 'firebase_options.dart';

// main() 함수 안에서 아래처럼 수정:
await Firebase.initializeApp(
  options: DefaultFirebaseOptions.currentPlatform,  // 이 부분 추가!
);
```

### 3-3. Android 설정: google-services 플러그인 활성화 (중요!)

`android/app/build.gradle.kts`를 열고 `google-services` 플러그인이 활성화되어 있는지 확인하세요:

```kotlin
plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
    id("com.google.gms.google-services")  // ← 이 줄이 있어야 합니다!
}
```

> `flutterfire configure`를 실행하면 `google-services.json` 파일이 자동 생성되지만,
> 이 플러그인이 활성화되어 있어야 Android에서 해당 파일을 읽을 수 있습니다.
> 주석 처리(`//`)되어 있다면 반드시 주석을 제거하세요!

### 3-4. Android 설정: 카카오 Redirect URI

`android/app/src/main/AndroidManifest.xml`에서 `{YOUR_KAKAO_NATIVE_APP_KEY}` 부분을 실제 키로 교체:

```xml
<data android:scheme="kakao{YOUR_KAKAO_NATIVE_APP_KEY}"
      android:host="oauth"/>
```

예시: 네이티브 앱 키가 `abc123def456`이라면:
```xml
<data android:scheme="kakaoabc123def456"
      android:host="oauth"/>
```

> 주의: `kakao` 뒤에 공백 없이 바로 키를 붙이세요!

### 3-5. iOS 설정: URL Scheme (카카오 + 구글)

`ios/Runner/Info.plist`의 `CFBundleURLTypes`에 **카카오**와 **구글** 두 가지 URL Scheme이 등록되어야 합니다.

**카카오:** `{YOUR_KAKAO_NATIVE_APP_KEY}` 부분을 실제 키로 교체:

```xml
<string>kakao{YOUR_KAKAO_NATIVE_APP_KEY}</string>
```

**구글 (중요!):** Google Cloud Console에서 iOS 클라이언트 ID를 확인하고, **reversed client ID**를 URL Scheme에 추가해야 합니다.

> iOS 클라이언트 ID가 `330222996234-abcdefg.apps.googleusercontent.com`이라면,
> URL Scheme은 `com.googleusercontent.apps.330222996234-abcdefg`입니다.

```xml
<dict>
    <key>CFBundleTypeRole</key>
    <string>Editor</string>
    <key>CFBundleURLName</key>
    <string>google-sign-in</string>
    <key>CFBundleURLSchemes</key>
    <array>
        <string>com.googleusercontent.apps.{YOUR_IOS_CLIENT_ID 숫자부분}</string>
    </array>
</dict>
```

> `GoogleService-Info.plist`의 `REVERSED_CLIENT_ID` 값을 그대로 복사해서 넣으면 됩니다.

---

## STEP 4: 패키지 설치 및 실행

```bash
# 1. 패키지 설치
flutter pub get

# 2. 실행 (Android)
flutter run

# 2. 실행 (iOS - Mac에서만)
flutter run
```

---

## STEP 5: 앱 사용법

1. 앱을 실행하면 **로그인 화면**이 나옵니다
2. **Google로 로그인** 또는 **카카오로 로그인** 버튼 클릭
3. 로그인 성공 시 사용자 정보 + OAuth 7단계 흐름 확인!

---

## 자주 발생하는 에러와 해결법

### "GoogleSignInException: canceled - [16] Account reauth failed"
- **원인 1**: Firebase에 SHA-1 디버그 지문이 등록되지 않아 `google-services.json`의 `oauth_client`가 비어있음
- **해결 1**: STEP 2-3을 따라 SHA-1 등록 후 `google-services.json` 다시 다운로드
- **원인 2**: `google-services` 플러그인이 비활성화되어 Android에서 `google-services.json`을 읽지 못함
- **해결 2**: `android/app/build.gradle.kts`에서 `id("com.google.gms.google-services")`가 주석 처리되어 있지 않은지 확인 (STEP 3-3 참고)

### "Your app is missing support for the following URL schemes" (iOS)
- **원인**: iOS에서 Google Sign-In에 필요한 reversed client ID URL Scheme이 `Info.plist`에 없음
- **해결**: `GoogleService-Info.plist`의 `REVERSED_CLIENT_ID` 값을 `Info.plist`의 `CFBundleURLSchemes`에 추가 (STEP 3-5 참고)

### "PlatformException(sign_in_failed, ...)"
- **원인**: Google OAuth 설정이 잘못됨
- **해결**: SHA-1 지문이 Google Cloud Console에 등록되어 있는지 확인

### "KakaoClientException: ..."
- **원인**: 카카오 Native App Key가 잘못됨
- **해결**: `app_config.dart`의 키가 카카오 콘솔의 키와 일치하는지 확인

### "CANCELED" (카카오 로그인)
- **원인**: Android에서 Redirect URI 설정 오류
- **해결**: `AndroidManifest.xml`에서 `kakao{앱키}://oauth` 형태인지 확인

### "No Firebase App" 에러
- **원인**: Firebase 초기화가 안 됨
- **해결**: `flutterfire configure` 실행 후 `firebase_options.dart` import 확인

### iOS에서 카카오톡 앱 로그인 안 됨
- **원인**: URL Scheme 설정 누락
- **해결**: `Info.plist`에 `kakao{앱키}` URL Scheme이 등록되어 있는지 확인

---

## 파일별 학습 포인트

| 파일 | 학습 내용 | 문서 |
|------|----------|------|
| `firebase_google_auth_service.dart` | credential()과 signInWithCredential()의 역할 | 4-2 |
| `kakao_oidc_auth_service.dart` | OIDC 커스텀 제공업체로 서버 없이 Firebase 연동 | 4-3-1 |
| `firebase_login_screen.dart` | StreamBuilder로 인증 상태 실시간 감지 | 4장 |

---

## 실습 과제 체크리스트

### 과제 1: 기본 로그인 UI
- [ ] 구글 로그인 버튼 클릭 → 로그인 성공 확인
- [ ] 카카오 로그인 버튼 클릭 → 로그인 성공 확인
- [ ] 로그인 실패 시 에러 메시지 표시 확인
- [ ] 로딩 중 버튼 비활성화 확인

### 과제 2: Firebase 연동 이해
- [ ] `signInWithCredential()`이 하는 일 이해 (문서 4-2 참고)
- [ ] StreamBuilder로 로그인 상태 자동 감지 확인
- [ ] Firebase 콘솔 Authentication에서 생성된 사용자 확인

### 과제 3: 로그아웃 / 에러 처리
- [ ] 로그아웃 후 로그인 화면으로 자동 전환 확인
- [ ] 인터넷 끊고 로그인 시도 → 에러 처리 확인
- [ ] 구글 로그인 → 로그아웃 → 카카오 로그인 전환 테스트

---

## 다른 Flutter 프로젝트에 적용하기

이 프로젝트에서 해결한 iOS 빌드 이슈들은 다른 Flutter + Firebase 프로젝트에서도 동일하게 발생할 수 있습니다.

### Xcode 26 + Flutter 호환성 (Explicitly Built Modules 오류)

Xcode 26에서 `Unable to find module dependency: 'Flutter'` 에러가 발생하면:

`ios/Flutter/Debug.xcconfig`와 `ios/Flutter/Release.xcconfig`에 아래 내용을 추가하세요:

```
SWIFT_ENABLE_EXPLICIT_MODULES = NO
_EXPERIMENTAL_SWIFT_EXPLICIT_MODULES = NO
CLANG_ENABLE_EXPLICITLY_BUILT_MODULES = NO
```

### CocoaPods → Swift Package Manager (SPM) 마이그레이션

Flutter 3.38+ 에서는 SPM이 기본입니다. 기존 CocoaPods 프로젝트를 SPM으로 전환하려면:

```bash
# 1. CocoaPods 제거
cd ios
pod deintegrate
rm -f Podfile Podfile.lock
rm -rf Pods

# 2. Flutter clean & rebuild
cd ..
flutter clean
flutter pub get
flutter build ios
```

> SPM 전환 후에도 CocoaPods 관련 빌드 에러가 나면, `ios/Runner.xcodeproj/project.pbxproj`에서
> `[CP] Check Pods Manifest.lock` 빌드 페이즈가 남아있는지 확인하고 삭제하세요.

### iOS Deployment Target 15.0 이상 설정

Firebase SPM 패키지는 iOS 15.0 이상을 요구합니다. `Runner.xcodeproj/project.pbxproj`에서 `IPHONEOS_DEPLOYMENT_TARGET`을 `15.0`으로 변경하세요.

Xcode에서: **Runner 프로젝트 > General > Minimum Deployments > iOS 15.0**

### Flutter.xcframework 권한 오류 (Permission denied)

`flutter build ios`에서 `Flutter.xcframework`에 대한 `Permission denied` 에러가 발생하면:

```bash
# Flutter 엔진 캐시 초기화
sudo rm -rf ~/flutter/bin/cache/artifacts/engine/ios*
flutter precache --ios
```

> Flutter SDK 경로는 `which flutter`로 확인하세요.

---

## 참고 자료

- [google_sign_in 패키지](https://pub.dev/packages/google_sign_in)
- [firebase_auth 패키지](https://pub.dev/packages/firebase_auth)
- [kakao_flutter_sdk 패키지](https://pub.dev/packages/kakao_flutter_sdk)
- [카카오 로그인 Flutter 문서](https://developers.kakao.com/docs/latest/ko/kakaologin/flutter)
- [카카오 OIDC 문서](https://developers.kakao.com/docs/latest/ko/kakaologin/common#oidc)
- [Firebase OIDC 인증 문서](https://firebase.google.com/docs/auth/web/openid-connect)
