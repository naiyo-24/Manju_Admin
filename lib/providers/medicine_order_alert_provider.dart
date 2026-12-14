import 'dart:async';
import 'dart:convert';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../models/app_notification.dart';
import '../models/medicine_order.dart';
import '../services/api_client.dart';
import 'auth_provider.dart';
import 'medicine_order_provider.dart';
import 'notification_provider.dart';

class MedicineOrderAlertState {
  final int unreadCount;
  final String? lastPatientName;

  const MedicineOrderAlertState({
    this.unreadCount = 0,
    this.lastPatientName,
  });

  MedicineOrderAlertState copyWith({
    int? unreadCount,
    String? lastPatientName,
  }) {
    return MedicineOrderAlertState(
      unreadCount: unreadCount ?? this.unreadCount,
      lastPatientName: lastPatientName ?? this.lastPatientName,
    );
  }
}

class MedicineOrderAlertNotifier extends Notifier<MedicineOrderAlertState> {
  WebSocketChannel? _channel;
  StreamSubscription? _sub;
  Timer? _reconnectTimer;
  final AudioPlayer _player = AudioPlayer();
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
      _sub = _channel!.stream.listen(
        _onMessage,
        onError: (_) => _scheduleReconnect(),
        onDone: _scheduleReconnect,
      );
    } catch (_) {
      _scheduleReconnect();
    }
  }

  void _onMessage(dynamic raw) {
    try {
      final data = jsonDecode(raw as String) as Map<String, dynamic>;
      if (data['type'] == 'NEW_MEDICINE_ORDER') {
        final patientName = data['patient_name'] as String? ?? 'Customer';
        state = state.copyWith(
          unreadCount: state.unreadCount + 1,
          lastPatientName: patientName,
        );
        _playBell();
        final orderId = data['order_id']?.toString() ??
            DateTime.now().millisecondsSinceEpoch.toString();
        ref.read(notificationProvider.notifier).prependNotification(
              AppNotification(
                id: orderId,
                type: 'NEW_MEDICINE_ORDER',
                title: 'New Medicine Order',
                message: 'New medicine order received from $patientName.',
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

  void _disconnect() {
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
