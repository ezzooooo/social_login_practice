import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:kakao_flutter_sdk_user/kakao_flutter_sdk_user.dart'
    as kakao;
import 'package:social_login_practice/firebase_options.dart';

import 'config/app_config.dart';
import 'screens/firebase_login_screen.dart';

// ==========================================================
// 앱 진입점 (main.dart)
// ==========================================================
// 소셜 로그인 실습을 위한 초기 설정을 수행합니다.
//
// [초기화 순서]
//   1. Flutter 엔진 초기화
//   2. Firebase 초기화
//   3. Google Sign-In 초기화 (v7.x 필수)
//   4. 카카오 SDK 초기화

void main() async {
  // 1. Flutter 엔진 초기화 (비동기 작업 전에 반드시 호출)
  WidgetsFlutterBinding.ensureInitialized();

  // 2. Firebase 초기화
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // 3. Google Sign-In 초기화 (v7.x 필수!)
  //    clientId는 iOS에서 필요합니다.
  //    Android는 google-services.json에서 자동 설정됩니다.
  await GoogleSignIn.instance.initialize(
    clientId: AppConfig.googleClientIdIOS,
    serverClientId: AppConfig.googleClientIdWeb,
  );

  // 4. 카카오 SDK 초기화
  //    app_config.dart에서 네이티브 앱 키를 설정하세요.
  kakao.KakaoSdk.init(nativeAppKey: AppConfig.kakaoNativeAppKey);

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '소셜 로그인 실습',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      home: const FirebaseLoginScreen(),
    );
  }
}
