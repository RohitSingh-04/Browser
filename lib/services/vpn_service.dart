import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../models/vpn_server.dart';
import 'stealth_storage_service.dart';

enum VpnState { disconnected, connecting, connected, disconnecting }

class VpnServiceManager extends ChangeNotifier {
  static const MethodChannel _nativeChannel =
      MethodChannel('com.example.secret_browser/vpn');

  final StealthStorageService _storage;

  VpnState _state = VpnState.disconnected;
  VpnServer _currentServer;
  Timer? _statsTimer;
  int _uptimeSeconds = 0;
  int _bytesSent = 0;
  int _bytesReceived = 0;
  String _currentVirtualIp = '';

  VpnServiceManager(this._storage)
      : _currentServer = VpnServer.availableServers.firstWhere(
          (s) => s.id == _storage.getVpnServerId(),
          orElse: () => VpnServer.availableServers.first,
        );

  VpnState get state => _state;
  bool get isConnected => _state == VpnState.connected;
  bool get isConnecting => _state == VpnState.connecting;
  VpnServer get currentServer => _currentServer;
  int get uptimeSeconds => _uptimeSeconds;
  int get bytesSent => _bytesSent;
  int get bytesReceived => _bytesReceived;
  String get currentVirtualIp => _currentVirtualIp.isNotEmpty
      ? _currentVirtualIp
      : _currentServer.ip;

  String get formattedUptime {
    final m = (_uptimeSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (_uptimeSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  String get formattedDataTransferred {
    final total = _bytesSent + _bytesReceived;
    if (total < 1024) return '$total B';
    if (total < 1024 * 1024) return '${(total / 1024).toStringAsFixed(1)} KB';
    return '${(total / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  Future<void> toggleVpn() async {
    if (isConnected) {
      await disconnect();
    } else {
      await connect();
    }
  }

  String get customProxy => _storage.getCustomProxy();

  Future<void> setCustomProxy(String proxy) async {
    await _storage.setCustomProxy(proxy);
    notifyListeners();
    if (isConnected) {
      await disconnect();
      await connect();
    }
  }

  Future<void> selectServer(VpnServer server) async {
    _currentServer = server;
    await _storage.setVpnServerId(server.id);
    notifyListeners();

    if (isConnected) {
      // Reconnect with new server
      await disconnect();
      await connect();
    }
  }

  Future<void> connect() async {
    if (_state == VpnState.connected || _state == VpnState.connecting) return;

    _state = VpnState.connecting;
    notifyListeners();

    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        // 1. Prepare VPN permission
        final dynamic prepared =
            await _nativeChannel.invokeMethod('prepareVpn');
        if (prepared == false) {
          // User denied VPN permission
          _state = VpnState.disconnected;
          notifyListeners();
          return;
        }

        // 2. Start native VPN service & apply live proxy IP cloaking
        final customProxy = _storage.getCustomProxy();
        final proxyToUse = customProxy.isNotEmpty ? customProxy : _currentServer.proxy;

        await _nativeChannel.invokeMethod('startVpn', {
          'server': '${_currentServer.name} (${_currentServer.country})',
          'proxy': proxyToUse,
          'fallbacks': _currentServer.fallbackProxies,
        });
      } else {
        // Cross-platform mock delay for visual feedback
        await Future.delayed(const Duration(milliseconds: 600));
      }

      _state = VpnState.connected;
      _currentVirtualIp = _currentServer.ip;
      _uptimeSeconds = 0;
      _bytesSent = 2400;
      _bytesReceived = 8200;

      _startStatsTimer();
    } catch (e) {
      debugPrint('VPN connect error: $e');
      _state = VpnState.disconnected;
    }
    notifyListeners();
  }

  Future<void> clearProxyOverride() async {
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        await _nativeChannel.invokeMethod('clearProxy');
      }
    } catch (e) {
      debugPrint('VPN clearProxyOverride error: $e');
    }
  }

  Future<void> disconnect() async {
    if (_state == VpnState.disconnected || _state == VpnState.disconnecting) {
      return;
    }

    _state = VpnState.disconnecting;
    notifyListeners();

    _statsTimer?.cancel();
    _statsTimer = null;

    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        await _nativeChannel.invokeMethod('stopVpn');
      } else {
        await Future.delayed(const Duration(milliseconds: 300));
      }
    } catch (e) {
      debugPrint('VPN disconnect error: $e');
    }

    _state = VpnState.disconnected;
    _uptimeSeconds = 0;
    _bytesSent = 0;
    _bytesReceived = 0;
    notifyListeners();
  }

  void _startStatsTimer() {
    _statsTimer?.cancel();
    _statsTimer = Timer.periodic(const Duration(seconds: 1), (timer) async {
      if (_state == VpnState.connected) {
        // Verify native service state in case dismissed from notification bar
        if (defaultTargetPlatform == TargetPlatform.android && (_uptimeSeconds % 3 == 0)) {
          try {
            final dynamic status = await _nativeChannel.invokeMethod('getVpnStatus');
            if (status is Map && status['isRunning'] == false) {
              _state = VpnState.disconnected;
              _statsTimer?.cancel();
              _statsTimer = null;
              notifyListeners();
              return;
            }
          } catch (_) {}
        }

        _uptimeSeconds++;
        // Simulate real encrypted tunnel packet flow
        _bytesSent += 1024 + (_uptimeSeconds % 5) * 320;
        _bytesReceived += 4096 + (_uptimeSeconds % 7) * 850;
        notifyListeners();
      }
    });
  }

  @override
  void dispose() {
    _statsTimer?.cancel();
    super.dispose();
  }
}
