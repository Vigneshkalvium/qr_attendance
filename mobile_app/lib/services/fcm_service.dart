import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'api_service.dart';

class FCMService {
  static final FCMService _instance = FCMService._internal();
  late FirebaseMessaging _firebaseMessaging;
  late FlutterLocalNotificationsPlugin _localNotifications;

  // Callback for when a message is received while app is in foreground
  static void Function(RemoteMessage)? onMessageCallback;

  // Callback for when a notification is tapped
  static void Function(RemoteMessage)? onMessageOpenedAppCallback;

  factory FCMService() {
    return _instance;
  }

  FCMService._internal();

  /// Initialize Firebase and FCM
  static Future<void> initializeFirebase() async {
    try {
      print('🔥 [FCM] Initializing Firebase...');

      await Firebase.initializeApp();

      print('✅ [FCM] Firebase initialized successfully');

      // Initialize FCM
      await _instance._initializeFCM();
    } catch (e) {
      print('❌ [FCM] Firebase initialization failed: $e');
    }
  }

  /// Setup FCM handlers
  Future<void> _initializeFCM() async {
    _firebaseMessaging = FirebaseMessaging.instance;
    _localNotifications = FlutterLocalNotificationsPlugin();
    await _initializeLocalNotifications();

    try {
      // Request notification permissions (for iOS)
      NotificationSettings settings = await _firebaseMessaging
          .requestPermission(
            alert: true,
            announcement: false,
            badge: true,
            criticalAlert: false,
            provisional: false,
            sound: true,
          );

      print('✅ [FCM] User permission: ${settings.authorizationStatus}');

      // Get FCM token and register it
      String? token = await _firebaseMessaging.getToken();
      if (token != null) {
        print('🎫 [FCM] Device token: $token');
        await registerDeviceToken(token);
      }

      // Handle message when app is in foreground
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        print('📨 [FCM] Message received in foreground');
        print('Title: ${message.notification?.title}');
        print('Body: ${message.notification?.body}');

        if (onMessageCallback != null) {
          onMessageCallback!(message);
        }

        // Show local notification
        _instance._showNotification(message);
      });

      // Handle message when app is opened from notification
      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        print('📬 [FCM] Message opened app');

        if (onMessageOpenedAppCallback != null) {
          onMessageOpenedAppCallback!(message);
        }
      });

      // Handle background message
      FirebaseMessaging.onBackgroundMessage(_backgroundMessageHandler);

      // Get any message that caused the app to open from terminated state
      RemoteMessage? initialMessage = await _firebaseMessaging
          .getInitialMessage();
      if (initialMessage != null) {
        print('📪 [FCM] App opened from terminated state with message');
        if (onMessageOpenedAppCallback != null) {
          onMessageOpenedAppCallback!(initialMessage);
        }
      }
    } catch (e) {
      print('❌ [FCM] FCM setup failed: $e');
    }
  }

  /// Register device token with backend
  static Future<void> registerDeviceToken(String token) async {
    try {
      print('📤 [FCM] Registering device token with backend...');

      // For now, we'll store the token in a simple way
      // In production, you'd associate this with a user ID
      final response = await ApiService.registerDeviceToken(token);

      if (response) {
        print('✅ [FCM] Device token registered successfully');
      } else {
        print('⚠️ [FCM] Failed to register device token');
      }
    } catch (e) {
      print('❌ [FCM] Error registering device token: $e');
    }
  }

  /// Initialize local notifications
  Future<void> _initializeLocalNotifications() async {
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const DarwinInitializationSettings iosSettings =
        DarwinInitializationSettings(
          requestSoundPermission: true,
          requestBadgePermission: true,
          requestAlertPermission: true,
        );

    const InitializationSettings settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _localNotifications.initialize(settings);
    print('✅ [FCM] Local notifications initialized');
  }

  /// Background message handler
  static Future<void> _backgroundMessageHandler(RemoteMessage message) async {
    print('🔄 [FCM] Background message received: ${message.messageId}');
    print('Title: ${message.notification?.title}');
    print('Body: ${message.notification?.body}');
  }

  /// Show notification in foreground
  Future<void> _showNotification(RemoteMessage message) async {
    try {
      print('🔔 [FCM] Showing notification: ${message.notification?.title}');

      const AndroidNotificationDetails androidDetails =
          AndroidNotificationDetails(
            'high_importance_channel',
            'High Importance Notifications',
            channelDescription:
                'This channel is used for important notifications',
            importance: Importance.max,
            priority: Priority.high,
            showWhen: true,
          );

      const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
        presentSound: true,
        presentBadge: true,
        presentAlert: true,
      );

      const NotificationDetails notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      await _localNotifications.show(
        message.hashCode,
        message.notification?.title ?? '🎯 Session Live!',
        message.notification?.body ?? 'You have a new notification',
        notificationDetails,
      );

      print('✅ [FCM] Notification displayed successfully');
    } catch (e) {
      print('❌ [FCM] Error showing notification: $e');
    }
  }

  /// Get FCM token
  Future<String?> getToken() async {
    return await _firebaseMessaging.getToken();
  }

  /// Refresh FCM token
  Future<void> refreshToken() async {
    try {
      String? newToken = await _firebaseMessaging.getToken(
        vapidKey: null, // For Android, vapidKey is not needed
      );
      if (newToken != null) {
        print('🔄 [FCM] Token refreshed: $newToken');
        await registerDeviceToken(newToken);
      }
    } catch (e) {
      print('❌ [FCM] Error refreshing token: $e');
    }
  }

  /// Listen to token refresh events
  void listenToTokenRefresh() {
    _firebaseMessaging.onTokenRefresh.listen((newToken) {
      print('🔄 [FCM] Token refreshed: $newToken');
      registerDeviceToken(newToken);
    });
  }
}
