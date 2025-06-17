import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:provider/provider.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'firebase_options.dart';
import 'services/auth_service.dart';

import 'providers/idea_implementation_provider.dart';
import 'providers/auth_provider.dart';
import 'providers/idea_provider.dart';
import 'providers/category_provider.dart';
import 'providers/theme_provider.dart';
import 'providers/portfolio_provider.dart';
import 'providers/project_provider.dart';
import 'services/firebase_service.dart';
import 'services/ai_service.dart';
import 'services/idea_service.dart';
import 'services/idea_implementation_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'config/go_router.dart';
import 'services/local_storage.dart';
import 'services/analytics_service.dart';
import 'screens/ideas_hub_screen.dart';
import 'package:google_fonts/google_fonts.dart';

// Custom JSON encoder function to handle Icon widgets
Object? _customJsonEncoder(Object? object) {
  if (object is Icon) {
    return {
      'type': 'Icon',
      'icon': object.icon.toString(),
      'size': object.size,
      'color': object.color?.value,
    };
  }
  return object;
}

class AppServices {
  final LocalStorage localStorage;
  final FirebaseService firebaseService;
  final AIService? aiService;
  final IdeaImplementationService ideaImplementationService;
  final IdeaService ideaService;
  final AuthService authService;
  final AnalyticsService analyticsService;

  AppServices({
    required this.localStorage,
    required this.firebaseService,
    this.aiService,
    required this.ideaImplementationService,
    required this.ideaService,
    required this.authService,
    required this.analyticsService,
  });

  static Future<AppServices> initialize() async {
    final localStorage = await LocalStorage.instance;
    final firebaseService = FirebaseService(localStorage: localStorage);
    final authService = AuthService();
    final aiService = AIService(
      localStorage: localStorage,
      firebaseService: firebaseService,
    );
    final ideaImplementationService = IdeaImplementationService(
      firestore: FirebaseFirestore.instance,
      firebaseService: firebaseService,
    );
    final ideaService = await IdeaService.create(
      firebaseService: firebaseService,
      aiService: aiService,
    );
    final analyticsService = AnalyticsService(firebaseService);

    return AppServices(
      localStorage: localStorage,
      firebaseService: firebaseService,
      aiService: aiService,
      ideaImplementationService: ideaImplementationService,
      ideaService: ideaService,
      authService: authService,
      analyticsService: analyticsService,
    );
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Firestore 설정
  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: true,
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    sslEnabled: true,
    host: 'firestore.googleapis.com',
    ignoreUndefinedProperties: true,
  );

  // Firebase Auth 설정
  if (kIsWeb) {
    await FirebaseAuth.instance.setPersistence(Persistence.LOCAL);
    FirebaseAuth.instance.setSettings(
      appVerificationDisabledForTesting: false,
    );
  }

  // Initialize services
  final appServices = await AppServices.initialize();

  // Test API connection
  final ideaService = appServices.ideaService;
  final isConnected = await ideaService.testConnection();
  print('API Connection Test Result: $isConnected');

  // Listen to auth state changes
  FirebaseAuth.instance.authStateChanges().listen((user) async {
    if (user != null) {
      print('User logged in: ${user.uid}');
    } else {
      print('User logged out');
    }
  });

  runApp(
    MultiProvider(
      providers: [
        Provider<AppServices>.value(value: appServices),
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(
          create: (_) => IdeaProvider(appServices.firebaseService),
        ),
        ChangeNotifierProvider(
          create: (_) => CategoryProvider(appServices.firebaseService),
        ),
        ChangeNotifierProvider(
          create: (_) => ThemeProvider(appServices.localStorage),
        ),
        ChangeNotifierProvider(
          create: (_) => PortfolioProvider(appServices.firebaseService),
        ),
        ChangeNotifierProvider(
          create: (context) {
            final provider = ProjectProvider(appServices.firebaseService);
            provider.loadProjects();
            return provider;
          },
        ),
        ChangeNotifierProvider(
          create: (_) => IdeaImplementationProvider(
            service: appServices.ideaImplementationService,
          ),
        ),
        Provider<LocalStorage>.value(value: appServices.localStorage),
        Provider<FirebaseService>.value(value: appServices.firebaseService),
        Provider<IdeaService>.value(value: appServices.ideaService),
        Provider<AuthService>.value(value: appServices.authService),
        Provider<AIService>.value(value: appServices.aiService!),
        Provider<AnalyticsService>.value(value: appServices.analyticsService),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Ideation',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
        textTheme: GoogleFonts.notoSansKrTextTheme().copyWith(
          headlineLarge: GoogleFonts.montserrat(fontWeight: FontWeight.bold),
          headlineMedium: GoogleFonts.montserrat(fontWeight: FontWeight.bold),
          headlineSmall: GoogleFonts.montserrat(fontWeight: FontWeight.bold),
          titleLarge: GoogleFonts.montserrat(fontWeight: FontWeight.bold),
          titleMedium: GoogleFonts.montserrat(fontWeight: FontWeight.bold),
          titleSmall: GoogleFonts.montserrat(fontWeight: FontWeight.bold),
        ),
      ),
      routerConfig: router,
    );
  }
}
