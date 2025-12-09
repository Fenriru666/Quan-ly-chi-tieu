// lib/main.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:dacn_app/l10n/app_localizations.dart';

// Import các màn hình (Screens)
import 'package:dacn_app/Screens/add_transaction_page.dart';
import 'package:dacn_app/Screens/login_page.dart';
import 'package:dacn_app/Screens/main_screen.dart';
import 'package:dacn_app/Screens/register_page.dart';
import 'package:dacn_app/Screens/forgot_password_page.dart';
import 'package:dacn_app/Screens/auth_wrapper.dart';

// Import utils
import 'package:dacn_app/utils/theme_notifier.dart';
import 'package:dacn_app/utils/language_notifier.dart';

import 'package:intl/date_symbol_data_local.dart';
import 'package:dacn_app/services/local_storage_service.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  bool isOffline = false;

  try {
    await LocalStorageService.init();

    final connectivityResult = await Connectivity().checkConnectivity();
    if (connectivityResult.contains(ConnectivityResult.none)) {
      isOffline = true;
    } else {
      await Firebase.initializeApp();
      // Enable offline persistence
      FirebaseFirestore.instance.settings = const Settings(
        persistenceEnabled: true,
        cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
      );
    }

    await initializeDateFormatting('vi_VN', null);

    runApp(FinanceApp(isOffline: isOffline));
  } catch (e) {
    print('Failed to initialize app: $e');
    // If Firebase fails (e.g. no network and we didn't catch it), try running as offline
    runApp(const FinanceApp(isOffline: true));
  }
}

class FinanceApp extends StatelessWidget {
  final bool isOffline;
  const FinanceApp({super.key, this.isOffline = false});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeNotifier()),
        ChangeNotifierProvider(create: (_) => LanguageNotifier()),
      ],
      child: Consumer2<ThemeNotifier, LanguageNotifier>(
        builder: (context, themeNotifier, languageNotifier, child) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            title: 'Quản lý Chi tiêu',
            themeMode: themeNotifier.currentMode,
            theme: ThemeData(
              primarySwatch: Colors.teal,
              visualDensity: VisualDensity.adaptivePlatformDensity,
            ),
            darkTheme: ThemeData.dark().copyWith(
              primaryColor: Colors.teal.shade700,
              visualDensity: VisualDensity.adaptivePlatformDensity,
              colorScheme: ColorScheme.dark().copyWith(
                primary: Colors.teal.shade300,
                secondary: Colors.tealAccent,
              ),
            ),

            // Localization Configuration
            locale: languageNotifier.locale,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [
              Locale('vi'), // Vietnamese
              Locale('en'), // English
              Locale('ja'), // Japanese
            ],

            home: isOffline
                ? const MainScreen(isOffline: true)
                : StreamBuilder<User?>(
                    stream: FirebaseAuth.instance.authStateChanges(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Scaffold(
                          body: Center(child: CircularProgressIndicator()),
                        );
                      }
                      if (snapshot.hasData) {
                        return const AuthWrapper();
                      }
                      return const LoginPage();
                    },
                  ),

            routes: {
              '/login': (context) => const LoginPage(),
              '/register': (context) => const RegisterPage(),
              '/home': (context) => MainScreen(isOffline: isOffline),
              '/forgot_password': (context) => const ForgotPasswordPage(),
            },
            onGenerateRoute: (settings) {
              if (settings.name == '/add_transaction') {
                final arguments = settings.arguments as Map<String, dynamic>?;
                return MaterialPageRoute(
                  builder: (context) {
                    return AddTransactionPage(arguments: arguments);
                  },
                );
              }
              return null;
            },
          );
        },
      ),
    );
  }
}
