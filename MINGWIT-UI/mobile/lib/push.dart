import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

class CoastPush {
  static const configured = bool.fromEnvironment('ENABLE_PUSH');
  static final foreground = ValueNotifier<String?>(null),
      opened = ValueNotifier<String?>(null);
  static Future<void> init() async {
    if (!configured || kIsWeb) return;
    await Firebase.initializeApp();
    FirebaseMessaging.onMessage.listen(
      (m) => foreground.value = m.notification?.title ?? 'MINGWIT',
    );
    FirebaseMessaging.onMessageOpenedApp.listen(
      (m) => opened.value = m.data['advisoryId'],
    );
    final initial = await FirebaseMessaging.instance.getInitialMessage();
    if (initial != null) opened.value = initial.data['advisoryId'];
  }

  static Future<bool> toggle(bool enabled) async {
    if (!configured || kIsWeb || Firebase.apps.isEmpty) return false;
    final f = FirebaseMessaging.instance;
    if (!enabled) {
      await f.unsubscribeFromTopic('batangas-advisories');
      return false;
    }
    final p = await f.requestPermission();
    if (p.authorizationStatus != AuthorizationStatus.authorized) return false;
    await f.subscribeToTopic('batangas-advisories');
    return true;
  }
}
