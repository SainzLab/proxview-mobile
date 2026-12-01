import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_callkit_incoming/entities/android_params.dart';
import 'package:flutter_callkit_incoming/entities/call_event.dart';
import 'package:flutter_callkit_incoming/entities/call_kit_params.dart';
import 'package:flutter_callkit_incoming/entities/notification_params.dart';
import 'package:flutter_callkit_incoming/flutter_callkit_incoming.dart';

import 'notification_service.dart';

class AlertPushPayload {
  final String rawAlertId;

  final int? alertId;
  final String targetName;
  final String severity;
  final String actionType;
  final String message;

  const AlertPushPayload({
    required this.rawAlertId,
    required this.alertId,
    required this.targetName,
    required this.severity,
    required this.actionType,
    required this.message,
  });

  factory AlertPushPayload.fromData(Map<String, dynamic> data) {
    String read(String key, String fallback) {
      final v = data[key]?.toString().trim() ?? '';
      return v.isEmpty ? fallback : v;
    }

    final raw = read('alert_id', '');
    return AlertPushPayload(
      rawAlertId: raw,
      alertId: int.tryParse(raw),
      targetName: read('target_name', 'Monitoring Alert'),
      severity: read('severity', 'WARNING').toUpperCase(),
      actionType: read('action_type', 'Pesan'),
      message: read('message', ''),
    );
  }

  static bool isProxViewPayload(Map<String, dynamic> data) =>
      data.containsKey('alert_id') || data.containsKey('action_type');

  bool get isCall => actionType.toLowerCase() == 'call';

  bool get isSimulation => alertId == null;

  int get notificationId => alertId ?? (rawAlertId.hashCode & 0x7fffffff);

  String get callId => rawAlertId.isNotEmpty
      ? 'proxview-$rawAlertId'
      : 'proxview-${DateTime.now().millisecondsSinceEpoch}';

  Map<String, dynamic> toExtra() => <String, dynamic>{
        'alert_id': rawAlertId,
        'target_name': targetName,
        'severity': severity,
        'action_type': actionType,
        'message': message,
      };
}

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  if (!AlertPushPayload.isProxViewPayload(message.data)) return;
  final payload = AlertPushPayload.fromData(message.data);
  await PushNotificationService.presentPayload(payload);
}

class PushNotificationService {
  static final PushNotificationService _instance =
      PushNotificationService._internal();
  factory PushNotificationService() => _instance;
  PushNotificationService._internal();

  static const Duration _tokenTimeout = Duration(seconds: 5);

  StreamSubscription<RemoteMessage>? _onMessageSub;
  StreamSubscription<CallEvent?>? _callEventSub;
  bool _listening = false;
  int? _pendingAcceptedAlertId;

  ValueChanged<AlertPushPayload>? onForegroundAlert;

  ValueChanged<int>? onEmergencyCallDeclined;

  Future<String?> fetchToken() async {
    if (kIsWeb) return null;
    try {
      final token = await FirebaseMessaging.instance
          // ignore: deprecated_member_use
          .getToken()
          .timeout(_tokenTimeout);
      final trimmed = token?.trim();
      return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
    } catch (e) {
      debugPrint('[FCM] Gagal mengambil token: $e');
      return null;
    }
  }

  Future<void> revokeToken() async {
    if (kIsWeb) return;
    try {
      // ignore: deprecated_member_use
      await FirebaseMessaging.instance.deleteToken().timeout(_tokenTimeout);
    } catch (e) {
      debugPrint('[FCM] Gagal mencabut token: $e');
    }
    try {
      await FlutterCallkitIncoming.endAllCalls();
    } catch (_) {}
  }

  Future<void> startListening() async {
    if (_listening || kIsWeb) return;
    _listening = true;

    _onMessageSub = FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
    _callEventSub = FlutterCallkitIncoming.onEvent.listen(
      _handleCallEvent,
      onError: (Object e) => debugPrint('[CALLKIT] Event error: $e'),
    );

    await _recoverAcceptedCallOnColdStart();
  }

  Future<void> stopListening() async {
    await _onMessageSub?.cancel();
    await _callEventSub?.cancel();
    _onMessageSub = null;
    _callEventSub = null;
    _listening = false;
  }

  int? consumePendingAcceptedAlertId() {
    final id = _pendingAcceptedAlertId;
    _pendingAcceptedAlertId = null;
    return id;
  }

  void _handleForegroundMessage(RemoteMessage message) {
    if (!AlertPushPayload.isProxViewPayload(message.data)) return;
    final payload = AlertPushPayload.fromData(message.data);

    final handler = onForegroundAlert;
    if (!payload.isSimulation && handler != null) {
      handler(payload);
      return;
    }
    unawaited(presentPayload(payload));
  }

  void _handleCallEvent(CallEvent? event) {
    switch (event) {
      case CallEventActionCallAccept(:final callKitParams):
        unawaited(_onCallAccepted(callKitParams));
      case CallEventActionCallDecline(:final callKitParams):
        unawaited(_onCallDeclined(callKitParams));
      default:
        break;
    }
  }

  Future<void> _onCallAccepted(CallKitParams params) async {
    try {
      await FlutterCallkitIncoming.endCall(params.id);
    } catch (_) {}

    final alertId = _alertIdFromParams(params);
    if (alertId == null) {
      debugPrint('[CALLKIT] Panggilan simulasi diterima: ${params.id}');
      return;
    }

    unawaited(NotificationService().stopEmergencyCall(alertId));

    final openHandler = NotificationService().onEmergencyAlertOpened;
    if (openHandler != null) {
      openHandler(alertId);
    } else {
      _pendingAcceptedAlertId = alertId;
    }
  }

  Future<void> _onCallDeclined(CallKitParams params) async {
    final alertId = _alertIdFromParams(params);
    if (alertId == null) return;
    unawaited(NotificationService().stopEmergencyCall(alertId));
    onEmergencyCallDeclined?.call(alertId);
  }

  Future<void> _recoverAcceptedCallOnColdStart() async {
    try {
      final calls = await FlutterCallkitIncoming.activeCalls();
      for (final call in calls) {
        if (call.isAccepted) {
          await _onCallAccepted(call);
        }
      }
    } catch (e) {
      debugPrint('[CALLKIT] Gagal membaca panggilan aktif: $e');
    }
  }

  static int? _alertIdFromParams(CallKitParams params) {
    final raw = params.extra?['alert_id']?.toString();
    return raw == null ? null : int.tryParse(raw);
  }

  static Future<void> presentPayload(AlertPushPayload payload) async {
    if (payload.isCall) {
      await _showCallKit(payload);
    } else {
      await NotificationService().showDataNotification(
        id: payload.notificationId,
        title: NotificationService.formatNotificationTitle(
          severity: payload.severity,
          targetName: payload.targetName,
          isCall: false,
        ),
        body: NotificationService.formatNotificationBody(payload.message),
      );
    }
  }

  static Future<void> _showCallKit(AlertPushPayload payload) async {
    final cleanMessage =
        NotificationService.formatNotificationBody(payload.message);
    final callerTitle = '[${payload.severity}] ${payload.targetName}';

    final params = CallKitParams(
      id: payload.callId,
      nameCaller: callerTitle,
      appName: 'ProxView',
      handle: cleanMessage,
      type: 0,
      duration: 30000,
      extra: payload.toExtra(),
      android: const AndroidParams(
        isCustomNotification: false,
        isShowLogo: false,
        isShowFullLockedScreen: true,
        isImportant: true,
        backgroundColor: '#0B0F19',
        actionColor: '#10B981',
        textAccept: 'TANGANI',
        textDecline: 'TUTUP ALARM',
        incomingCallNotificationChannelName:
            NotificationService.callChannelName,
        missedCallNotificationChannelName: 'Panggilan Insiden Terlewat',
      ),
      missedCallNotification: const NotificationParams(
        showNotification: true,
        isShowCallback: false,
        subtitle: 'Panggilan darurat insiden terlewat',
      ),
      callingNotification: const NotificationParams(
        showNotification: true,
        isShowCallback: false,
        subtitle: NotificationService.callChannelName,
      ),
    );

    try {
      await FlutterCallkitIncoming.showCallkitIncoming(params);
    } catch (e) {
      debugPrint('[CALLKIT] Gagal menampilkan panggilan: $e');
      await NotificationService().showDataNotification(
        id: payload.notificationId,
        title: NotificationService.formatNotificationTitle(
          severity: payload.severity,
          targetName: payload.targetName,
          isCall: true,
        ),
        body: cleanMessage,
        isCall: true,
      );
    }
  }
}
