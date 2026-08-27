import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'firestore_service.dart';

/// Handles FCM token registration + displaying notifications while the
/// app is in the foreground (FCM does this automatically in background/
/// terminated states on Android/iOS as long as a Cloud Function — or any
/// backend — sends the push when a new message is written to Firestore).
///
/// NOTE: Actually *triggering* a push to the other device when a message
/// is sent requires server-side code (a Cloud Function `onCreate` trigger
/// on `chats/{chatId}/messages/{messageId}` that calls the FCM Admin SDK).
/// Cloud Functions need the Blaze (pay-as-you-go) plan enabled, though it
/// still has a generous free tier. See functions/index.js in this project
/// for the trigger to deploy. If you want to stay 100% on the Spark (free)
/// plan, you can skip server push and rely on Firestore's realtime stream
/// while the app is open, showing a local notification only in-app.
class NotificationService {
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
  FlutterLocalNotificationsPlugin();
  final FirestoreService _firestoreService;

  NotificationService(this._firestoreService);

  Future<void> initialize(String uid) async {
    await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings();
    await _localNotifications.initialize(
      const InitializationSettings(android: androidInit, iOS: iosInit),
    );

    final token = await _messaging.getToken();
    if (token != null) {
      await _firestoreService.saveFcmToken(uid, token);
    }
    _messaging.onTokenRefresh.listen((t) {
      _firestoreService.saveFcmToken(uid, t);
    });

    // Foreground messages don't auto-display on Android — show manually.
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      final notification = message.notification;
      if (notification != null) {
        _localNotifications.show(
          notification.hashCode,
          notification.title,
          notification.body,
          const NotificationDetails(
            android: AndroidNotificationDetails(
              'chat_messages',
              'Chat Messages',
              channelDescription: 'Incoming chat message notifications',
              importance: Importance.high,
              priority: Priority.high,
            ),
            iOS: DarwinNotificationDetails(),
          ),
        );
      }
    });
  }
}

/// Must be a top-level function. Register in main.dart with
/// FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler).
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Background/terminated pushes are rendered natively by the OS using
  // the notification payload — nothing to do here unless you need custom
  // data processing.
}