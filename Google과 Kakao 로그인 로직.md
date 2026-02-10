# Flutter 소셜 로그인(구글·카카오) 수업 구성안 (실무 기준)

> **최종 업데이트**: 2026년 2월
> **패키지 버전**: google_sign_in 7.2.0 / firebase_auth 6.1.4 / kakao_flutter_sdk 1.10.0

---

## 📋 목차

| 장      | 내용                  | 비고                        |
| ------- | --------------------- | --------------------------- |
| 1~2장   | 개념 이해             | OAuth 2.0, 구글/카카오 차이 |
| 3장     | Flutter SDK 사용법    | 모든 방식의 공통 기반       |
| **4장** | **🔥 Firebase 방식**  | 서버 구축 없이 빠른 개발    |
| **5장** | **🌐 자체 서버 방식** | 완전한 제어권, 실무 표준    |
| 6~10장  | 공통                  | 어떤 방식이든 적용          |

> 💡 **4장과 5장은 택 1입니다!** 프로젝트 상황에 맞게 선택하세요.

1. [소셜 로그인 개념 + OAuth 2.0](#1️⃣-소셜-로그인-개념--oauth-20-전체-그림)
2. [구글 vs 카카오 차이](#2️⃣-구글-로그인-vs-카카오-로그인-차이)
3. [Flutter SDK 기반 로그인 흐름](#3️⃣-flutter-sdk-기반-로그인-흐름)
4. [🔥 Firebase 방식 구현](#4️⃣-firebase-방식-구현) ← BaaS (Firebase, Supabase)
5. [🌐 REST API 방식 구현](#5️⃣-rest-api-방식-구현-자체-서버) ← 자체 백엔드 (Node.js, Spring 등)
6. [사용자 식별 & 계정 설계](#6️⃣-사용자-식별--계정-설계-전략)
7. [로그인 상태 유지 & 토큰 전략](#7️⃣-로그인-상태-유지--토큰-전략)
8. [로그아웃 / 탈퇴 / 연결 해제](#8️⃣-로그아웃--탈퇴--연결-해제-차이)
9. [실무에서 터지는 문제들](#9️⃣-실무에서-실제로-터지는-문제들)
10. [실습 과제](#🔟-실습-과제-구성)

---

## 1️⃣ 소셜 로그인 개념 + OAuth 2.0 전체 그림

### 1-1. 수업 목표

- "로그인 버튼 누르면 끝"이라는 인식을 깨기
- **인증(Authentication)** 과 **인가(Authorization)** 의 차이 이해
- 왜 모든 소셜 로그인이 OAuth 2.0을 쓰는지 이해

---

### 1-2. 로그인 vs 인증 vs 인가

| 개념                     | 설명                                           | 예시                                       |
| ------------------------ | ---------------------------------------------- | ------------------------------------------ |
| **로그인(Login)**        | 사용자가 서비스에 접속 시도하는 행위 (UI 관점) | 로그인 버튼 클릭                           |
| **인증(Authentication)** | "이 사용자가 누구인지" 증명                    | 구글이 "이 사람은 user@gmail.com이다" 확인 |
| **인가(Authorization)**  | 인증된 사용자가 무엇을 할 수 있는지            | 글 작성, 결제, 관리자 기능                 |

💡 **생각해보기**

> "카카오 로그인에 성공했으면, 우리 서비스에서도 자동으로 로그인일까?"

**정답**: 아니다. 카카오가 인증해준 것일 뿐, 우리 서비스의 로그인은 별개다.

---

### 1-3. OAuth 2.0이 필요한 이유

#### 기존 방식의 문제

- 서비스마다 ID/PW 생성
- 비밀번호 유출 위험
- 관리 비용 증가

#### OAuth의 핵심 아이디어

> "비밀번호를 주지 말고, **토큰**을 주자"

---

### 1-4. OAuth 2.0 주요 등장인물

| 역할                 | 설명                   | 예시                    |
| -------------------- | ---------------------- | ----------------------- |
| Resource Owner       | 사용자                 | 앱 사용자               |
| Client               | Flutter 앱             | 우리가 만든 앱          |
| Authorization Server | 인증 서버              | 구글/카카오 로그인 서버 |
| Resource Server      | 사용자 정보 API        | 구글/카카오 프로필 API  |
| Access Token         | API 호출 권한          | 프로필 조회용 토큰      |
| ID Token             | 사용자 식별 정보 (JWT) | 구글, 카카오(OIDC) 제공 |

---

### 1-5. OAuth 전체 흐름

```
    User                App                 Google/Kakao          Server
    |                   |                      |                     |
    |     1. 로그인 버튼   |                      |                     |
    |------------------>|                      |                     |
    |                   |                      |                     |
    |                   |      2. 로그인 요청     |                     |
    |                   |--------------------->|                     |
    |                   |                      |                     |
    |      3. 로그인 화면  |                      |                     |
    |<------------------|<---------------------|                     |
    |                   |                      |                     |
    |  4. ID/PW 입력     |                      |                     |
    |------------------>|--------------------->|                     |
    |                   |                      |                     |
    |                   |    5. 소셜 토큰 발급    |                     |
    |                   |<---------------------|                     |
    |                   |                      |                     |
    |                   |     6. 소셜 토큰 전달                         |
    |                   |------------------------------------------->|
    |                   |                      |                     |
    |                   |     7. 서비스 JWT 발급                        |
    |                   |<-------------------------------------------|
    |                   |                      |                     |
```

#### 🔑 5단계 vs 7단계: 토큰의 차이

| 구분       | 5단계: 소셜 토큰          | 7단계: 서비스 JWT              |
| ---------- | ------------------------- | ------------------------------ |
| **발급자** | Google / Kakao            | 우리 서버 (Firebase 등)        |
| **용도**   | "이 사람이 누구인지" 증명 | "우리 서비스 로그인 완료" 증명 |
| **사용처** | 우리 서버에 전달용        | 우리 서비스 API 호출용         |
| **수명**   | 짧음 (1시간 내외)         | 우리가 설정 (1시간~30일)       |

```
┌──────────────────────────────────────────────────────────────────┐
│                       토큰 흐름 상세                                │
├──────────────────────────────────────────────────────────────────┤
│                                                                  │
│[5단계] Google/Kakao가 발급하는 토큰                                   │
│  ┌────────────────────────────────────────────────────────────┐  │
│  │• Access Token: 소셜 API 호출용 (프로필 조회 등)                  │  │
│  │• ID Token (JWT): 사용자 신원 증명 (sub, email 등 포함)           │  │
│  │                                                            │  │
│  │→ 이 토큰으로 "구글/카카오 서비스"를 이용할 수 있음                    │  │
│  │→ 하지만 "우리 서비스"에서는 사용 불가!                             │  │
│  └────────────────────────────────────────────────────────────┘  │
│                             ↓                                    │
│                    6단계: 서버로 전달                                │
│                             ↓                                    │
│[7단계] 우리 서버가 발급하는 토큰                                        │
│  ┌────────────────────────────────────────────────────────────┐  │
│  │• 서비스 Access Token (JWT): 우리 API 호출용                    │  │
│  │• 서비스 Refresh Token: Access Token 갱신용                    │  │
│  │                                                            │  │
│  │→ 이 토큰으로 "우리 서비스"를 이용할 수 있음                         │  │
│  │→ 구글/카카오와는 무관한 우리만의 토큰                               │  │
│  └────────────────────────────────────────────────────────────┘  │
│                                                                  │
└──────────────────────────────────────────────────────────────────┘
```

💡 **생각해보기**

> "5단계에서 받은 구글 토큰으로 우리 서비스 API를 호출할 수 있을까요?"

**정답**: 아니오. 구글 토큰은 구글 서비스용이고, 우리 서비스용 토큰은 따로 발급받아야 합니다.

#### 💡 "Server"는 무엇이 될 수 있나요?

위 다이어그램의 **Server**는 다음 중 하나가 됩니다:

| Server 종류     | 설명               | 6~7단계 처리 방식          |
| --------------- | ------------------ | -------------------------- |
| **Firebase**    | Google의 BaaS      | Firebase Auth가 자동 처리  |
| **Supabase**    | 오픈소스 BaaS      | Supabase Auth가 자동 처리  |
| **자체 백엔드** | Node.js, Spring 등 | 직접 토큰 검증 및 JWT 발급 |

```
┌──────────────────────────────────────────────────────────────────┐
│                         Server 선택지                              │
├──────────────┬──────────────┬────────────────────────────────────┤
│  Firebase    │  Supabase    │              자체 백엔드              │
│              │              │    (Node.js, Spring, Django 등)     │
├──────────────┼──────────────┼────────────────────────────────────┤
│   서버 구축 X  │   서버 구축 X  │             서버 구축 필요             │
│   빠른 개발    │   빠른 개발    │             완전한 제어권              │
│ Firebase 종속 │   오픈소스     │           어떤 DB든 사용 가능          │
└──────────────┴──────────────┴────────────────────────────────────┘
```

💡 **핵심 포인트**

> "5단계까지는 **우리 서버가 아무것도 안 했다**. 진짜 로그인은 6~7단계다."
>
> "이 Server 자리에 Firebase를 쓰면 4장, 직접 만들면 5장 내용이에요."

---

## 2️⃣ 구글 로그인 vs 카카오 로그인 차이

### 2-1. 핵심 차이 표

| 항목            | 구글                | 카카오                                |
| --------------- | ------------------- | ------------------------------------- |
| OAuth 표준 준수 | 매우 높음           | OIDC 지원 (opt-in)                    |
| ID Token        | ✅ 기본 제공 (JWT)  | ✅ OIDC 활성화 시 제공 (JWT)          |
| 사용자 고유값   | `sub` (절대 불변)   | `sub` (OIDC) / `id` (REST API)        |
| 이메일          | 거의 항상 제공      | **동의 필요**                         |
| 프로필          | 기본 제공           | **동의 필요**                         |
| 탈퇴 후 재가입  | 동일 ID             | **바뀔 수 있음** (unlink 시)          |
| JWKS 엔드포인트 | accounts.google.com | kauth.kakao.com/.well-known/jwks.json |

---

### 2-2. 카카오 OIDC (OpenID Connect) 지원

> **2023년부터 카카오도 OIDC를 공식 지원합니다!**

#### 활성화 방법

1. [카카오 개발자 콘솔](https://developers.kakao.com/) 접속
2. 앱 선택 → **[카카오 로그인] > [일반] > [OpenID Connect]**
3. **OpenID Connect 활성화** 토글 ON
4. 로그인 시 scope에 `openid` 추가

#### OIDC 활성화 시 장점

| 항목             | Access Token만 사용 | ID Token (OIDC) 사용     |
| ---------------- | ------------------- | ------------------------ |
| 사용자 정보 획득 | API 호출 필요       | 토큰 자체에 포함         |
| 서버 검증 방식   | 카카오 API 호출     | JWT 서명 검증 (오프라인) |
| 네트워크 의존성  | 카카오 서버 필수    | 공개키 캐싱 가능         |
| 보안 수준        | 보통                | 높음 (표준 준수)         |

---

### 2-3. 실무 이슈 예시

#### ❌ 잘못된 설계

```dart
// 절대 하면 안 되는 코드
final userId = kakaoUser.kakaoAccount?.email; // 이메일을 ID로 사용
```

#### 발생하는 문제

| 상황                  | 결과               |
| --------------------- | ------------------ |
| 카카오 이메일 미제공  | 로그인 실패        |
| 이메일 변경           | 계정 분리          |
| 카카오 탈퇴 후 재가입 | 다른 사람으로 인식 |

#### ✅ 올바른 설계

```dart
// 항상 provider의 고유 ID 사용
final kakaoUniqueId = 'kakao_${kakaoUser.id}';
final googleUniqueId = 'google_${googleUser.id}'; // sub 값
```

💡 **결론**

> "소셜 제공자의 **고유 ID만이 진짜 식별자**다"

---

### 2-4. JWKS (JSON Web Key Set) 상세

> ID Token(JWT)의 서명을 검증하려면 **공개 키**가 필요하다. JWKS는 그 공개 키를 제공하는 표준 방식이다.

#### JWKS란?

JWT는 서명(Signature)이 포함되어 있어 위변조를 감지할 수 있다. 이 서명을 검증하려면:

- **대칭 키 (HS256)**: 서명할 때와 검증할 때 같은 비밀 키 사용 → JWKS 불필요
- **비대칭 키 (RS256)**: 개인 키로 서명, **공개 키로 검증** → JWKS 필요

구글과 카카오는 모두 **RS256 (비대칭 키)**를 사용하므로, 공개 키를 외부에 제공해야 한다. 이때 사용하는 표준이 **JWKS (JSON Web Key Set)**이다.

```
┌──────────────────────────────────────────────────────────────────┐
│                    JWKS가 필요한 이유                               │
│                                                                  │
│  [인증 서버]                         [우리 서버]                     │
│   개인 키로 JWT 서명 ──────────────▶ 공개 키로 JWT 검증                 │
│                                       ↑                          │
│                              공개 키를 어디서 가져오지?                │
│                                       ↓                          │
│                              JWKS 엔드포인트에서!                    │
│                                                                  │
│  https://kauth.kakao.com/.well-known/jwks.json                   │
│  https://www.googleapis.com/oauth2/v3/certs                      │
└──────────────────────────────────────────────────────────────────┘
```

#### JWKS 응답 구조

```json
{
  "keys": [
    {
      "kty": "RSA",
      "kid": "abc123",
      "use": "sig",
      "alg": "RS256",
      "n": "0vx7agoebGcQSuu...(Base64URL 인코딩된 모듈러스)",
      "e": "AQAB"
    },
    {
      "kty": "RSA",
      "kid": "def456",
      "use": "sig",
      "alg": "RS256",
      "n": "pjdss8ZaDfEH...",
      "e": "AQAB"
    }
  ]
}
```

| 필드  | 의미             | 설명                                                         |
| ----- | ---------------- | ------------------------------------------------------------ |
| `kty` | Key Type         | 키 알고리즘 종류. `RSA`, `EC`(타원곡선) 등                   |
| `kid` | Key ID           | 키 식별자. JWT 헤더의 `kid`와 매칭하여 검증 키를 선택        |
| `use` | Public Key Use   | `sig`(서명 검증) 또는 `enc`(암호화)                          |
| `alg` | Algorithm        | 서명 알고리즘. `RS256` 등                                    |
| `n`   | Modulus          | RSA 공개 키의 모듈러스 (Base64URL 인코딩)                    |
| `e`   | Exponent         | RSA 공개 키의 지수. 보통 `AQAB` (= 65537)                   |

#### JWT 검증 흐름 (with JWKS)

```
  클라이언트              우리 서버                     인증 서버 (Google/Kakao)
     │                      │                                │
     │──── JWT 포함 요청 ────▶│                                │
     │                      │                                │
     │                      │ 1. JWT 헤더에서 kid 추출          │
     │                      │  {"kid":"abc123","alg":"RS256"}│
     │                      │                                │
     │                      │───── 2. JWKS 엔드포인트 요청 ─────▶│
     │                      │                                │
     │                      │◀────── 3. 공개 키 집합 반환 ───────│
     │                      │                                │
     │                      │ 4. kid 매칭되는 키 선택            │
     │                      │ 5. 공개 키로 서명 검증              │
     │                      │ 6. 페이로드 클레임 확인             │
     │                      │    (iss, aud, exp, sub)        │
     │                      │                                │
     │◀──── 응답 ────────────│                                │
```

**단계별 설명:**

1. JWT의 헤더를 Base64URL 디코딩하여 `kid`(Key ID)와 `alg`(알고리즘)을 추출
2. JWKS 엔드포인트에서 공개 키 목록을 가져옴
3. JWT 헤더의 `kid`와 JWKS의 `kid`를 비교하여 올바른 공개 키를 선택
4. 선택한 공개 키로 JWT의 서명을 암호학적으로 검증
5. `exp`(만료), `iss`(발급자), `aud`(대상) 등 클레임 확인

#### 키 로테이션 (Key Rotation)

JWKS가 중요한 이유 중 하나는 **서비스 중단 없이 키를 교체**할 수 있기 때문이다.

```
시점 1: JWKS에 키 A만 존재
  keys: [A]

시점 2: 새 키 B 추가 (A도 유지) ← 전환 기간
  keys: [A, B]
  - 새 JWT는 키 B로 서명
  - 기존 JWT는 여전히 키 A로 검증 가능

시점 3: 키 A 제거 (기존 JWT 만료 후)
  keys: [B]
```

→ API 서버 재배포 없이 키 교체 가능
→ 키 유출 시에도 빠르게 대응 가능

#### JWKS 캐싱 전략

매 요청마다 JWKS를 호출하면 성능 문제가 생기므로, 서버에서는 반드시 캐싱해야 한다.

| 전략                 | 설명                                                  |
| -------------------- | ----------------------------------------------------- |
| **TTL 캐싱**         | 일정 시간(예: 24시간) 동안 JWKS 응답을 캐시           |
| **kid 미스 시 재조회** | 캐시된 키 중 `kid`가 매칭되지 않으면 JWKS를 다시 조회 |

본 문서 5장의 서버 코드에서 `jwks-rsa` 라이브러리가 이 캐싱을 자동 처리한다:

```javascript
// 5장 서버 코드에서 사용하는 JWKS 클라이언트
const kakaoJwks = jwksClient({
  jwksUri: "https://kauth.kakao.com/.well-known/jwks.json",
  cache: true,               // ← TTL 캐싱
  cacheMaxAge: 86400000,     // ← 24시간
  rateLimit: true,           // ← 과도한 요청 방지
  jwksRequestsPerMinute: 10, // ← 분당 최대 10회
});
```

#### 구글 vs 카카오 JWKS 엔드포인트

| 제공자   | JWKS 엔드포인트                                                                    |
| -------- | ---------------------------------------------------------------------------------- |
| Google   | `https://www.googleapis.com/oauth2/v3/certs`                                       |
| Kakao    | `https://kauth.kakao.com/.well-known/jwks.json`                                   |
| Apple    | `https://appleid.apple.com/auth/keys`                                              |
| Firebase | `https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com` |

💡 **핵심 정리**

> "JWKS는 **JWT 서명을 검증하기 위한 공개 키 저장소**다."
>
> "서버는 JWT 헤더의 `kid`로 JWKS에서 올바른 키를 찾아 서명을 검증한다."
>
> "캐싱 + kid 미스 시 재조회 전략으로 성능과 키 로테이션 모두 해결한다."

---

## 3️⃣ Flutter SDK 기반 로그인 흐름

> 이 장에서는 Flutter 앱에서 소셜 로그인 SDK를 사용하는 방법을 다룹니다.
> SDK로 받은 토큰을 어디로 보낼지는 **4장(Firebase)** 또는 **5장(자체 서버)**에서 다룹니다.

```
┌──────────────────────────────────────────────────────────────────┐
│                         이 문서의 구조                              │
│                                                                  │
│       3장: Flutter에서 소셜 SDK 호출 (1~5단계)                        │
│        ↓                                                         │
│  ┌─────┴─────┐                                                   │
│  ↓           ↓                                                   │
│ 4장          5장                                                  │
│ Firebase    자체 서버               ← 둘 중 하나 선택 (6~7단계)         │
│ 방식         방식                                                  │
└──────────────────────────────────────────────────────────────────┘
```

### 3-1. 패키지 버전 (2026년 2월 기준)

```yaml
dependencies:
  # Google Sign-In (v7.x는 breaking changes 있음!)
  google_sign_in: ^7.2.0

  # Firebase 방식 사용 시
  firebase_core: ^3.9.0
  firebase_auth: ^6.1.4

  # Kakao (Flutter 3.22.0+, Dart 3.4.0+ 필요)
  kakao_flutter_sdk_user: ^1.10.0

  # 토큰 관리 및 HTTP 통신
  flutter_secure_storage: ^9.0.0 # 안전한 토큰 저장
  shared_preferences: ^2.2.0 # 앱 설정 저장
  http: ^1.2.0 # HTTP 클라이언트
  dio: ^5.4.0 # HTTP 클라이언트 (Interceptor 지원)
```

---

### 3-2. ⚠️ google_sign_in v7.x 주요 변경사항

> **중요**: v6.x에서 v7.x로 마이그레이션 시 반드시 확인!
>
> **참고**: 이 문서의 Firebase 연동 코드는 현재 v6.x 스타일로 작성됨 (Flutter 공식 문서 기준).
> v7.x가 출시되면 `signIn()` → `authenticate()` 등으로 변경 필요.

| 변경 사항        | v6.x (이전)                | v7.x (현재)                            |
| ---------------- | -------------------------- | -------------------------------------- |
| 초기화           | 암시적                     | **`GoogleSignIn.initialize()` 필수**   |
| 로그인 메서드    | `signIn()`                 | `authenticate()`                       |
| 자동 로그인      | `signInSilently()`         | `attemptLightweightAuthentication()`   |
| 현재 사용자      | `GoogleSignIn.currentUser` | **제거됨** (수동 상태 관리 필요)       |
| 로그인 상태 확인 | `isSignedIn()`             | **제거됨**                             |
| 인증 모델        | 직접 메서드 호출           | **Stream 기반 `authenticationEvents`** |

#### ❌ v6.x 코드 (마이그레이션 필요)

```dart
// v6.x - v7.x에서는 변경 필요
final GoogleSignIn _googleSignIn = GoogleSignIn();
final user = await _googleSignIn.signIn();          // → authenticate()
final currentUser = _googleSignIn.currentUser;      // → 제거됨
```

#### ✅ v7.x 올바른 사용법

```dart
// v7.x - 새로운 방식
await GoogleSignIn.initialize(clientId: 'YOUR_CLIENT_ID');
final result = await GoogleSignIn.authenticate();
// 상태는 직접 관리해야 함
```

---

### 3-3. Flutter가 하는 일 vs 하면 안 되는 일

| ✅ Flutter가 할 일 | ❌ Flutter가 하면 안 되는 일 | 누가 하나? |
| ------------------ | ---------------------------- | ---------- |
| 로그인 요청        | 유저 DB 관리                 | Server     |
| 토큰 수신          | 로그인 완료 최종 판단        | Server     |
| 서버에 토큰 전달   | 보안 검증                    | Server     |
| UI 상태 관리       | 민감 정보 저장               | Server     |

> **여기서 "Server"란?**
>
> - Firebase Auth를 쓰면 → Firebase가 처리
> - Supabase Auth를 쓰면 → Supabase가 처리
> - 직접 만들면 → Node.js, Spring 등 우리 백엔드가 처리

💡 **핵심**

> "Flutter 로그인 성공은 **중간 단계**다. 서버 검증 전까지는 로그인이 아니다."
>
> "서버가 Firebase든 Supabase든 직접 만든 거든, 반드시 서버에서 검증해야 해요."

---

## 4️⃣ Firebase 방식 구현

> Firebase Auth를 사용하면 서버 없이도 인증 처리 가능

```
┌──────────────────────────────────────────────────────────────────┐
│ 1-5장의 OAuth 흐름에서 "Server" 역할을 Firebase가 대신합니다              │
│                                                                  │
│ App ──(소셜 토큰)──> Firebase Auth ──(Firebase JWT)──> App         │
│                       ↑                                          │
│             6~7단계를 Firebase가 자동 처리                            │
└──────────────────────────────────────────────────────────────────┘
```

### 4-1. 장단점

| 장점             | 단점             |
| ---------------- | ---------------- |
| 서버 구축 불필요 | Firebase 종속성  |
| 자동 토큰 관리   | 커스텀 로직 제한 |
| 보안 규칙 제공   | 비용 발생 가능   |
| 빠른 개발        | 카카오 공식 미지원    |

---

### 4-2. 구글 로그인 (Firebase)

#### 초기 설정

```dart
// main.dart
import 'package:firebase_core/firebase_core.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(MyApp());
}
```

#### `credential()`과 `signInWithCredential()`은 정확히 무엇을 하는가?

코드에서 가장 혼동되는 부분이 이 두 함수다. 1장의 OAuth 7단계와 매핑하면 다음과 같다:

```
┌──────────────────────────────────────────────────────────────────┐
│                코드 ↔ OAuth 7단계 매핑                              │
├──────────────────────────────────────────────────────────────────┤
│                                                                  │
│  GoogleSignIn().signIn()                                         │
│    → 1단계: 로그인 버튼 클릭                                          │
│    → 2단계: 앱이 Google에 로그인 요청                                  │
│    → 3단계: Google 로그인 화면 표시                                   │
│    → 4단계: 사용자가 ID/PW 입력                                       │
│                                                                  │
│  googleUser.authentication                                       │
│    → 5단계: Google이 소셜 토큰(accessToken + idToken) 발급            │
│                                                                  │
│  GoogleAuthProvider.credential(accessToken, idToken)             │
│    → 6단계 준비: 두 토큰을 Firebase가 이해하는 형태로 포장                 │
│    → OAuthCredential 객체 생성 (아직 네트워크 요청 없음!)                │
│                                                                  │
│  _auth.signInWithCredential(credential)                          │
│    → 6단계: Flutter가 Firebase 서버에 소셜 토큰 전달                    │
│    → 7단계: Firebase가 검증 후 Firebase JWT(UserCredential) 발급      │
│                                                                  │
└──────────────────────────────────────────────────────────────────┘
```

**`GoogleAuthProvider.credential()`이 하는 일:**

- 단순히 accessToken과 idToken을 `OAuthCredential` 객체로 **포장만** 한다
- 네트워크 요청 없음, 검증 없음, 순수한 데이터 객체 생성
- "이 토큰들은 Google에서 온 것이다"라는 메타데이터를 함께 담는 역할

**`signInWithCredential()`이 하는 일 (핵심!):**

| 순서 | Firebase 서버 내부 동작                                         |
| ---- | --------------------------------------------------------------- |
| 1    | credential에서 idToken 추출                                     |
| 2    | Google JWKS 엔드포인트에서 공개 키 조회                         |
| 3    | 공개 키로 idToken의 **서명 검증** (위변조 확인)                 |
| 4    | idToken의 클레임 검증 (`iss`, `aud`, `exp`)                     |
| 5    | `sub` (Google 고유 ID)로 Firebase 사용자 조회 또는 **자동 생성** |
| 6    | **Firebase 자체 JWT** 발급 → `UserCredential`로 반환            |

> 즉, `credential()`은 **봉투에 넣는 것**이고, `signInWithCredential()`은 **봉투를 열어서 검증하고 우리 서비스 토큰을 발급하는 것**이다.

#### 구현 코드

```dart
import 'package:google_sign_in/google_sign_in.dart';
import 'package:firebase_auth/firebase_auth.dart';

// 참고: 현재 google_sign_in v6.x 스타일 코드
// v7.x 출시 시 signIn() → authenticate() 등으로 변경 필요

class FirebaseAuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Google 로그인 (Native 플랫폼)
  Future<UserCredential?> signInWithGoogle() async {
    try {
      // ──────────────────────────────────────────────
      // [1~4단계] Google 로그인 UI 표시 → 사용자 인증
      // ──────────────────────────────────────────────
      // 내부적으로 일어나는 일:
      //   1단계: 사용자가 로그인 버튼 클릭 (이 함수 호출 시점)
      //   2단계: Google SDK가 Google 인증 서버에 로그인 요청
      //   3단계: Google 로그인 화면(웹뷰/시스템 UI) 표시
      //   4단계: 사용자가 Google 계정 선택 및 비밀번호 입력
      final GoogleSignInAccount? googleUser = await GoogleSignIn().signIn();

      if (googleUser == null) {
        // 사용자가 로그인 취소 (3~4단계에서 취소 버튼 누름)
        return null;
      }

      // ──────────────────────────────────────────────
      // [5단계] Google이 소셜 토큰 발급
      // ──────────────────────────────────────────────
      // googleAuth.accessToken: Google API 호출용 (프로필 조회 등)
      // googleAuth.idToken:     사용자 신원 증명 JWT (sub, email 등 포함)
      //
      // ⚠️ 이 토큰들은 "Google 서비스"용이지, "우리 서비스"용이 아니다!
      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      // ──────────────────────────────────────────────
      // [6단계 준비] Firebase가 이해하는 형태로 토큰 포장
      // ──────────────────────────────────────────────
      // credential()은 네트워크 요청 없이 OAuthCredential 객체만 생성한다.
      // "이 토큰은 Google에서 왔고, accessToken과 idToken은 이것이다"
      // 라는 정보를 담은 봉투를 만드는 것과 같다.
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // ──────────────────────────────────────────────
      // [6~7단계] Firebase 서버에 토큰 전달 → 검증 → Firebase JWT 발급
      // ──────────────────────────────────────────────
      // Firebase 서버가 내부적으로 하는 일:
      //   6단계: credential에서 idToken을 꺼내 Google JWKS로 서명 검증
      //          → iss(발급자), aud(대상), exp(만료) 클레임 확인
      //   7단계: 검증 통과 시 Firebase 사용자 조회/생성 후
      //          Firebase 자체 JWT를 UserCredential로 반환
      //
      // 이 시점부터 "우리 서비스(Firebase)에 로그인 완료" 상태!
      return await _auth.signInWithCredential(credential);

    } on FirebaseAuthException catch (e) {
      print('Firebase Auth Error: ${e.code} - ${e.message}');
      rethrow;
    }
  }

  /// Google 로그인 (Web 플랫폼)
  Future<UserCredential?> signInWithGoogleWeb() async {
    try {
      final GoogleAuthProvider googleProvider = GoogleAuthProvider();

      // 추가 scope 요청 (선택)
      googleProvider.addScope('email');
      googleProvider.addScope('profile');

      // 팝업으로 로그인
      return await _auth.signInWithPopup(googleProvider);

    } on FirebaseAuthException catch (e) {
      print('Firebase Auth Error: ${e.code} - ${e.message}');
      rethrow;
    }
  }

  /// 로그아웃
  Future<void> signOut() async {
    await GoogleSignIn().signOut();
    await _auth.signOut();
  }

  /// 현재 사용자
  User? get currentUser => _auth.currentUser;

  /// 인증 상태 스트림
  Stream<User?> get authStateChanges => _auth.authStateChanges();
}
```

#### 사용 예시

```dart
class LoginScreen extends StatelessWidget {
  final authService = FirebaseAuthService();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: authService.authStateChanges,
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          return HomeScreen(user: snapshot.data!);
        }
        return _buildLoginButton();
      },
    );
  }

  Widget _buildLoginButton() {
    return ElevatedButton(
      onPressed: () async {
        final result = await authService.signInWithGoogle();
        if (result != null) {
          print('로그인 성공: ${result.user?.email}');
        }
      },
      child: Text('Google로 로그인'),
    );
  }
}
```

---

### 4-3. 카카오 로그인 + Firebase (2가지 방식)

> Firebase는 카카오를 네이티브 지원하지 않지만, 2가지 방법으로 연동 가능

#### 방식 비교

| 항목            | OIDC 커스텀 제공업체              | Custom Token 방식    |
| --------------- | --------------------------------- | -------------------- |
| 서버 필요 여부  | ❌ 불필요                         | ✅ 필요              |
| 설정 난이도     | 쉬움                              | 복잡함               |
| Firebase 요금제 | Identity Platform 업그레이드 필요 | 무료 가능            |
| 커스텀 로직     | 제한적                            | 자유로움             |
| 추천 상황       | MVP, 빠른 개발                    | 복잡한 비즈니스 로직 |

---

### 4-3-1. 방법 A: OIDC 커스텀 제공업체 (서버 불필요, 권장)

> 🔥 Firebase Authentication with Identity Platform 업그레이드 필요

#### Step 1: 카카오 개발자 콘솔 설정

1. [카카오 개발자 콘솔](https://developers.kakao.com/) → 내 애플리케이션 선택
2. **[카카오 로그인]** 활성화
3. **[카카오 로그인] > [일반] > [OpenID Connect]** 활성화
4. **Redirect URI 추가**:
   ```
   https://YOUR-FIREBASE-PROJECT-ID.firebaseapp.com/__/auth/handler
   ```
5. **[보안]** 탭에서 **Client Secret** 생성 및 복사
6. **앱 요약** 페이지에서 **REST API 키** 복사

#### Step 2: Firebase 콘솔 설정

1. Firebase 콘솔 → Authentication → Sign-in method
2. **새 공급업체 추가** → **OpenID Connect** 선택
3. 다음 정보 입력:

| 항목                     | 값                              |
| ------------------------ | ------------------------------- |
| 이름                     | Kakao                           |
| 클라이언트 ID            | 카카오 REST API 키              |
| 발급자 (Issuer)          | `https://kauth.kakao.com`       |
| 클라이언트 보안 비밀번호 | 카카오에서 생성한 Client Secret |

4. 저장하면 **Provider ID**가 자동 생성됨: `oidc.kakao`

#### Step 3: Flutter 구현

```dart
import 'package:firebase_auth/firebase_auth.dart';

class KakaoOidcAuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// 카카오 OIDC 로그인 (서버 불필요!)
  Future<UserCredential?> signInWithKakao() async {
    try {
      // 1. OIDC Provider 생성 (Firebase 콘솔에서 설정한 ID)
      final provider = OAuthProvider('oidc.kakao');

      // 2. 추가 파라미터 설정 (선택)
      provider.setCustomParameters({
        'prompt': 'login',  // 항상 로그인 화면 표시
      });

      // 3. Firebase가 카카오 로그인 플로우 처리
      // - 웹뷰로 카카오 로그인 화면 표시
      // - 인증 완료 시 Firebase 자동 연동
      return await _auth.signInWithProvider(provider);

    } on FirebaseAuthException catch (e) {
      print('카카오 OIDC 로그인 실패: ${e.code} - ${e.message}');
      rethrow;
    }
  }

  /// 기존 계정에 카카오 연결
  Future<UserCredential?> linkKakaoAccount() async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) return null;

    final provider = OAuthProvider('oidc.kakao');
    return await currentUser.linkWithProvider(provider);
  }

  /// 로그아웃
  Future<void> signOut() async {
    await _auth.signOut();
  }
}
```

#### 사용 예시

```dart
class LoginScreen extends StatelessWidget {
  final authService = KakaoOidcAuthService();

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: () async {
        final result = await authService.signInWithKakao();
        if (result != null) {
          print('카카오 로그인 성공: ${result.user?.uid}');
          // 홈 화면으로 이동
        }
      },
      child: Text('카카오로 로그인'),
    );
  }
}
```

#### 장점

- ✅ 서버 구축 불필요
- ✅ 코드가 매우 간단
- ✅ Firebase가 토큰 관리 자동 처리
- ✅ 다른 Firebase 서비스와 자연스러운 통합

#### 주의사항

- ⚠️ Firebase Identity Platform 업그레이드 필요 (무료 티어 초과 시 과금)
- ⚠️ 커스텀 비즈니스 로직 추가가 제한적
- ⚠️ 카카오 SDK 고유 기능(카카오톡 공유 등) 직접 사용 불가

---

### 4-3-2. 방법 B: Custom Token 방식 (자체 서버 필요)

> 서버에서 카카오 토큰을 검증하고 Firebase Custom Token 발급

#### 아키텍처

```
Flutter App --(카카오 토큰)--> 우리 서버 --(Custom Token)--> Firebase Auth
```

#### Flutter 측 코드

```dart
import 'dart:convert';
import 'package:kakao_flutter_sdk_user/kakao_flutter_sdk_user.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

class KakaoFirebaseAuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<UserCredential?> signInWithKakao() async {
    try {
      // 1. 카카오 로그인 (OIDC 활성화 시 ID Token도 함께 발급)
      OAuthToken kakaoToken;

      if (await isKakaoTalkInstalled()) {
        kakaoToken = await UserApi.instance.loginWithKakaoTalk();
      } else {
        kakaoToken = await UserApi.instance.loginWithKakaoAccount();
      }

      // 2. 서버에 카카오 토큰 전송 → Firebase Custom Token 수신
      // OIDC 활성화 시 idToken 사용 권장
      final response = await http.post(
        Uri.parse('https://your-server.com/auth/kakao'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'idToken': kakaoToken.idToken,       // OIDC 활성화 시
          'accessToken': kakaoToken.accessToken, // fallback
        }),
      );

      if (response.statusCode != 200) {
        throw Exception('서버 인증 실패');
      }

      final firebaseToken = jsonDecode(response.body)['firebaseToken'];

      // 3. Firebase Custom Token으로 로그인
      return await _auth.signInWithCustomToken(firebaseToken);

    } catch (e) {
      print('Kakao + Firebase 로그인 실패: $e');
      rethrow;
    }
  }
}
```

#### 서버 측 코드 (Node.js 예시)

```javascript
const admin = require("firebase-admin");
const axios = require("axios");
const jwt = require("jsonwebtoken");
const jwksClient = require("jwks-rsa");

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount),
});

// 카카오 JWKS 클라이언트 설정
const kakaoJwks = jwksClient({
  jwksUri: "https://kauth.kakao.com/.well-known/jwks.json",
  cache: true,
  cacheMaxAge: 86400000, // 24시간
});

app.post("/auth/kakao", async (req, res) => {
  const { idToken, accessToken } = req.body;

  try {
    let kakaoId, email;

    // 방법 1: ID Token 검증 (OIDC - 권장)
    if (idToken) {
      const decoded = await verifyKakaoIdToken(idToken);
      kakaoId = decoded.sub;
      email = decoded.email;
    }
    // 방법 2: Access Token으로 API 호출 (fallback)
    else if (accessToken) {
      const kakaoUser = await axios.get("https://kapi.kakao.com/v2/user/me", {
        headers: { Authorization: `Bearer ${accessToken}` },
      });
      kakaoId = kakaoUser.data.id;
      email = kakaoUser.data.kakao_account?.email;
    }

    // Firebase Custom Token 생성
    const firebaseToken = await admin
      .auth()
      .createCustomToken(`kakao_${kakaoId}`, {
        provider: "kakao",
        email: email,
      });

    res.json({ firebaseToken });
  } catch (error) {
    res.status(401).json({ error: "Invalid Kakao token" });
  }
});

// 카카오 ID Token 검증 함수
async function verifyKakaoIdToken(idToken) {
  return new Promise((resolve, reject) => {
    const getKey = (header, callback) => {
      kakaoJwks.getSigningKey(header.kid, (err, key) => {
        if (err) return callback(err);
        callback(null, key.getPublicKey());
      });
    };

    jwt.verify(
      idToken,
      getKey,
      {
        algorithms: ["RS256"],
        issuer: "https://kauth.kakao.com",
        audience: process.env.KAKAO_APP_KEY,
      },
      (err, decoded) => {
        if (err) return reject(err);
        resolve(decoded);
      },
    );
  });
}
```

---

### 4-3-3. 어떤 방식을 선택해야 할까?

```
                    카카오 + Firebase 방식 선택 가이드
+------------------------------------------------------------------+
|                                                                  |
|  "서버 구축이 가능한가?"                                         |
|          |                                                       |
|    +-----+-----+                                                 |
|    |           |                                                 |
|  아니오        예                                                |
|    |           |                                                 |
|    v           v                                                 |
|+--------+   "복잡한 비즈니스 로직이 필요한가?"                   |
|| OIDC   |       |                                                |
|| 방식 A |   +---+---+                                            |
|+--------+   |       |                                            |
|           아니오    예                                           |
|             |       |                                            |
|             v       v                                            |
|         +--------+ +---------------+                             |
|         | OIDC   | | Custom Token  |                             |
|         | 방식 A | | 방식 B        |                             |
|         +--------+ +---------------+                             |
|                                                                  |
+------------------------------------------------------------------+
```

| 상황                                   | 추천 방식             |
| -------------------------------------- | --------------------- |
| MVP, 빠른 프로토타입                   | 방법 A (OIDC)         |
| 서버 인프라 없음                       | 방법 A (OIDC)         |
| 카카오톡 공유, 메시지 등 SDK 기능 필요 | 방법 B (Custom Token) |
| 사용자 데이터 가공/저장 필요           | 방법 B (Custom Token) |
| 여러 소셜 로그인 + 통합 계정 관리      | 방법 B (Custom Token) |

💡 **핵심 포인트**

> "OIDC 방식은 빠르고 쉽지만, 실무에서는 대부분 Custom Token 방식을 사용합니다.
> 사용자 정보를 우리 DB에 저장하고 관리해야 하기 때문이죠."

---

## 5️⃣ REST API 방식 구현 (자체 서버)

> Firebase 없이 자체 백엔드로 인증 처리

```
┌──────────────────────────────────────────────────────────────────┐
│ 1-5장의 OAuth 흐름에서 "Server" 역할을 직접 구현합니다           │
│                                                                  │
│ App ──(소셜 토큰)──> 우리 서버 ──(우리 JWT)──> App               │
│                       ↑                                          │
│        6~7단계를 Node.js, Spring, Django 등으로 직접 구현        │
└──────────────────────────────────────────────────────────────────┘
```

**Supabase를 사용하는 경우**: Supabase Auth도 Firebase처럼 인증을 자동 처리합니다.
다만 카카오 등 미지원 소셜은 Custom Token 또는 이 장의 REST API 방식을 참고하세요.

### 5-1. 장단점

| 장점               | 단점                |
| ------------------ | ------------------- |
| 완전한 제어권      | 서버 구축 필요      |
| 커스텀 로직 자유   | 보안 직접 관리      |
| 비용 예측 가능     | 개발 시간 증가      |
| 어떤 소셜이든 지원 | 토큰 관리 직접 구현 |

---

### 5-2. 구글 로그인 (REST API)

#### Flutter 측 코드

```dart
import 'dart:convert';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;

/// 인증 결과를 담는 클래스
class AuthResult {
  final String accessToken;
  final String refreshToken;
  final UserInfo user;

  AuthResult({
    required this.accessToken,
    required this.refreshToken,
    required this.user,
  });
}

/// 사용자 정보 클래스
class UserInfo {
  final String id;
  final String? email;
  final String? name;
  final String? picture;

  UserInfo({required this.id, this.email, this.name, this.picture});

  factory UserInfo.fromJson(Map<String, dynamic> json) {
    return UserInfo(
      id: json['id'],
      email: json['email'],
      name: json['name'],
      picture: json['picture'],
    );
  }
}

/// 인증 관련 예외
class AuthException implements Exception {
  final String message;
  AuthException(this.message);
  @override
  String toString() => 'AuthException: $message';
}

class GoogleRestAuthService {
  final String _baseUrl = 'https://your-api.com';

  Future<AuthResult?> signInWithGoogle() async {
    try {
      // 1. Google Sign-In으로 ID Token 획득
      final GoogleSignInAccount? googleUser = await GoogleSignIn(
        scopes: ['email', 'profile'],
      ).signIn();

      if (googleUser == null) return null;

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      // 2. ID Token을 서버로 전송
      final response = await http.post(
        Uri.parse('$_baseUrl/auth/google'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'idToken': googleAuth.idToken,
        }),
      );

      if (response.statusCode != 200) {
        throw AuthException('서버 인증 실패: ${response.statusCode}');
      }

      // 3. 서버 응답에서 우리 서비스 JWT 수신
      final data = jsonDecode(response.body);
      return AuthResult(
        accessToken: data['accessToken'],
        refreshToken: data['refreshToken'],
        user: UserInfo.fromJson(data['user']),
      );

    } catch (e) {
      print('Google REST 로그인 실패: $e');
      rethrow;
    }
  }
}
```

#### 서버 측 코드 (Node.js)

```javascript
const { OAuth2Client } = require("google-auth-library");
const jwt = require("jsonwebtoken");

const googleClient = new OAuth2Client(process.env.GOOGLE_CLIENT_ID);

app.post("/auth/google", async (req, res) => {
  const { idToken } = req.body;

  try {
    // 1. Google ID Token 검증
    const ticket = await googleClient.verifyIdToken({
      idToken: idToken,
      audience: process.env.GOOGLE_CLIENT_ID, // 반드시 검증!
    });

    const payload = ticket.getPayload();

    // 2. 필수 검증
    if (
      payload.iss !== "accounts.google.com" &&
      payload.iss !== "https://accounts.google.com"
    ) {
      throw new Error("Invalid issuer");
    }

    // 3. 사용자 조회 또는 생성
    const user = await findOrCreateUser({
      provider: "google",
      providerId: payload.sub, // Google 고유 ID
      email: payload.email,
      name: payload.name,
      picture: payload.picture,
    });

    // 4. 서비스 JWT 발급
    const accessToken = jwt.sign(
      { userId: user.id, provider: "google" },
      process.env.JWT_SECRET,
      { expiresIn: "1h" },
    );

    const refreshToken = jwt.sign(
      { userId: user.id, type: "refresh" },
      process.env.JWT_REFRESH_SECRET,
      { expiresIn: "7d" },
    );

    res.json({
      accessToken,
      refreshToken,
      user: {
        id: user.id,
        email: user.email,
        name: user.name,
        picture: user.picture,
      },
    });
  } catch (error) {
    console.error("Google auth error:", error);
    res.status(401).json({ error: "Invalid token" });
  }
});
```

---

### 5-3. 카카오 로그인 (REST API)

#### Flutter 측 코드 - ID Token 방식 (OIDC 권장)

```dart
import 'dart:convert';
import 'package:kakao_flutter_sdk_user/kakao_flutter_sdk_user.dart';
import 'package:http/http.dart' as http;

// AuthResult, UserInfo, AuthException은 5-2에서 정의한 클래스 사용

class KakaoRestAuthService {
  final String _baseUrl = 'https://your-api.com';

  /// 카카오 SDK 초기화 (main.dart에서 호출)
  static void initialize() {
    KakaoSdk.init(nativeAppKey: 'YOUR_NATIVE_APP_KEY');
  }

  /// 카카오 로그인 - OIDC (ID Token) 방식 권장
  Future<AuthResult?> signInWithKakao() async {
    try {
      OAuthToken kakaoToken;

      // 1. 카카오톡 설치 여부에 따라 로그인 방식 분기
      // scope에 'openid' 포함하면 ID Token 발급됨
      if (await isKakaoTalkInstalled()) {
        try {
          kakaoToken = await UserApi.instance.loginWithKakaoTalk();
        } catch (e) {
          kakaoToken = await UserApi.instance.loginWithKakaoAccount();
        }
      } else {
        kakaoToken = await UserApi.instance.loginWithKakaoAccount();
      }

      // 2. ID Token 또는 Access Token을 서버로 전송
      final response = await http.post(
        Uri.parse('$_baseUrl/auth/kakao'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          // OIDC 활성화 시 idToken 사용 (권장)
          'idToken': kakaoToken.idToken,
          // fallback용 accessToken
          'accessToken': kakaoToken.accessToken,
        }),
      );

      if (response.statusCode != 200) {
        throw AuthException('서버 인증 실패: ${response.statusCode}');
      }

      // 3. 서버 응답에서 우리 서비스 JWT 수신
      final data = jsonDecode(response.body);
      return AuthResult(
        accessToken: data['accessToken'],
        refreshToken: data['refreshToken'],
        user: UserInfo.fromJson(data['user']),
      );

    } catch (e) {
      print('Kakao REST 로그인 실패: $e');
      rethrow;
    }
  }

  /// 추가 동의 항목 요청 (openid 포함)
  Future<OAuthToken> requestAdditionalScopes(List<String> scopes) async {
    // 'openid'를 포함하면 ID Token도 갱신됨
    return await UserApi.instance.loginWithNewScopes(scopes);
  }

  /// 카카오 로그아웃 (우리 서비스만)
  Future<void> logout() async {
    await UserApi.instance.logout();
  }

  /// 카카오 연결 해제 (완전 탈퇴)
  Future<void> unlink() async {
    await UserApi.instance.unlink();
  }
}
```

#### 서버 측 코드 (Node.js) - ID Token 검증

```javascript
const axios = require("axios");
const jwt = require("jsonwebtoken");
const jwksClient = require("jwks-rsa");

// 카카오 JWKS 클라이언트 (공개키 캐싱)
const kakaoJwks = jwksClient({
  jwksUri: "https://kauth.kakao.com/.well-known/jwks.json",
  cache: true,
  cacheMaxAge: 86400000, // 24시간 캐싱
  rateLimit: true,
  jwksRequestsPerMinute: 10,
});

app.post("/auth/kakao", async (req, res) => {
  const { idToken, accessToken } = req.body;

  try {
    let kakaoId, email, nickname, picture;

    // 방법 1: ID Token 검증 (OIDC - 권장)
    if (idToken) {
      const decoded = await verifyKakaoIdToken(idToken);
      kakaoId = decoded.sub;
      email = decoded.email;
      nickname = decoded.nickname;
      picture = decoded.picture;
    }
    // 방법 2: Access Token으로 API 호출 (fallback)
    else if (accessToken) {
      const kakaoResponse = await axios.get(
        "https://kapi.kakao.com/v2/user/me",
        {
          headers: {
            Authorization: `Bearer ${accessToken}`,
            "Content-Type": "application/x-www-form-urlencoded;charset=utf-8",
          },
        },
      );

      const kakaoUser = kakaoResponse.data;
      kakaoId = String(kakaoUser.id);
      email = kakaoUser.kakao_account?.email || null;
      nickname = kakaoUser.kakao_account?.profile?.nickname || null;
      picture = kakaoUser.kakao_account?.profile?.profile_image_url || null;
    } else {
      throw new Error("No token provided");
    }

    // 사용자 조회 또는 생성
    const user = await findOrCreateUser({
      provider: "kakao",
      providerId: kakaoId,
      email: email,
      name: nickname,
      picture: picture,
    });

    // 서비스 JWT 발급
    const serviceAccessToken = jwt.sign(
      { userId: user.id, provider: "kakao" },
      process.env.JWT_SECRET,
      { expiresIn: "1h" },
    );

    const refreshToken = jwt.sign(
      { userId: user.id, type: "refresh" },
      process.env.JWT_REFRESH_SECRET,
      { expiresIn: "7d" },
    );

    res.json({
      accessToken: serviceAccessToken,
      refreshToken,
      user: {
        id: user.id,
        email: user.email,
        name: user.name,
        picture: user.picture,
      },
    });
  } catch (error) {
    console.error("Kakao auth error:", error);
    res.status(401).json({ error: "Invalid Kakao token" });
  }
});

// 카카오 ID Token 검증 함수
async function verifyKakaoIdToken(idToken) {
  return new Promise((resolve, reject) => {
    const getKey = (header, callback) => {
      kakaoJwks.getSigningKey(header.kid, (err, key) => {
        if (err) return callback(err);
        callback(null, key.getPublicKey());
      });
    };

    jwt.verify(
      idToken,
      getKey,
      {
        algorithms: ["RS256"],
        issuer: "https://kauth.kakao.com",
        audience: process.env.KAKAO_APP_KEY, // 카카오 앱 키
      },
      (err, decoded) => {
        if (err) return reject(err);
        resolve(decoded);
      },
    );
  });
}
```

---

### 5-4. 서버 검증 시 필수 체크 항목

| 플랫폼     | 검증 항목 | 설명                                                     |
| ---------- | --------- | -------------------------------------------------------- |
| **구글**   | `aud`     | 우리 앱의 Client ID와 일치해야 함                        |
| **구글**   | `iss`     | `accounts.google.com` 또는 `https://accounts.google.com` |
| **구글**   | `exp`     | 만료되지 않았는지                                        |
| **구글**   | `sub`     | 사용자 고유 식별자로 사용                                |
| **카카오** | `aud`     | 카카오 앱 키와 일치해야 함                               |
| **카카오** | `iss`     | `https://kauth.kakao.com`                                |
| **카카오** | `exp`     | 만료되지 않았는지                                        |
| **카카오** | `sub`     | 사용자 고유 식별자로 사용 (OIDC)                         |
| **카카오** | `nonce`   | Replay attack 방지 (선택, 권장)                          |

### 5-5. 카카오 ID Token Claims (OIDC)

```json
{
  "iss": "https://kauth.kakao.com",
  "aud": "YOUR_KAKAO_APP_KEY",
  "sub": "3794285921",
  "iat": 1707580800,
  "exp": 1707602400,
  "auth_time": 1707580800,
  "nonce": "random_nonce_value",
  "nickname": "홍길동",
  "picture": "http://k.kakaocdn.net/dn/profile.jpg",
  "email": "user@example.com"
}
```

---

## 6️⃣ 사용자 식별 & 계정 설계 전략

### 6-1. User 테이블 설계

```sql
CREATE TABLE users (
  id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  provider        VARCHAR(20) NOT NULL,  -- 'google', 'kakao', 'apple'
  provider_id     VARCHAR(100) NOT NULL, -- 소셜 제공자의 고유 ID
  email           VARCHAR(255),          -- nullable (카카오는 미제공 가능)
  nickname        VARCHAR(50),
  profile_image   TEXT,
  created_at      TIMESTAMP DEFAULT NOW(),
  updated_at      TIMESTAMP DEFAULT NOW(),

  UNIQUE(provider, provider_id)  -- 복합 유니크 키
);
```

### 6-2. 왜 복합 키가 필요한가?

```dart
// ❌ 잘못된 방식 - 충돌 가능
final uniqueId = providerId; // 구글 sub와 카카오 id가 같을 수 있음

// ✅ 올바른 방식 - 절대 충돌 없음
final uniqueId = '${provider}_${providerId}'; // google_12345, kakao_67890
```

---

### 6-3. 계정 통합 전략

| 전략                  | 설명                        | 추천         |
| --------------------- | --------------------------- | ------------ |
| 동일 이메일 자동 통합 | 같은 이메일이면 같은 계정   | ❌ 보안 위험 |
| 사용자 직접 연결      | "기존 계정에 연결하기" 기능 | ⭕️ 권장      |
| 항상 별도 계정        | 각 소셜 로그인은 독립 계정  | ⭕️ 안전      |

💡 **자주 하는 질문**

> "왜 구글로 가입했는데 카카오로 로그인하면 다른 계정인가요?"
>
> → 소셜 제공자별로 독립된 계정이기 때문입니다. 통합하려면 별도 설계가 필요합니다.

---

## 7️⃣ 로그인 상태 유지 & 토큰 전략

> ⚠️ 이 장의 내용은 **5장 (자체 서버 방식)**에 해당합니다.
> Firebase를 사용하면 `FirebaseAuth.instance.authStateChanges()`로 자동 관리됩니다.

| 방식      | 토큰 관리         | 이 장 적용 여부 |
| --------- | ----------------- | --------------- |
| Firebase  | 자동 (SDK가 처리) | ❌ 불필요       |
| Supabase  | 자동 (SDK가 처리) | ❌ 불필요       |
| 자체 서버 | 직접 관리 필요    | ✅ 필수         |

### 7-1. Access Token vs Refresh Token

| 토큰          | 수명   | 용도                | 저장 위치      |
| ------------- | ------ | ------------------- | -------------- |
| Access Token  | 1시간  | API 호출 인증       | 메모리         |
| Refresh Token | 7~30일 | Access Token 재발급 | Secure Storage |

---

### 7-2. Flutter에서 토큰 관리

```dart
import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class TokenManager {
  static const _storage = FlutterSecureStorage();
  static const _accessTokenKey = 'access_token';
  static const _refreshTokenKey = 'refresh_token';

  /// 토큰 저장
  static Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await _storage.write(key: _accessTokenKey, value: accessToken);
    await _storage.write(key: _refreshTokenKey, value: refreshToken);
  }

  /// Access Token 조회
  static Future<String?> getAccessToken() async {
    return await _storage.read(key: _accessTokenKey);
  }

  /// Refresh Token 조회
  static Future<String?> getRefreshToken() async {
    return await _storage.read(key: _refreshTokenKey);
  }

  /// 토큰 삭제 (로그아웃)
  static Future<void> clearTokens() async {
    await _storage.deleteAll();
  }

  /// 토큰 만료 확인 (JWT decode)
  static bool isTokenExpired(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return true;

      final payload = json.decode(
        utf8.decode(base64Url.decode(base64Url.normalize(parts[1])))
      );

      final exp = payload['exp'] as int;
      final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;

      return now >= exp;
    } catch (e) {
      return true;
    }
  }
}
```

---

### 7-3. 자동 로그인 구현

```dart
import 'dart:convert';
import 'package:http/http.dart' as http;

class AuthManager {
  final String _baseUrl = 'https://your-api.com';

  Future<bool> tryAutoLogin() async {
    final accessToken = await TokenManager.getAccessToken();

    if (accessToken == null) {
      return false; // 토큰 없음 → 로그인 필요
    }

    if (TokenManager.isTokenExpired(accessToken)) {
      // Access Token 만료 → Refresh 시도
      return await _refreshAccessToken();
    }

    return true; // 유효한 토큰 존재
  }

  Future<bool> _refreshAccessToken() async {
    final refreshToken = await TokenManager.getRefreshToken();

    if (refreshToken == null) {
      return false;
    }

    try {
      final response = await http.post(
        Uri.parse('https://your-api.com/auth/refresh'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'refreshToken': refreshToken}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        await TokenManager.saveTokens(
          accessToken: data['accessToken'],
          refreshToken: data['refreshToken'],
        );
        return true;
      }
    } catch (e) {
      print('토큰 갱신 실패: $e');
    }

    await TokenManager.clearTokens();
    return false;
  }
}
```

---

## 8️⃣ 로그아웃 / 탈퇴 / 연결 해제 차이

> 이 장의 개념은 Firebase, Supabase, 자체 서버 **모두 동일**하게 적용됩니다.

### 8-1. 개념 정리

| 개념          | 의미                    | Firebase        | 자체 서버           |
| ------------- | ----------------------- | --------------- | ------------------- |
| **로그아웃**  | 우리 서비스 세션 종료   | `signOut()`     | 토큰 삭제           |
| **탈퇴**      | 우리 DB에서 계정 삭제   | `delete()` + DB | DB 삭제 + 토큰 삭제 |
| **연결 해제** | 소셜 제공자와 관계 종료 | SDK unlink      | SDK unlink          |

---

### 8-2. 구현 코드

```dart
import 'package:google_sign_in/google_sign_in.dart';
import 'package:kakao_flutter_sdk_user/kakao_flutter_sdk_user.dart';
import 'package:http/http.dart' as http;

class AuthService {
  final String _baseUrl = 'https://your-api.com';

  /// 로그아웃 - 우리 서비스만
  Future<void> logout() async {
    // 1. 서버에 로그아웃 알림 (선택)
    await http.post(Uri.parse('$_baseUrl/auth/logout'));

    // 2. 로컬 토큰 삭제
    await TokenManager.clearTokens();

    // 3. 소셜 SDK 로그아웃 (선택 - 다음 로그인 시 계정 선택 원하면)
    await GoogleSignIn().signOut();
    await UserApi.instance.logout();
  }

  /// 탈퇴 - 완전 삭제
  Future<void> withdraw() async {
    // 1. 서버에서 계정 삭제
    await http.delete(Uri.parse('$_baseUrl/auth/account'));

    // 2. 소셜 연결 해제 (중요!)
    await _unlinkSocialAccounts();

    // 3. 로컬 토큰 삭제
    await TokenManager.clearTokens();
  }

  Future<void> _unlinkSocialAccounts() async {
    try {
      // 구글 연결 해제
      await GoogleSignIn().disconnect();
    } catch (e) {
      print('Google unlink failed: $e');
    }

    try {
      // 카카오 연결 해제
      await UserApi.instance.unlink();
    } catch (e) {
      print('Kakao unlink failed: $e');
    }
  }
}
```

---

### 8-3. 카카오 unlink 주의사항

| 상황           | unlink 안 함          | unlink 함           |
| -------------- | --------------------- | ------------------- |
| 재로그인 시    | 바로 연결됨           | 동의 화면 다시 표시 |
| 개인정보       | 카카오에 유지         | 카카오에서도 삭제   |
| 탈퇴 후 재가입 | 이전 데이터 연결 가능 | 완전 새 계정        |

⚠️ **개인정보 보호법 준수를 위해 탈퇴 시 반드시 unlink 호출**

---

## 9️⃣ 실무에서 실제로 터지는 문제들

### 사례 1: 앱 재설치 후 로그인 안 됨

```dart
import 'package:shared_preferences/shared_preferences.dart';

// 원인: Keychain/Keystore에 이전 정보 남아있음
// 해결: 첫 실행 시 토큰 상태 초기화

class AppInitializer {
  static Future<void> checkFirstRun() async {
    final prefs = await SharedPreferences.getInstance();
    final isFirstRun = prefs.getBool('first_run') ?? true;

    if (isFirstRun) {
      await TokenManager.clearTokens();
      await prefs.setBool('first_run', false);
    }
  }
}
```

---

### 사례 2: 이메일 없는 카카오 유저

```dart
import 'package:kakao_flutter_sdk_user/kakao_flutter_sdk_user.dart';

// 원인: 사용자가 이메일 동의 안 함
// 해결: 이메일을 필수로 요구하거나, nullable 처리

Future<void> handleKakaoLogin() async {
  final user = await UserApi.instance.me();
  final email = user.kakaoAccount?.email;

  if (email == null) {
    // 방법 1: 추가 동의 요청
    await UserApi.instance.loginWithNewScopes(['account_email']);
    // 이후 다시 사용자 정보 조회
    final updatedUser = await UserApi.instance.me();
    print('이메일: ${updatedUser.kakaoAccount?.email}');
  }

  // 방법 2: 이메일 없이 진행 (서비스 정책에 따라)
  // 이 경우 DB에서 email 컬럼은 nullable로 설계 필요
}
```

---

### 사례 3: 토큰 만료 시 무한 로딩

```dart
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

// 원인: 401 에러 처리 없음
// 해결: HTTP Interceptor로 자동 갱신

// 앱 전역에서 사용할 Navigator Key (main.dart에서 설정)
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

class AuthInterceptor extends Interceptor {
  final AuthManager _authManager = AuthManager();

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    if (err.response?.statusCode == 401) {
      // 토큰 갱신 시도
      final success = await _authManager.tryAutoLogin();

      if (success) {
        // 원래 요청 재시도
        final newToken = await TokenManager.getAccessToken();
        err.requestOptions.headers['Authorization'] = 'Bearer $newToken';

        final response = await Dio().fetch(err.requestOptions);
        return handler.resolve(response);
      } else {
        // 갱신 실패 → 로그인 화면으로
        navigatorKey.currentState?.pushReplacementNamed('/login');
      }
    }

    handler.next(err);
  }
}
```

---

### 사례 4: 서버/클라이언트 로그인 상태 불일치

```dart
import 'package:http/http.dart' as http;

// 원인: 서버 세션 만료, 클라이언트 토큰 유효
// 해결: 앱 시작 시 서버 상태 확인

enum AuthState { loggedIn, loggedOut, offline }

class AuthStateChecker {
  final String _baseUrl = 'https://your-api.com';

  Future<AuthState> checkAuthState() async {
    final token = await TokenManager.getAccessToken();

    if (token == null) {
      return AuthState.loggedOut;
    }

    try {
      // 서버에 토큰 유효성 확인
      final response = await http.get(
        Uri.parse('$_baseUrl/auth/me'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        return AuthState.loggedIn;
      }
    } catch (e) {
      // 네트워크 에러 → 오프라인 상태로 처리
      return AuthState.offline;
    }

    // 서버에서 거부 → 토큰 정리 후 로그아웃
    await TokenManager.clearTokens();
    return AuthState.loggedOut;
  }
}
```

---

## 🔟 실습 과제 구성

### 과제 1: 기본 로그인 UI

- [ ] 구글/카카오 로그인 버튼 구현
- [ ] 로그인 성공/실패 UI 처리
- [ ] 로딩 상태 표시

### 과제 2: 서버 연동

- [ ] 토큰 서버 전달 구현
- [ ] 응답에 따라 화면 분기
- [ ] 에러 처리

### 과제 3: 상태 유지

- [ ] Secure Storage 사용
- [ ] 앱 재실행 시 자동 로그인
- [ ] 토큰 갱신 구현

### 과제 4 (심화): 에러 시나리오

- [ ] 네트워크 끊김 처리
- [ ] 토큰 만료 처리
- [ ] 동의 취소 처리

---

## 📝 수업 마무리 핵심 메시지

> "소셜 로그인은 기능이 아니라 **아키텍처**다"

> "버튼은 5분, 설계는 평생 간다"

> "클라이언트는 절대 신뢰 대상이 아니다"

---

## 📚 다음 단계 주제

- Apple 로그인 구조 (필수 지원 대상)
- 계정 통합 UX 설계
- 보안 사고 사례 분석
- Multi-provider 계정 연결

---

## 📎 참고 자료

### 소셜 로그인 SDK

- [google_sign_in 패키지](https://pub.dev/packages/google_sign_in) - v7.2.0
- [google_sign_in 마이그레이션 가이드](https://pub.dev/packages/google_sign_in/changelog)
- [firebase_auth 패키지](https://pub.dev/packages/firebase_auth) - v6.1.4
- [FlutterFire 소셜 인증 문서](https://firebase.flutter.dev/docs/auth/social/)
- [kakao_flutter_sdk 패키지](https://pub.dev/packages/kakao_flutter_sdk) - v1.10.0

### 공식 문서

- [카카오 로그인 Flutter 문서](https://developers.kakao.com/docs/latest/en/kakaologin/flutter)
- [카카오 OIDC 문서](https://developers.kakao.com/docs/latest/ko/kakaologin/common#oidc)
- [Google 백엔드 인증 가이드](https://developers.google.com/identity/sign-in/android/backend-auth)
- [카카오 REST API 문서](https://developers.kakao.com/docs/latest/en/kakaologin/rest-api)

### Firebase OIDC (카카오 연동)

- [Firebase OIDC 인증 문서](https://firebase.google.com/docs/auth/web/openid-connect) - 커스텀 OIDC 제공업체 설정
- [Identity Platform OIDC 가이드](https://cloud.google.com/identity-platform/docs/web/oidc) - Google Cloud 문서
- [firebase_ui_oauth_oidc 패키지](https://pub.dev/packages/firebase_ui_oauth_oidc) - Flutter OIDC UI 컴포넌트
- [Firebase 카카오 인증 샘플](https://github.com/nickmeinhold/firebase_kakao_auth) - 구현 예제

### 유틸리티 패키지

- [flutter_secure_storage](https://pub.dev/packages/flutter_secure_storage) - 안전한 토큰 저장
- [shared_preferences](https://pub.dev/packages/shared_preferences) - 앱 설정 저장
- [dio](https://pub.dev/packages/dio) - HTTP 클라이언트 (Interceptor 지원)
