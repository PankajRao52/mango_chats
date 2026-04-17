import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:zego_uikit_prebuilt_call/zego_uikit_prebuilt_call.dart';

import 'screens/chat_screen.dart';
import 'screens/login_screen.dart';
import 'screens/splash_screen.dart';
import 'services/app_backend.dart';
import 'services/firebase_backend.dart';
import 'services/screenshot_service.dart';
import 'theme_notifier.dart';

final _navigatorKey = GlobalKey<NavigatorState>();

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } catch (_) {}
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
    // Request permission for iOS/Android
    await FirebaseMessaging.instance.requestPermission();
    runApp(ChatAppWidget(backend: FirebaseBackend()));
  } catch (e) {
    runApp(MaterialApp(
      home: Scaffold(
        backgroundColor: Colors.red,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Text(
              'Firebase Initialization Failed: $e\nEnsure google-services.json (Android) or GoogleService-Info.plist (iOS) are correctly placed.',
              style: const TextStyle(color: Colors.white, fontSize: 16),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    ));
  }
}

class ChatAppWidget extends StatefulWidget {
  final AppBackend backend;

  const ChatAppWidget({super.key, required this.backend});

  @override
  State<ChatAppWidget> createState() => _ChatAppWidgetState();
}

class _ChatAppWidgetState extends State<ChatAppWidget> {
  bool _showSplash = true;
  late ScreenshotService _screenshotService;

  void _finishSplash() => setState(() => _showSplash = false);

  @override
  void initState() {
    super.initState();
    _screenshotService = ScreenshotService(
      getContext: () => _navigatorKey.currentContext,
    );
  }

  @override
  void dispose() {
    _screenshotService.stopListening();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (context, mode, child) {
        return MaterialApp(
          navigatorKey: _navigatorKey,
          title: 'Mango Chats',
          debugShowCheckedModeBanner: false,
          themeMode: mode,
          theme: ThemeData(
            primaryColor: const Color(0xFF2563EB),
            useMaterial3: true,
            brightness: Brightness.light,
            colorScheme: ColorScheme.light(
              primary: const Color(0xFF2563EB),
              secondary: const Color(0xFF2563EB),
              tertiary: const Color(0xFF38BDF8),
              surface: Color(0xFFFFFFFF),
            ),
            scaffoldBackgroundColor: const Color(0xFFF5F5F5),
            appBarTheme: const AppBarTheme(
              backgroundColor: Color(0xFF2563EB),
              foregroundColor: Color(0xFFFFFFFF),
              elevation: 4,
            ),
          ),
          darkTheme: ThemeData(
            primaryColor: const Color(0xFF2563EB),
            useMaterial3: true,
            brightness: Brightness.dark,
            colorScheme: ColorScheme.dark(
              primary: const Color(0xFF2563EB),
              secondary: const Color(0xFF2563EB),
              tertiary: const Color(0xFF38BDF8),
              surface: const Color(0xFF0F172A),
            ),
            scaffoldBackgroundColor: const Color(0xFF0F172A),
            appBarTheme: const AppBarTheme(
              backgroundColor: Color(0xFF2563EB),
              foregroundColor: Color(0xFFFFFFFF),
              elevation: 4,
            ),
          ),
          home: _showSplash
              ? SplashScreen(onFinish: _finishSplash)
              : StreamBuilder<AuthUser?>(
                  stream: widget.backend.authStateChanges(),
                  builder: (context, snapshot) {
                    // Still waiting for Firebase Auth to respond
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Scaffold(
                        backgroundColor: Color(0xFF0F172A),
                        body: Center(
                          child: CircularProgressIndicator(
                            color: Color(0xFF38BDF8),
                            strokeWidth: 2,
                          ),
                        ),
                      );
                    }
                    final user = snapshot.data;
                    if (user == null) {
                      _screenshotService.stopListening();
                      ZegoUIKitPrebuiltCallInvitationService().uninit();
                      return LoginScreen(backend: widget.backend);
                    }
                    _screenshotService.startListening();
                    
                    // Init Zego call invitations
                    ZegoUIKitPrebuiltCallInvitationService().init(
                      appID: 123456789, // Replace with real appID in production
                      appSign: "1" * 64, // Replace with real appSign in production
                      userID: user.uid,
                      userName: user.displayName ?? user.email ?? 'User',
                      plugins: [],
                    );

                    return ChatScreen(backend: widget.backend);
                  },
                ),
        );
      },
    );
  }
}
