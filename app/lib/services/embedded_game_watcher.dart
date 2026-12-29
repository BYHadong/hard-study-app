import 'dart:async';
import 'dart:ffi';
import 'dart:io' show Platform;
import 'dart:isolate';
import 'package:ffi/ffi.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../models/presets.dart';
import 'win32_file_picker.dart';

typedef _MessageBoxWNative = Int32 Function(IntPtr hWnd, Pointer<Utf16> lpText, Pointer<Utf16> lpCaption, Uint32 uType);
typedef _MessageBoxWDart = int Function(int hWnd, Pointer<Utf16> lpText, Pointer<Utf16> lpCaption, int uType);

const int _mbYesNo = 0x00000004;
const int _mbIconWarning = 0x00000030;
const int _mbTopmost = 0x00040000;
const int _mbSetForeground = 0x00010000;
const int _idYes = 6;

class EmbeddedGameWatcher {
  Timer? _timer;
  bool _running = false;
  bool _dialogShowing = false;
  final Set<String> _prevRunningLower = {};
  final Map<String, DateTime> _snoozedUntil = {};

  List<String> Function() getWatchedExes;
  bool Function() isSilentMode;
  Future<void> Function(String exe, String action) onGameEvent;
  Future<bool> Function(String displayName, String exeName)? onShowConfirmAlert;

  EmbeddedGameWatcher({
    required this.getWatchedExes,
    required this.isSilentMode,
    required this.onGameEvent,
    this.onShowConfirmAlert,
  });

  bool get isRunning => _running;

  void start({Duration interval = const Duration(seconds: 3)}) {
    if (_running || kIsWeb || !Platform.isWindows) return;
    _running = true;
    _prevRunningLower
      ..clear()
      ..addAll(listRunningProcessExes().map((e) => e.toLowerCase()));
    _timer = Timer.periodic(interval, (_) => _tick());
  }

  void stop() {
    _running = false;
    _timer?.cancel();
    _timer = null;
  }

  Future<void> _tick() async {
    if (!_running || _dialogShowing) return;
    final currentMap = <String, String>{};
    for (final exe in listRunningProcessExes()) {
      currentMap[exe.toLowerCase()] = exe;
    }

    final watchedLower = getWatchedExes().map((e) => e.trim().toLowerCase()).where((e) => e.isNotEmpty).toSet();
    final now = DateTime.now();

    for (final entry in currentMap.entries) {
      final lower = entry.key;
      if (!watchedLower.contains(lower)) continue;
      if (_prevRunningLower.contains(lower)) continue;
      if (isSilentMode()) continue;
      final snooze = _snoozedUntil[lower];
      if (snooze != null && snooze.isAfter(now)) continue;

      _dialogShowing = true;
      _snoozedUntil[lower] = now.add(const Duration(minutes: 5));
      final exeName = entry.value;
      final display = gameDisplayName(exeName) ?? exeName;
      try {
        final clickedYes = onShowConfirmAlert != null
            ? await onShowConfirmAlert!(display, exeName)
            : await _showConfirmDialog(display, exeName);
        await onGameEvent(exeName, clickedYes ? 'cancelled' : 'proceeded');
      } finally {
        _dialogShowing = false;
      }
      break;
    }

    _prevRunningLower
      ..clear()
      ..addAll(currentMap.keys);
  }

  static Future<bool> _showConfirmDialog(String display, String exeName) async {
    final text = '[$display ($exeName)] 실행이 감지되었습니다!\n\n'
        '강제 종료는 하지 않지만, 게임 전에 퀴즈 1세트만 먼저 풀어볼까요?\n\n'
        '예(Y): 학습으로 돌아가기 (방어 성공)\n'
        '아니오(N): 그냥 게임 진행하기 (통계 기록)';
    return Isolate.run(() {
      try {
        final user32 = DynamicLibrary.open('user32.dll');
        final msgBox = user32.lookupFunction<_MessageBoxWNative, _MessageBoxWDart>('MessageBoxW');
        final textPtr = text.toNativeUtf16();
        final captionPtr = 'Hard Study App — 게임 확인 알림'.toNativeUtf16();
        try {
          final rc = msgBox(0, textPtr, captionPtr, _mbYesNo | _mbIconWarning | _mbTopmost | _mbSetForeground);
          return rc == _idYes;
        } finally {
          calloc.free(textPtr);
          calloc.free(captionPtr);
        }
      } catch (_) {
        return false;
      }
    });
  }
}
