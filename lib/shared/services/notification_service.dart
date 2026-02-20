import 'package:flutter/foundation.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;

  Future<void> initialize() async {
    // Request permission for mobile
    final settings = await _firebaseMessaging.requestPermission(
      alert: true,
      announcement: false,
      badge: true,
      carPlay: false,
      criticalAlert: false,
      provisional: false,
      sound: true,
    );

    if (kDebugMode) {
      print('Notification permission status: ${settings.authorizationStatus}');
    }
    
    // Get FCM token
    final token = await _firebaseMessaging.getToken();
    if (token != null) {
      await _saveFCMToken(token);
      if (kDebugMode) print('FCM Token: $token');
    }

    // Handle foreground messages
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
    
    // Handle token refresh
    _firebaseMessaging.onTokenRefresh.listen(_saveFCMToken);
  }

  Future<void> _saveFCMToken(String token) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .update({'fcmToken': token});
      }
    } catch (e) {
      if (kDebugMode) print('Error saving FCM token: $e');
    }
  }

  void _handleForegroundMessage(RemoteMessage message) {
    final notification = message.notification;
    if (notification != null) {
      // Show in-app notification
      _showInAppNotification(
        title: notification.title ?? 'New Notification',
        body: notification.body ?? '',
      );
    }
  }

  void _showInAppNotification({required String title, required String body}) {
    // This would show a snackbar or in-app notification
    // For now, just print it
    if (kDebugMode) {
      print('In-app notification: $title - $body');
    }
  }

  // Send push notification (creates document for cloud function)
  Future<void> sendPushNotification({
    required String userId,
    required String title,
    required String body,
    Map<String, String>? data,
  }) async {
    try {
      // Create notification document (triggers cloud function)
      await FirebaseFirestore.instance.collection('notifications').add({
        'userId': userId,
        'title': title,
        'body': body,
        'data': data ?? {},
        'createdAt': FieldValue.serverTimestamp(),
        'read': false,
        'type': 'push_notification',
      });

      if (kDebugMode) {
        print('Push notification sent to $userId: $title - $body');
      }
    } catch (e) {
      if (kDebugMode) print('Error sending push notification: $e');
    }
  }

  // Schedule notification via cloud function
  Future<void> scheduleNotification({
    required String userId,
    required String title,
    required String body,
    required DateTime scheduledTime,
    Map<String, String>? data,
  }) async {
    try {
      await FirebaseFirestore.instance.collection('scheduled_notifications').add({
        'userId': userId,
        'title': title,
        'body': body,
        'data': data ?? {},
        'scheduledTime': scheduledTime,
        'createdAt': FieldValue.serverTimestamp(),
        'sent': false,
        'type': 'scheduled_notification',
      });

      if (kDebugMode) {
        print('Scheduled notification for $userId at $scheduledTime');
      }
    } catch (e) {
      if (kDebugMode) print('Error scheduling notification: $e');
    }
  }
}
