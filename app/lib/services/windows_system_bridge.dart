import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';

class WindowsSystemStatus {
  final bool supported;
  final bool startupRegistered;
  final bool startupLocked;
  final String startupCommand;
  final bool trayActive;
  final bool startedInBackground;
  final bool closeToTray;

  const WindowsSystemStatus({
    this.supported = false,
    this.startupRegistered = false,
    this.startupLocked = true,
    this.startupCommand = '',
    this.trayActive = false,
    this.startedInBackground = false,
    this.closeToTray = true,
  });

  factory WindowsSystemStatus.fromMap(Map<dynamic, dynamic> map) => WindowsSystemStatus(
        supported: map['supported'] as bool? ?? false,
        startupRegistered: map['startup_registered'] as bool? ?? false,
        startupLocked: map['startup_locked'] as bool? ?? true,
        startupCommand: map['startup_command'] as String? ?? '',
        trayActive: map['tray_active'] as bool? ?? false,
        startedInBackground: map['started_in_background'] as bool? ?? false,
        closeToTray: map['close_to_tray'] as bool? ?? true,
      );

  factory WindowsSystemStatus.unsupported() => const WindowsSystemStatus(
        supported: false,
        startupRegistered: false,
        startupLocked: true,
        startupCommand: '',
        trayActive: false,
        startedInBackground: false,
        closeToTray: false,
      );
}

class WindowsSystemBridge {
  static const MethodChannel _channel = MethodChannel('hard_study/windows_system');

  final Future<WindowsSystemStatus> Function()? onGetStatus;
  final Future<bool> Function()? onHideToTray;
  final Future<bool> Function()? onShowFromTray;
  final Future<bool> Function(String tooltip)? onUpdateTooltip;
  final Future<String?> Function({
    required String displayName,
    required String exeName,
    required int todaySolved,
    required int todaySkipped,
    required int defendedCount,
    required int todayProceeded,
    required String nudgeMessage,
    required bool isPreview,
  })? onShowGameAlert;
  final Future<({bool ok, int durationMs, int errorCode})> Function(String path)? onPlayAudioFile;
  final Future<bool> Function()? onStopAudioFile;

  const WindowsSystemBridge({
    this.onGetStatus,
    this.onHideToTray,
    this.onShowFromTray,
    this.onUpdateTooltip,
    this.onShowGameAlert,
    this.onPlayAudioFile,
    this.onStopAudioFile,
  });

  bool get _isWindows => !kIsWeb && Platform.isWindows;

  Future<WindowsSystemStatus> getSystemStatus() async {
    if (onGetStatus != null) return onGetStatus!();
    if (!_isWindows) return WindowsSystemStatus.unsupported();
    try {
      final res = await _channel.invokeMapMethod<dynamic, dynamic>('getSystemStatus');
      if (res != null) return WindowsSystemStatus.fromMap(res);
    } catch (_) {}
    return WindowsSystemStatus.unsupported();
  }

  Future<WindowsSystemStatus> ensureStartupRegistered() async {
    if (onGetStatus != null) return onGetStatus!();
    if (!_isWindows) return WindowsSystemStatus.unsupported();
    try {
      final res = await _channel.invokeMapMethod<dynamic, dynamic>('ensureStartupRegistered');
      if (res != null) return WindowsSystemStatus.fromMap(res);
    } catch (_) {}
    return WindowsSystemStatus.unsupported();
  }

  Future<bool> hideToTray() async {
    if (onHideToTray != null) return onHideToTray!();
    if (!_isWindows) return false;
    try {
      return await _channel.invokeMethod<bool>('hideToTray') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> showFromTray() async {
    if (onShowFromTray != null) return onShowFromTray!();
    if (!_isWindows) return false;
    try {
      return await _channel.invokeMethod<bool>('showFromTray') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> updateTrayTooltip(String tooltip) async {
    if (onUpdateTooltip != null) return onUpdateTooltip!(tooltip);
    if (!_isWindows) return false;
    try {
      return await _channel.invokeMethod<bool>('updateTrayTooltip', {'tooltip': tooltip}) ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<String?> showGameAlert({
    required String displayName,
    required String exeName,
    int todaySolved = 0,
    int todaySkipped = 0,
    int defendedCount = 0,
    int todayProceeded = 0,
    String nudgeMessage = '',
    bool isPreview = false,
  }) async {
    if (onShowGameAlert != null) {
      return onShowGameAlert!(
        displayName: displayName,
        exeName: exeName,
        todaySolved: todaySolved,
        todaySkipped: todaySkipped,
        defendedCount: defendedCount,
        todayProceeded: todayProceeded,
        nudgeMessage: nudgeMessage,
        isPreview: isPreview,
      );
    }
    if (!_isWindows) return null;
    try {
      return await _channel.invokeMethod<String>('showGameAlert', {
        'display_name': displayName,
        'exe_name': exeName,
        'today_solved': todaySolved,
        'today_skipped': todaySkipped,
        'defended_count': defendedCount,
        'today_proceeded': todayProceeded,
        'nudge_message': nudgeMessage,
        'is_preview': isPreview,
      });
    } catch (_) {
      return null;
    }
  }

  Future<({bool ok, int durationMs, int errorCode})> playAudioFile(String path) async {
    if (onPlayAudioFile != null) return onPlayAudioFile!(path);
    if (!_isWindows) return (ok: false, durationMs: 0, errorCode: -1);
    try {
      final res = await _channel.invokeMapMethod<dynamic, dynamic>('playAudioFile', {'path': path});
      if (res != null) {
        return (
          ok: res['ok'] as bool? ?? false,
          durationMs: (res['duration_ms'] as num?)?.toInt() ?? 0,
          errorCode: (res['error_code'] as num?)?.toInt() ?? 0,
        );
      }
    } catch (_) {}
    return (ok: false, durationMs: 0, errorCode: -1);
  }

  Future<bool> stopAudioFile() async {
    if (onStopAudioFile != null) return onStopAudioFile!();
    if (!_isWindows) return false;
    try {
      return await _channel.invokeMethod<bool>('stopAudioFile') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<Map<String, dynamic>> getAudioPlaybackStatus() async {
    if (!_isWindows) return const {'playing': false, 'mode': 'unsupported'};
    try {
      final res = await _channel.invokeMapMethod<dynamic, dynamic>('getAudioPlaybackStatus');
      if (res != null) {
        return {
          'playing': res['playing'] as bool? ?? false,
          'mode': res['mode'] as String? ?? 'stopped',
        };
      }
    } catch (_) {}
    return const {'playing': false, 'mode': 'error'};
  }

  Future<int> getNativeMicDeviceCount() async {
    if (!_isWindows) return 0;
    try {
      return await _channel.invokeMethod<int>('getNativeMicDeviceCount') ?? 0;
    } catch (_) {
      return 0;
    }
  }

  Future<bool> openMicPrivacySettings() async {
    if (!_isWindows) return false;
    try {
      return await _channel.invokeMethod<bool>('openMicPrivacySettings') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<Map<String, dynamic>> startNativeMicRecording({
    required String outputPath,
    int maxSeconds = 15,
    double silenceTimeoutSec = 2.0,
    double noSpeechTimeoutSec = 6.0,
  }) async {
    if (!_isWindows) return const {'ok': false, 'error_code': -1, 'device_count': 0};
    try {
      final res = await _channel.invokeMapMethod<dynamic, dynamic>('startNativeMicRecording', {
        'output_path': outputPath,
        'max_seconds': maxSeconds,
        'silence_timeout_sec': silenceTimeoutSec,
        'no_speech_timeout_sec': noSpeechTimeoutSec,
      });
      if (res != null) {
        return {
          'ok': res['ok'] as bool? ?? false,
          'error_code': (res['error_code'] as num?)?.toInt() ?? 0,
          'device_count': (res['device_count'] as num?)?.toInt() ?? 0,
        };
      }
    } catch (_) {}
    return const {'ok': false, 'error_code': -1, 'device_count': 0};
  }

  Future<Map<String, dynamic>> pollNativeMicRecording() async {
    if (!_isWindows) return const {'recording': false, 'completed': false};
    try {
      final res = await _channel.invokeMapMethod<dynamic, dynamic>('pollNativeMicRecording');
      if (res != null) return Map<String, dynamic>.from(res);
    } catch (_) {}
    return const {'recording': false, 'completed': false};
  }

  Future<Map<String, dynamic>> stopNativeMicRecording() async {
    if (!_isWindows) return const {'recording': false, 'completed': false};
    try {
      final res = await _channel.invokeMapMethod<dynamic, dynamic>('stopNativeMicRecording');
      if (res != null) return Map<String, dynamic>.from(res);
    } catch (_) {}
    return const {'recording': false, 'completed': false};
  }
}
