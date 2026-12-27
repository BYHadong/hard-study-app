import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';

class AndroidGateStatus {
  final bool supported;
  final String? currentSsid;
  final bool hasUsageStatsPermission;
  final bool hasOverlayPermission;
  final bool watcherRunning;
  final String? pendingGatePackage;

  const AndroidGateStatus({
    required this.supported,
    this.currentSsid,
    this.hasUsageStatsPermission = false,
    this.hasOverlayPermission = false,
    this.watcherRunning = false,
    this.pendingGatePackage,
  });

  factory AndroidGateStatus.unsupported() => const AndroidGateStatus(supported: false);
}

class AndroidGateBridge {
  static const MethodChannel _channel = MethodChannel('com.hardstudy/gate');

  bool get isSupportedPlatform {
    if (kIsWeb) return false;
    try {
      return Platform.isAndroid;
    } catch (_) {
      return false;
    }
  }

  Future<AndroidGateStatus> getStatus() async {
    if (!isSupportedPlatform) return AndroidGateStatus.unsupported();
    try {
      final ssid = await getCurrentWifiSsid();
      final usage = await hasUsageStatsPermission();
      final overlay = await hasOverlayPermission();
      final running = await _invokeBool('isWatcherRunning');
      final pendingPkg = await _channel.invokeMethod<String>('consumePendingGatePackage');
      return AndroidGateStatus(
        supported: true,
        currentSsid: ssid,
        hasUsageStatsPermission: usage,
        hasOverlayPermission: overlay,
        watcherRunning: running,
        pendingGatePackage: pendingPkg,
      );
    } on PlatformException {
      return AndroidGateStatus.unsupported();
    } on MissingPluginException {
      return AndroidGateStatus.unsupported();
    }
  }

  Future<String?> getCurrentWifiSsid() async {
    if (!isSupportedPlatform) return null;
    try {
      return await _channel.invokeMethod<String>('getCurrentWifiSsid');
    } catch (_) {
      return null;
    }
  }

  Future<bool> hasUsageStatsPermission() async => _invokeBool('hasUsageStatsPermission');
  Future<bool> hasOverlayPermission() async => _invokeBool('hasOverlayPermission');

  Future<void> openUsageStatsSettings() async {
    if (!isSupportedPlatform) return;
    try {
      await _channel.invokeMethod<void>('openUsageStatsSettings');
    } catch (_) {}
  }

  Future<void> openOverlaySettings() async {
    if (!isSupportedPlatform) return;
    try {
      await _channel.invokeMethod<void>('openOverlaySettings');
    } catch (_) {}
  }

  Future<bool> startWatcher({
    required String homeWifiSsid,
    required List<String> blockedPackages,
  }) async {
    if (!isSupportedPlatform) return false;
    try {
      final ok = await _channel.invokeMethod<bool>('startWatcher', {
        'home_wifi_ssid': homeWifiSsid,
        'blocked_packages': blockedPackages,
      });
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> stopWatcher() async => _invokeBool('stopWatcher');

  Future<void> clearGateCooldown(String packageName, {int minutes = 15}) async {
    if (!isSupportedPlatform) return;
    try {
      await _channel.invokeMethod<void>('grantTempUnlock', {
        'package_name': packageName,
        'minutes': minutes,
      });
    } catch (_) {}
  }

  Future<bool> _invokeBool(String method) async {
    if (!isSupportedPlatform) return false;
    try {
      return await _channel.invokeMethod<bool>(method) ?? false;
    } catch (_) {
      return false;
    }
  }
}
