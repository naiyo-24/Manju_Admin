import 'dart:async';
import 'dart:convert';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../models/app_notification.dart';
import '../models/appointment.dart';
import '../models/lab_booking.dart';
import '../models/medicine_order.dart';
import '../services/api_client.dart';
import 'appointment_provider.dart';
import 'auth_provider.dart';
import 'lab_booking_provider.dart';
import 'medicine_order_provider.dart';
import 'notification_provider.dart';

enum WsConnectionStatus { connected, reconnecting, disconnected }

class MedicineOrderAlertState {
  final int unreadCount;
  final String? lastPatientName;
  final String? lastAlertMessage;
  final WsConnectionStatus connectionStatus;

  const MedicineOrderAlertState({
    this.unreadCount = 0,
    this.lastPatientName,
    this.lastAlertMessage,
    this.connectionStatus = WsConnectionStatus.disconnected,
  });

  MedicineOrderAlertState copyWith({
    int? unreadCount,
    String? lastPatientName,
    String? lastAlertMessage,
    WsConnectionStatus? connectionStatus,
  }) {
    return MedicineOrderAlertState(
      unreadCount: unreadCount ?? this.unreadCount,
      lastPatientName: lastPatientName ?? this.lastPatientName,
      lastAlertMessage: lastAlertMessage ?? this.lastAlertMessage,
      connectionStatus: connectionStatus ?? this.connectionStatus,
    );
  }
}

class MedicineOrderAlertNotifier extends Notifier<MedicineOrderAlertState> {
  WebSocketChannel? _channel;
  StreamSubscription? _sub;
  Timer? _reconnectTimer;
  Timer? _pingTimer;
  final AudioPlayer _player = AudioPlayer();
  final Set<String> _seenEventIds = {};
  bool _disposed = false;

  @override
  MedicineOrderAlertState build() {
    final isAuth = ref.watch(authProvider);
    ref.onDispose(() {
      _disposed = true;
      _disconnect();
      _player.dispose();
    });

    if (isAuth) {
      _connect();
    } else {
      _disconnect();
    }
    return const MedicineOrderAlertState();
  }

  String _wsUrl(String token) {
    final base = ApiClient.baseUrl;
    final wsBase = base.startsWith('https://')
        ? base.replaceFirst('https://', 'wss://')
        : base.replaceFirst('http://', 'ws://');
    return '$wsBase/ws/admin/medicine-orders?token=${Uri.encodeQueryComponent(token)}';
  }

  Future<void> _connect() async {
    _disconnect();
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('access_token');
    if (token == null || token.isEmpty || _disposed) return;

    try {
      _channel = WebSocketChannel.connect(Uri.parse(_wsUrl(token)));
      await _channel!.ready;
      if (_disposed) return;
      state = state.copyWith(connectionStatus: WsConnectionStatus.connected);
      _startPingTimer();
      _sub = _channel!.stream.listen(
        _onMessage,
        onError: (_) {
          if (_disposed) return;
          state = state.copyWith(
            connectionStatus: WsConnectionStatus.reconnecting,
          );
          _scheduleReconnect();
        },
        onDone: () {
          if (_disposed) return;
          if (_channel?.closeCode == 1008) {
            state = state.copyWith(
              connectionStatus: WsConnectionStatus.disconnected,
            );
            _disconnect();
            ref.read(authProvider.notifier).logout();
            return;
          }
          state = state.copyWith(
            connectionStatus: WsConnectionStatus.reconnecting,
          );
          _scheduleReconnect();
        },
      );
    } catch (e) {
      if (_disposed) return;
      if (e.toString().contains('403')) {
        state = state.copyWith(
          connectionStatus: WsConnectionStatus.disconnected,
        );
        _disconnect();
        ref.read(authProvider.notifier).logout();
        return;
      }
      state = state.copyWith(connectionStatus: WsConnectionStatus.reconnecting);
      _scheduleReconnect();
    }
  }

  void _onMessage(dynamic raw) {
    if (raw is String && raw.trim() == 'pong') return;
    try {
      final data = jsonDecode(raw as String) as Map<String, dynamic>;
      final type = data['type']?.toString() ?? '';
      final eventKey = (data['notification_id'] ??
              data['order_id'] ??
              data['appointment_id'] ??
              data['booking_id'])
          ?.toString();
      if (eventKey != null && !_seenEventIds.add('$type:$eventKey')) {
        return;
      }
      final patientName = data['patient_name'] as String? ?? 'Customer';

      if (type == 'NEW_MEDICINE_ORDER') {
        const title = 'New Medicine Order';
        final msg = 'New medicine order received from $patientName.';
        state = state.copyWith(
          unreadCount: state.unreadCount + 1,
          lastPatientName: patientName,
          lastAlertMessage: msg,
        );
        _playBell();
        final orderId = data['order_id']?.toString() ??
            DateTime.now().millisecondsSinceEpoch.toString();
        final notifId = data['notification_id']?.toString() ?? orderId;
        ref.read(notificationProvider.notifier).prependNotification(
              AppNotification(
                id: notifId,
                type: type,
                title: title,
                message: msg,
                isRead: false,
                createdAt: DateTime.now(),
                referenceId: orderId,
              ),
            );
        final orderJson = data['order'];
        if (orderJson is Map<String, dynamic>) {
          ref
              .read(medicineOrderProvider.notifier)
              .prependOrder(MedicineOrder.fromJson(orderJson));
        } else {
          ref.read(medicineOrderProvider.notifier).refresh();
        }
      } else if (type == 'NEW_APPOINTMENT') {
        const title = 'New Appointment';
        final msg = 'New appointment booked by $patientName.';
        state = state.copyWith(
          unreadCount: state.unreadCount + 1,
          lastPatientName: patientName,
          lastAlertMessage: msg,
        );
        _playBell();
        final apptId = data['appointment_id']?.toString() ??
            DateTime.now().millisecondsSinceEpoch.toString();
        final notifId = data['notification_id']?.toString() ?? apptId;
        ref.read(notificationProvider.notifier).prependNotification(
              AppNotification(
                id: notifId,
                type: type,
                title: title,
                message: msg,
                isRead: false,
                createdAt: DateTime.now(),
                referenceId: apptId,
              ),
            );
        final apptJson = data['appointment'];
        if (apptJson is Map<String, dynamic>) {
          ref
              .read(appointmentProvider.notifier)
              .prependAppointment(Appointment.fromJson(apptJson));
        } else {
          ref.invalidate(appointmentProvider);
        }
      } else if (type.toLowerCase() == 'appointment_updated') {
        ref.invalidate(appointmentProvider);
      } else if (type == 'NEW_LAB_BOOKING') {
        const title = 'New Lab Booking';
        final msg = 'New lab booking received from $patientName.';
        state = state.copyWith(
          unreadCount: state.unreadCount + 1,
          lastPatientName: patientName,
          lastAlertMessage: msg,
        );
        _playBell();
        final bookingId = data['booking_id']?.toString() ??
            DateTime.now().millisecondsSinceEpoch.toString();
        final notifId = data['notification_id']?.toString() ?? bookingId;
        ref.read(notificationProvider.notifier).prependNotification(
              AppNotification(
                id: notifId,
                type: type,
                title: title,
                message: msg,
                isRead: false,
                createdAt: DateTime.now(),
                referenceId: bookingId,
              ),
            );
        final bookingJson = data['booking'];
        if (bookingJson is Map<String, dynamic>) {
          ref
              .read(labBookingProvider.notifier)
              .prependLabBooking(LabBooking.fromJson(bookingJson));
        } else {
          ref.invalidate(labBookingProvider);
        }
      }
    } catch (_) {}
  }

  Future<void> _playBell() async {
    try {
      await _player.stop();
      await _player.play(AssetSource('sounds/order_ring.mp3'));
    } catch (_) {}
  }

  void _scheduleReconnect() {
    if (_disposed) return;
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(const Duration(seconds: 5), () {
      if (!_disposed && ref.read(authProvider)) {
        _connect();
      }
    });
  }

  void _startPingTimer() {
    _pingTimer?.cancel();
    _pingTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (_disposed || _channel == null) return;
      try {
        _channel!.sink.add('ping');
      } catch (_) {}
    });
  }

  void _disconnect() {
    _pingTimer?.cancel();
    _pingTimer = null;
    _reconnectTimer?.cancel();
    _sub?.cancel();
    _channel?.sink.close();
    _sub = null;
    _channel = null;
  }

  Future<void> stopBell() async {
    try {
      await _player.stop();
    } catch (_) {}
  }

  void clearUnread() {
    state = const MedicineOrderAlertState(unreadCount: 0);
  }
}

final medicineOrderAlertProvider =
    NotifierProvider<MedicineOrderAlertNotifier, MedicineOrderAlertState>(
  MedicineOrderAlertNotifier.new,
);
