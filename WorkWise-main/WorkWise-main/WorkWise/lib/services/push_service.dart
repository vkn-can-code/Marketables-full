// lib/services/push_service.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// Global instance (used everywhere including main.dart & signin.dart)
late PushService pushService;

final FlutterLocalNotificationsPlugin _fln = FlutterLocalNotificationsPlugin();

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint("🔥 Background FCM: ${message.messageId} | data: ${message.data}");
}

class PushService {
  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _fs = FirebaseFirestore.instance;
  final GlobalKey<NavigatorState> navigatorKey;

  PushService({required this.navigatorKey});

  // ---------------------------------------------------------------------------
  // INITIALIZATION
  // ---------------------------------------------------------------------------
  Future<void> init() async {
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    final iosInit = DarwinInitializationSettings();
    final initSettings = InitializationSettings(android: androidInit, iOS: iosInit);

    await _fln.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (resp) {
        final payload = resp.payload ?? '';
        _onPayloadTap(payload);
      },
    );

    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
    await _createNotificationChannels();

    final permission = await _fcm.requestPermission(alert: true, sound: true, badge: true);
    debugPrint(" FCM permission: ${permission.authorizationStatus}");

    if (_auth.currentUser != null) {
      await _saveTokenToFirestore();
    }

    _fcm.onTokenRefresh.listen((token) => _saveTokenToFirestore(token: token));

    FirebaseMessaging.onMessage.listen((msg) async {
      debugPrint("FCM Foreground: ${msg.data}");
      await _showLocal(msg);
    });

    FirebaseMessaging.onMessageOpenedApp.listen((msg) {
      debugPrint("FCM OpenedApp: ${msg.data}");
      _handleDataNavigation(msg.data);
    });

    final initial = await _fcm.getInitialMessage();
    if (initial != null) {
      debugPrint("FCM InitialMessage: ${initial.data}");
      Future.microtask(() => _handleDataNavigation(initial.data));
    }
  }

  // ---------------------------------------------------------------------------
  // TOPICS
  // ---------------------------------------------------------------------------
  Future<void> registerAndSubscribe(String officeId) async {
    await _saveTokenToFirestore();
    if (officeId.trim().isNotEmpty && officeId != "all") {
      final topic = "branch_$officeId";
      await _fcm.subscribeToTopic(topic);
      debugPrint("Subscribed to $topic");
    }
  }

  // ---------------------------------------------------------------------------
  // TOKEN SAVE
  // ---------------------------------------------------------------------------
  Future<void> _saveTokenToFirestore({String? token}) async {
    final user = _auth.currentUser;
    if (user == null) return;

    final t = token ?? await _fcm.getToken();
    if (t == null) return;

    await _fs.collection("users").doc(user.uid).collection("fcmTokens").doc(t).set({
      "token": t,
      "platform": Platform.operatingSystem,
      "createdAt": FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    debugPrint("💾 Token saved for ${user.uid}");
  }

  // ---------------------------------------------------------------------------
  // SHOW LOCAL NOTIFICATION
  // ---------------------------------------------------------------------------
  Future<void> _showLocal(RemoteMessage msg) async {
    final title = msg.notification?.title ?? msg.data["title"] ?? "WorkWise";
    final body = msg.notification?.body ?? msg.data["body"] ?? "";
    final payload = msg.data["announcementId"] ?? msg.data["taskId"] ?? "";

    const android = AndroidNotificationDetails(
      "workwise_channel",
      "Workwise Notifications",
      importance: Importance.max,
      priority: Priority.high,
    );

    const ios = DarwinNotificationDetails();

    await _fln.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      const NotificationDetails(android: android, iOS: ios),
      payload: payload,
    );
  }

  // ---------------------------------------------------------------------------
  // HANDLE NAVIGATION ON TAP
  // ---------------------------------------------------------------------------
  void _handleDataNavigation(Map<String, dynamic> data) {
    if (data.containsKey("announcementId")) {
      navigatorKey.currentState?.pushNamed(
        "/announcementDetail",
        arguments: {"id": data["announcementId"]},
      );
      return;
    }
    if (data.containsKey("taskId")) {
      navigatorKey.currentState?.pushNamed(
        "/taskDetail",
        arguments: {"taskId": data["taskId"]},
      );
      return;
    }
  }

  void _onPayloadTap(String payload) {
    if (payload.isEmpty) return;
    navigatorKey.currentState?.pushNamed(
      "/announcementDetail",
      arguments: {"id": payload},
    );
  }

  // ---------------------------------------------------------------------------
  // CHANNELS
  // ---------------------------------------------------------------------------
  Future<void> _createNotificationChannels() async {
    final android = _fln.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return;

    const mainChannel = AndroidNotificationChannel(
      "workwise_channel",
      "Workwise Notifications",
      description: "General notifications",
      importance: Importance.max,
    );

    await android.createNotificationChannel(mainChannel);
  }
}
