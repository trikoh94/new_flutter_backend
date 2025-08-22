import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/firebase_service.dart';
import '../../services/analytics_service.dart';
import '../models/project_model.dart';
import '../models/portfolio_model.dart';
import '../screens/home/home_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/signup_screen.dart';
import '../screens/splash_screen.dart';
import '../screens/ideas_hub_screen.dart';
import '../screens/idea_detail_screen.dart';
import '../screens/projects/projects_screen_v2.dart';
import '../screens/project/project_detail_screen.dart';
import '../screens/project/project_creation_screen.dart';
import '../screens/idea_management_screen.dart';
import '../screens/settings/profile_screen.dart';
import '../screens/settings/settings_screen.dart';
import '../services/idea_service.dart';
import '../services/auth_service.dart';
import '../services/local_storage.dart';
import '../screens/portfolio/portfolio_screen.dart';
import '../screens/portfolio/portfolio_detail_screen.dart';
import '../screens/community/community_screen.dart';
import '../screens/mindmap/mindmap_screen.dart';
import '../screens/mindmap/mindmap_detail_screen.dart';
import '../screens/mindmap/mindmap_edit_screen.dart';
import '../screens/analytics/analytics_screen.dart';
import '../services/ai_service.dart';
import '../screens/portfolio/portfolio_edit_dialog.dart';

final router = GoRouter(
  initialLocation: '/splash',
  redirect: (context, state) {
    final auth = FirebaseAuth.instance;
    final isAuth = auth.currentUser != null;
    final isAuthRoute =
        state.matchedLocation == '/login' || state.matchedLocation == '/signup';
    final isSplashRoute = state.matchedLocation == '/splash';

    if (isSplashRoute) {
      return null;
    }

    if (!isAuth && !isAuthRoute) {
      return '/login';
    }
    if (isAuth && isAuthRoute) {
      return '/';
    }
    return null;
  },
  routes: [
    // Splash Screen
    GoRoute(
      path: '/splash',
      name: 'splash',
      builder: (context, state) => const SplashScreen(),
    ),
    // Dashboard (Home)
    GoRoute(
      path: '/',
      name: 'home',
      builder: (context, state) => const HomeScreen(),
    ),
    // Auth Routes
    GoRoute(
      path: '/login',
      name: 'login',
      builder: (context, state) => const LoginScreen(),
    ),
    GoRoute(
      path: '/signup',
      name: 'signup',
      builder: (context, state) => const SignupScreen(),
    ),
    // Idea Management Flow
    GoRoute(
      path: '/ideas',
      name: 'ideas',
      builder: (context, state) {
        final mode = state.uri.queryParameters['mode'];
        return IdeasHubScreen(
          firebaseService: context.read<FirebaseService>(),
          ideaService: context.read<IdeaService>(),
          aiService: context.read<AIService>(),
          analyticsService: context.read<AnalyticsService>(),
          initialMode: mode == 'ai' ? 'ai' : 'manual',
        );
      },
    ),
    GoRoute(
      path: '/ideas/:id',
      name: 'idea_detail',
      builder: (context, state) => IdeaDetailScreen(
        ideaId: state.pathParameters['id']!,
        projectId: state.uri.queryParameters['projectId'] ?? '',
      ),
    ),
    GoRoute(
      path: '/idea-management/:id',
      name: 'idea_management',
      builder: (context, state) {
        final firebaseService = context.read<FirebaseService>();
        return IdeaManagementScreen(
          ideaId: state.pathParameters['id']!,
          firebaseService: firebaseService,
          aiService: context.read<AIService>(),
        );
      },
    ),
    // Mindmap Routes
    GoRoute(
      path: '/mindmap',
      name: 'mindmap',
      builder: (context, state) => const MindmapScreen(),
    ),
    GoRoute(
      path: '/mindmap/:id',
      name: 'mindmap_detail',
      builder: (context, state) {
        final mindmapId = state.pathParameters['id']!;
        return MindmapDetailScreen(mindmapId: mindmapId);
      },
    ),
    GoRoute(
      path: '/mindmap/:id/edit',
      name: 'mindmap_edit',
      builder: (context, state) {
        final mindmapId = state.pathParameters['id']!;
        return MindmapEditScreen(mindmapId: mindmapId);
      },
    ),
    // Project Management Flow
    GoRoute(
      path: '/projects',
      name: 'projects',
      builder: (context, state) => ProjectsScreenV2(
        firebaseService: context.read<FirebaseService>(),
        analyticsService: context.read<AnalyticsService>(),
      ),
    ),
    GoRoute(
      path: '/projects/create',
      name: 'project_create',
      builder: (context, state) => ProjectCreationScreen(
        firebaseService: context.read<FirebaseService>(),
      ),
    ),
    GoRoute(
      path: '/projects/:id',
      name: 'project_detail',
      builder: (context, state) {
        final firebaseService = context.read<FirebaseService>();
        return ProjectDetailScreen(
          projectId: state.pathParameters['id']!,
          firebaseService: firebaseService,
          aiService: context.read<AIService>(),
          analyticsService: context.read<AnalyticsService>(),
        );
      },
    ),
    // Profile and Settings Routes
    GoRoute(
      path: '/profile',
      name: 'profile',
      builder: (context, state) => const ProfileScreen(),
    ),
    // Portfolio Routes
    GoRoute(
      path: '/portfolio',
      name: 'portfolio',
      builder: (context, state) => PortfolioScreen(
        firebaseService: context.read<FirebaseService>(),
        aiService: context.read<AIService>(),
        analyticsService: context.read<AnalyticsService>(),
      ),
    ),
    GoRoute(
      path: '/portfolio/:id',
      name: 'portfolio_detail',
      builder: (context, state) => FutureBuilder<PortfolioModel?>(
        future: context
            .read<FirebaseService>()
            .getPortfolioById(state.pathParameters['id']!),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.data == null) {
            return const Center(child: Text('Portfolio not found'));
          }
          return PortfolioDetailScreen(
            portfolioId: state.pathParameters['id']!,
            analyticsService: context.read<AnalyticsService>(),
            firebaseService: context.read<FirebaseService>(),
            portfolio: snapshot.data!,
            aiService: context.read<AIService>(),
          );
        },
      ),
    ),
    // Portfolio Edit Screen
    GoRoute(
      path: '/portfolio/edit/:id',
      name: 'portfolio-edit',
      builder: (context, state) {
        final firebaseService = context.read<FirebaseService>();
        return FutureBuilder<PortfolioModel?>(
          future: firebaseService.getPortfolioById(state.pathParameters['id']!),
          builder: (context, portfolioSnapshot) {
            if (!portfolioSnapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            if (portfolioSnapshot.data == null) {
              return const Center(child: Text('Portfolio not found'));
            }
            return FutureBuilder<List<ProjectModel>>(
              future: firebaseService.getProjects(),
              builder: (context, projectsSnapshot) {
                if (!projectsSnapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                return PortfolioEditScreen(
                  firebaseService: firebaseService,
                  projects: projectsSnapshot.data!,
                  initialPortfolio: portfolioSnapshot.data!,
                  analyticsService: context.read<AnalyticsService>(),
                  aiService: context.read<AIService>(),
                );
              },
            );
          },
        );
      },
    ),
    // Community Routes
    GoRoute(
      path: '/community',
      name: 'community',
      builder: (context, state) => const CommunityScreen(),
      routes: [
        GoRoute(
          path: 'ideas',
          name: 'community_ideas',
          builder: (context, state) => const CommunityScreen(
            initialTab: 'ideas',
          ),
        ),
        GoRoute(
          path: 'projects',
          name: 'community_projects',
          builder: (context, state) => const CommunityScreen(
            initialTab: 'projects',
          ),
        ),
        GoRoute(
          path: 'discussions',
          name: 'community_discussions',
          builder: (context, state) => const CommunityScreen(
            initialTab: 'discussions',
          ),
        ),
      ],
    ),
    // Analytics Routes
    GoRoute(
      path: '/analytics',
      name: 'analytics',
      builder: (context, state) => const AnalyticsScreen(),
      routes: [
        GoRoute(
          path: 'ideas',
          name: 'analytics_ideas',
          builder: (context, state) => const AnalyticsScreen(),
        ),
        GoRoute(
          path: 'projects',
          name: 'analytics_projects',
          builder: (context, state) => const AnalyticsScreen(),
        ),
      ],
    ),
  ],
);
