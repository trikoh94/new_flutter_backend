# Project TODO List

## Phase 1: Project Setup and Basic Structure ✅
- [x] Initialize Flutter project
- [x] Set up project structure
- [x] Configure dependencies in pubspec.yaml
- [x] Create basic theme and styling
- [x] Set up routing system

## Phase 2: Authentication and User Management ✅
- [x] Implement Firebase Authentication
- [x] Create login screen
- [x] Create registration screen
- [x] Implement password reset functionality
- [x] Add user profile management
- [x] Set up user session management

## Phase 3: Core Features - Idea Management ✅
- [x] Create idea model and database structure
- [x] Implement idea creation functionality
- [x] Add idea editing capabilities
- [x] Create idea listing and filtering
- [x] Implement idea status management
- [x] Add idea sharing functionality
- [x] Create idea implementation tracking
- [x] Add idea resources management
- [x] Implement idea tasks system

## Phase 4: UI/UX Implementation ✅
- [x] Design and implement dashboard
- [x] Create idea creation/editing interface
- [x] Implement idea visualization components
- [x] Add responsive design elements
- [x] Create navigation system
- [x] Implement search functionality
- [x] Add filtering and sorting options
- [x] Create user settings interface
- [x] Implement notifications system

## Phase 5: Advanced Features 🚧
- [ ] Implement AI idea generation
- [ ] Add collaboration features
- [ ] Create idea templates system
- [ ] Implement idea versioning
- [ ] Add export/import functionality
- [ ] Create analytics dashboard
- [ ] Implement idea voting system
- [ ] Add commenting functionality
- [ ] Create idea categories/tags
- [ ] Implement idea dependencies

## Phase 6: Testing and Optimization
- [ ] Write unit tests
- [ ] Perform integration testing
- [ ] Conduct user acceptance testing
- [ ] Optimize performance
- [ ] Implement error handling
- [ ] Add logging system
- [ ] Create backup system
- [ ] Optimize database queries
- [ ] Implement caching
- [ ] Add offline support

## Phase 7: Deployment and Documentation
- [ ] Prepare for production deployment
- [ ] Create user documentation
- [ ] Write API documentation
- [ ] Create maintenance guide
- [ ] Set up monitoring system
- [ ] Implement analytics
- [ ] Create backup strategy
- [ ] Set up CI/CD pipeline
- [ ] Create deployment guide
- [ ] Write security documentation

## Current Focus: Phase 5 - Advanced Features
- Implementing AI idea generation
- Adding collaboration features
- Creating idea templates system
- Implementing idea versioning
- Adding export/import functionality

## 완료된 작업 ✅
1. `Idea` 모델에 `userId` 필드 추가
2. Hive 어댑터 업데이트
3. `idea_status.dart` 파일 위치 결정 (`models` 디렉토리에 유지)

## 다음 작업 🚀

### 1. 홈 스크린 Linter 에러 해결
- [ ] AI 서비스 구현
  - `_aiService` 관련 기능 구현
  - AI 응답 처리 로직 추가
  - AI 통계 기능 구현 (생성된 아이디어, 향상된 아이디어, 분석 수)

- [ ] TabController 설정
  - `_tabController` 초기화
  - 탭 전환 로직 구현

- [ ] 누락된 위젯 파일 생성
  ```
  lib/widgets/
  ├── custom_app_bar.dart
  ├── custom_bottom_nav.dart
  └── dashboard/
      ├── greeting_section.dart
      ├── recent_ideas_preview.dart
      ├── projects_overview.dart
      ├── quick_actions_section.dart
      └── activity_history.dart
  └── home/
      └── home_ideas_tab.dart
  ```

- [ ] 화면 및 기능 구현
  - `IdeaManagementScreen` 구현
  - `_buildPortfolioTab` 메서드 구현
  - `_showAddIdeaDialog` 메서드 구현

### 2. Firestore 데이터 처리 개선
- [ ] DocumentSnapshot을 Idea 모델로 변환하는 로직 수정
- [ ] 데이터 접근자 수정
  - `copyWith` 메서드
  - `title` 접근자
  - `description` 접근자
  - `projectId` 접근자
  - `userId` 접근자

## 참고사항 📝
- AI 서비스는 별도의 서비스 클래스로 구현하여 의존성 주입
- 위젯 구현 시 재사용성과 유지보수성 고려
- Firestore 데이터 변환 시 null safety 고려

# TODO: API 키 및 환경 변수 관리

## ✅ 완료된 작업
- Flutter 앱에서 직접 API 키를 사용하지 않도록 수정
- `dotenv.load()` 제거
- 백엔드 서버를 통해서만 Groq AI API 호출하도록 변경
- 웹 환경에서도 정상 작동하도록 수정

## ⚠️ 주의사항
- **절대 Flutter 앱에서 직접 API 키를 사용하지 않기**
- **절대 `dotenv`를 사용하여 환경 변수를 로드하지 않기**
- **모든 AI 관련 요청은 백엔드 서버를 통해서만 처리하기**

## 🔄 작업 흐름
1. Flutter 앱: 사용자 입력을 받아 백엔드 서버에 요청
2. 백엔드 서버: API 키를 사용하여 Groq AI API 호출
3. 백엔드 서버: 결과를 Flutter 앱에 반환
4. Flutter 앱: 결과를 화면에 표시

## 📝 코드 예시
```dart
// 올바른 방법
Provider<AIService>(
  create: (_) => AIService(
    baseUrl: 'https://ideation-hub-backend.vercel.app/api',
  ),
),

// 잘못된 방법 (절대 사용하지 않기)
Provider<AIService>(
  create: (_) => AIService(
    baseUrl: dotenv.env['API_BASE_URL'] ?? 'https://ideation-hub-backend.vercel.app',
    apiKey: dotenv.env['GROQ_API_KEY'] ?? '',
  ),
),
```

## API Base URL
- Production: https://ideation-hub-backend.vercel.app
  - Test API: /api/test
  - Generate Ideas: /api/groq/generate-ideas
  - Quick Ideas: /api/groq/quick-ideas
  - Analyze Ideas: /api/groq/analyze-ideas
  - Edit Portfolio: /api/groq/edit-portfolio 