import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

import 'db.dart';

final GlobalKey<ScaffoldMessengerState> messengerKey = GlobalKey<ScaffoldMessengerState>();

class Notifications {
  Notifications._();

  /// Asks for permission, saves this phone's notification token on the
  /// member's profile, and shows a small banner when a message arrives
  /// while the app is open.
  /// Sending the actual push when someone posts needs a server function
  /// step (see FIREBASE_SETUP.md).
  static Future<void> setup(String uid) async {
    final messaging = FirebaseMessaging.instance;
    await messaging.requestPermission();
    final token = await messaging.getToken();
    if (token != null) {
      await Db.saveToken(uid, token);
    }
    messaging.onTokenRefresh.listen((t) {
      Db.saveToken(uid, t);
    });
    FirebaseMessaging.onMessage.listen((message) {
      final title = message.notification?.title ?? 'Naya update';
      final body = message.notification?.body ?? '';
      messengerKey.currentState?.showSnackBar(
        SnackBar(content: Text(body.isEmpty ? title : '$title\n$body')),
      );
    });
  }
}
