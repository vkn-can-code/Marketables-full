import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_windowmanager/flutter_windowmanager.dart';
import 'package:screen_protector/screen_protector.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_flutter/services/auth_service.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:async';
import 'package:app_links/app_links.dart';

import 'package:provider/provider.dart';
import 'package:mobile_flutter/providers/app_state.dart';
import 'package:mobile_flutter/screens/login_screen.dart';
import 'package:mobile_flutter/screens/dashboard_screen.dart';
import 'package:mobile_flutter/screens/video_player_screen.dart';
import 'package:mobile_flutter/screens/profile_screen.dart';
import 'package:mobile_flutter/screens/create_profile_screen.dart';
import 'package:mobile_flutter/screens/edit_profile_screen.dart';
import 'package:mobile_flutter/screens/notification_screen.dart';
import 'package:mobile_flutter/screens/security_settings_screen.dart';
import 'package:mobile_flutter/screens/notification_settings_screen.dart';
import 'package:mobile_flutter/screens/subscription_billing_screen.dart';
import 'package:mobile_flutter/screens/payment_history_screen.dart';
import 'package:mobile_flutter/screens/bookmarks_screen.dart';
import 'package:mobile_flutter/screens/chapter_completion_screen.dart';
import 'package:mobile_flutter/models/course_model.dart';

const Color appBackground = Color(0xFFF5F5F7);
const Color appSurface = Color(0xFFFFFFFF);
const Color appPrimary = Color(0xFF0056D2);
const Color appAccent = Color(0xFFEBF3FF);
const Color appText = Color(0xFF1C1D1F);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // OS-Level Screen Capture Blocking
  if (!kIsWeb) {
    if (Platform.isAndroid) {
      await FlutterWindowManager.addFlags(FlutterWindowManager.FLAG_SECURE);
    }
    await ScreenProtector.preventScreenshotOn();
  }
  
  runApp(
    ChangeNotifierProvider(
      create: (context) => AppState(),
      child: TraderApp(),
    ),
  );
}

CustomTransitionPage buildPageWithDefaultTransition({
  required BuildContext context, 
  required GoRouterState state, 
  required Widget child,
}) {
  return CustomTransitionPage(
    key: state.pageKey,
    child: child,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      return FadeTransition(
        opacity: CurveTween(curve: Curves.easeInOut).animate(animation),
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0.05, 0),
            end: Offset.zero,
          ).animate(CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          )),
          child: child,
        ),
      );
    },
  );
}

final GoRouter _router = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      pageBuilder: (context, state) => buildPageWithDefaultTransition(context: context, state: state, child: LoginScreen()),
    ),
    GoRoute(
      path: '/dashboard',
      pageBuilder: (context, state) => buildPageWithDefaultTransition(context: context, state: state, child: DashboardScreen()),
    ),
    GoRoute(
      path: '/notifications',
      pageBuilder: (context, state) => buildPageWithDefaultTransition(context: context, state: state, child: NotificationScreen()),
    ),
    GoRoute(
      path: '/profile',
      pageBuilder: (context, state) => buildPageWithDefaultTransition(context: context, state: state, child: ProfileDashboardScreen()),
    ),
    GoRoute(
      path: '/profile/create',
      pageBuilder: (context, state) => buildPageWithDefaultTransition(context: context, state: state, child: CreateProfileScreen()),
    ),
    GoRoute(
      path: '/profile/edit',
      pageBuilder: (context, state) => buildPageWithDefaultTransition(context: context, state: state, child: EditProfileScreen()),
    ),
    GoRoute(
      path: '/profile/security',
      pageBuilder: (context, state) => buildPageWithDefaultTransition(context: context, state: state, child: SecuritySettingsScreen()),
    ),
    GoRoute(
      path: '/profile/notifications',
      pageBuilder: (context, state) => buildPageWithDefaultTransition(context: context, state: state, child: NotificationSettingsScreen()),
    ),
    GoRoute(
      path: '/profile/billing',
      pageBuilder: (context, state) => buildPageWithDefaultTransition(context: context, state: state, child: SubscriptionBillingScreen()),
    ),
    GoRoute(
      path: '/profile/payments',
      pageBuilder: (context, state) => buildPageWithDefaultTransition(context: context, state: state, child: PaymentHistoryScreen()),
    ),

    GoRoute(
      path: '/bookmarks',
      pageBuilder: (context, state) => buildPageWithDefaultTransition(context: context, state: state, child: BookmarksScreen(videoId: state.extra as String? ?? '')),
    ),

    GoRoute(
      path: '/chapter_complete',
      pageBuilder: (context, state) => buildPageWithDefaultTransition(context: context, state: state, child: ChapterCompletionScreen(chapterTitle: state.extra as String? ?? 'Awesome Chapter')),
    ),
    GoRoute(
      path: '/video',
      pageBuilder: (context, state) {
        VideoItem? video;
        CourseModule? module;
        
        if (state.extra is Map) {
          final map = state.extra as Map;
          video = map['video'] as VideoItem?;
          module = map['module'] as CourseModule?;
        } else {
          video = state.extra as VideoItem?;
        }

        return buildPageWithDefaultTransition(
          context: context, 
          state: state, 
          child: VideoPlayerScreen(
            video: video ?? VideoItem(id: 'default', title: 'Video', url: 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4', type: VideoType.cloudflare, isFree: true, durationSeconds: 0),
            module: module,
          )
        );
      },
    ),
  ],
);

class TraderApp extends StatefulWidget {
  @override
  _TraderAppState createState() => _TraderAppState();
}

class _TraderAppState extends State<TraderApp> {
  late AppLinks _appLinks;
  StreamSubscription<Uri>? _linkSubscription;

  @override
  void initState() {
    super.initState();
    initDeepLinks();
  }

  Future<void> initDeepLinks() async {
    _appLinks = AppLinks();
    
    final Uri? initialUri = await _appLinks.getInitialLink();
    if (initialUri != null) {
      _handleDeepLink(initialUri);
    }
    
    _linkSubscription = _appLinks.uriLinkStream.listen((uri) {
      _handleDeepLink(uri);
    });
  }

  void _handleDeepLink(Uri uri) {
    if (uri.scheme == 'marketables' && uri.host == 'payment') {
      if (uri.path == '/success') {
         // Refresh app state to clear premium lock and fetch new isPremium status
         final appState = Provider.of<AppState>(context, listen: false);
         appState.fetchProfile();
         appState.fetchTimeline();
         // Route back to dashboard
         _router.go('/dashboard');
      }
    }
  }

  @override
  void dispose() {
    _linkSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Marketable',
      theme: ThemeData(
        brightness: Brightness.light,
        primaryColor: appPrimary,
        scaffoldBackgroundColor: appBackground,
        colorScheme: ColorScheme.light(
          primary: appPrimary,
          secondary: appPrimary,
          surface: appSurface,
        ),
        textTheme: TextTheme(
          bodyLarge: TextStyle(color: appText),
          bodyMedium: TextStyle(color: appText),
        ),
        appBarTheme: AppBarTheme(
          backgroundColor: appSurface,
          foregroundColor: appText,
          elevation: 0,
        ),
      ),
      routerConfig: _router,
    );
  }
}
