import 'firebase_options.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'utils/constants.dart';
import 'utils/theme.dart';
import 'providers/theme_provider.dart';
import 'providers/scan_provider.dart';

import 'services/gemini_service.dart';
import 'services/storage_service.dart';
import 'services/db_service.dart';
import 'services/tts_service.dart';
import 'ui/login_screen.dart';
import 'ui/dashboard_screen.dart';
import 'ui/home_camera_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await dotenv.load(fileName: '.env');
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Initialize services
  final geminiService = GeminiService();
  geminiService.initialize();

  final storageService = StorageService();
  final dbService = DbService();
  final ttsService = TtsService();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(
          create: (_) => ScanProvider(
            geminiService: geminiService,
            storageService: storageService,
            dbService: dbService,
          ),
        ),
        Provider(create: (_) => ttsService),
      ],
      child: const LenzoApp(),
    ),
  );
}

class LenzoApp extends StatelessWidget {
  const LenzoApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();

    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: LenzoTheme.lightTheme,
      darkTheme: LenzoTheme.darkTheme,
      themeMode: themeProvider.themeMode,
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, authSnapshot) {
        if (authSnapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(
              color: LenzoTheme.primaryCyan,
            ),
          );
        }

          if (authSnapshot.hasData && authSnapshot.data != null) {
            return const DashboardScreen();
          }

        return LoginScreen();
      },
    );
  }
}