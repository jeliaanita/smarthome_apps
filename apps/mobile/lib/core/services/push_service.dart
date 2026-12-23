import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import 'app_notification_service.dart';

class PushService {
  PushService._();
  static final PushService instance = PushService._();

  StreamSubscription<String>? _refreshSub;
  StreamSubscription<RemoteMessage>? _openedSub;
  String? _token;
  String? _installationId;
  bool _started = false;

  Future<void> start({required String? installationId}) async {
    _installationId = installationId;
    if (_started) {
      await _save();
      return;
    }
    _started = true;

    try {
      final fm = FirebaseMessaging.instance;

      final settings = await fm.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      _log('izin: ${settings.authorizationStatus}');
      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        _started = false;
        return;
      }

      // iOS: token APNs harus ada dulu sebelum token FCM bisa diminta.
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        String? apns;
        for (var i = 0; i < 10 && apns == null; i++) {
          apns = await fm.getAPNSToken();
          if (apns == null) await Future.delayed(const Duration(seconds: 1));
        }
        if (apns == null) {
          _log('token APNs belum tersedia (simulator, atau capability '
              'Push Notifications belum aktif)');
          _started = false;
          return;
        }
      }

      _token = await fm.getToken();
      _log('token FCM: ${_token == null ? 'null' : '${_token!.substring(0, 12)}...'}');
      await _save();

      _refreshSub = fm.onTokenRefresh.listen((t) {
        _token = t;
        _save();
      });

      // Ketuk notifikasi sistem -> buka halaman notifikasi.
      _openedSub = FirebaseMessaging.onMessageOpenedApp
          .listen((_) => AppNotificationService.instance.onOpen?.call());
      final initial = await fm.getInitialMessage();
      if (initial != null) AppNotificationService.instance.onOpen?.call();
    } catch (e) {
      _log('start gagal: $e');
      _started = false;
    }
  }

  /// Panggil sebelum AuthService.signOut() (butuh sesi login untuk menghapus).
  Future<void> stop() async {
    await _refreshSub?.cancel();
    await _openedSub?.cancel();
    _refreshSub = null;
    _openedSub = null;

    final token = _token;
    final user = FirebaseAuth.instance.currentUser;
    _started = false;
    _token = null;

    try {
      if (token != null && user != null) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('devices')
            .doc(token)
            .delete();
      }
      await FirebaseMessaging.instance.deleteToken();
    } catch (e) {
      _log('stop gagal: $e');
    }
  }

  Future<void> _save() async {
    final token = _token;
    final user = FirebaseAuth.instance.currentUser;
    if (token == null || user == null) return;
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('devices')
          .doc(token)
          .set({
        'token': token,
        'platform': defaultTargetPlatform.name,
        'installationId': _installationId,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      _log('token tersimpan di Firestore');
    } catch (e) {
      _log('simpan token gagal: $e');
    }
  }

  void _log(String m) {
    if (kDebugMode) debugPrint('[Push] $m');
  }
}
