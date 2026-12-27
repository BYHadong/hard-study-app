import 'dart:ffi';
import 'dart:io' show Directory, File, Platform, Process;
import 'package:ffi/ffi.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

class ScannedGame {
  final String exe;
  final String label;
  final String source; // 'installed' | 'running'
  final String? path;

  const ScannedGame({
    required this.exe,
    required this.label,
    required this.source,
    this.path,
  });
}

// Win32 Toolhelp32 snapshot FFI for zero-console running process listing
const int _th32csSnapProcess = 0x00000002;
const int _invalidHandleValue = -1;

final class _ProcessEntry32W extends Struct {
  @Uint32()
  external int dwSize;
  @Uint32()
  external int cntUsage;
  @Uint32()
  external int th32ProcessID;
  @IntPtr()
  external int th32DefaultHeapID;
  @Uint32()
  external int th32ModuleID;
  @Uint32()
  external int cntThreads;
  @Uint32()
  external int th32ParentProcessID;
  @Int32()
  external int pcPriClassBase;
  @Uint32()
  external int dwFlags;
  @Array(260)
  external Array<Uint16> szExeFile;
}

typedef _CreateToolhelp32SnapshotNative = IntPtr Function(Uint32 dwFlags, Uint32 th32ProcessID);
typedef _CreateToolhelp32SnapshotDart = int Function(int dwFlags, int th32ProcessID);
typedef _Process32FirstWNative = Int32 Function(IntPtr hSnapshot, Pointer<_ProcessEntry32W> lppe);
typedef _Process32FirstWDart = int Function(int hSnapshot, Pointer<_ProcessEntry32W> lppe);
typedef _Process32NextWNative = Int32 Function(IntPtr hSnapshot, Pointer<_ProcessEntry32W> lppe);
typedef _Process32NextWDart = int Function(int hSnapshot, Pointer<_ProcessEntry32W> lppe);
typedef _CloseHandleNative = Int32 Function(IntPtr hObject);
typedef _CloseHandleDart = int Function(int hObject);

bool _isWindowsDesktop() => !kIsWeb && Platform.isWindows;

/// Lists currently running process `.exe` names on Windows via Win32 Toolhelp32 API.
/// Zero console windows spawned. Returns empty set on non-Windows platforms.
Set<String> listRunningProcessExes() {
  if (!_isWindowsDesktop()) return {};
  final result = <String>{};
  try {
    final kernel32 = DynamicLibrary.open('kernel32.dll');
    final createSnap = kernel32.lookupFunction<_CreateToolhelp32SnapshotNative, _CreateToolhelp32SnapshotDart>(
      'CreateToolhelp32Snapshot',
    );
    final firstW = kernel32.lookupFunction<_Process32FirstWNative, _Process32FirstWDart>('Process32FirstW');
    final nextW = kernel32.lookupFunction<_Process32NextWNative, _Process32NextWDart>('Process32NextW');
    final closeHandle = kernel32.lookupFunction<_CloseHandleNative, _CloseHandleDart>('CloseHandle');

    final snap = createSnap(_th32csSnapProcess, 0);
    if (snap == _invalidHandleValue || snap == 0) return result;
    final entry = calloc<_ProcessEntry32W>();
    try {
      entry.ref.dwSize = sizeOf<_ProcessEntry32W>();
      if (firstW(snap, entry) != 0) {
        do {
          final chars = <int>[];
          for (var i = 0; i < 260; i++) {
            final c = entry.ref.szExeFile[i];
            if (c == 0) break;
            chars.add(c);
          }
          if (chars.isNotEmpty) {
            result.add(String.fromCharCodes(chars));
          }
        } while (nextW(snap, entry) != 0);
      }
    } finally {
      calloc.free(entry);
      closeHandle(snap);
    }
  } catch (_) {}
  return result;
}

/// Opens a native Windows file picker (`OpenFileDialog`) via hidden-console STA PowerShell.
/// Returns the selected `.exe` full path, or `null` if cancelled or non-Windows.
Future<String?> pickWindowsExeFile() async {
  if (!_isWindowsDesktop()) return null;
  const script = r'''
Add-Type -AssemblyName System.Windows.Forms
$dlg = New-Object System.Windows.Forms.OpenFileDialog
$dlg.Title = '감시할 게임 실행 파일(.exe) 선택'
$dlg.Filter = 'Executable Files (*.exe)|*.exe|All Files (*.*)|*.*'
$dlg.Multiselect = $false
$res = $dlg.ShowDialog()
if ($res -eq [System.Windows.Forms.DialogResult]::OK) {
  [Console]::Out.Write($dlg.FileName)
}
''';
  try {
    final result = await Process.run(
      'powershell.exe',
      ['-NoProfile', '-STA', '-NonInteractive', '-WindowStyle', 'Hidden', '-Command', script],
      runInShell: false,
    );
    if (result.exitCode != 0) return null;
    final path = result.stdout.toString().trim();
    return path.isEmpty ? null : path;
  } catch (_) {
    return null;
  }
}

bool _isIgnoredExeName(String exeName) {
  final lower = exeName.toLowerCase();
  if (!lower.endsWith('.exe')) return true;
  const skipFragments = [
    'unins',
    'uninstall',
    'crash',
    'reporter',
    'handler',
    'vc_redist',
    'vcredist',
    'dxsetup',
    'setup',
    'update',
    'updater',
    'helper',
    'cefprocess',
    'webhelper',
    'easyanticheat',
    'battleye',
    'unitycrash',
    'dotnet',
    'redist',
    'installer',
    'ueprereq',
    'bootstrap',
    'patcher',
  ];
  for (final frag in skipFragments) {
    if (lower.contains(frag)) return true;
  }
  return false;
}

const Set<String> _systemExeIgnore = {
  'svchost.exe',
  'explorer.exe',
  'dwm.exe',
  'csrss.exe',
  'wininit.exe',
  'winlogon.exe',
  'lsass.exe',
  'services.exe',
  'smss.exe',
  'registry',
  'system',
  'system idle process',
  'taskhostw.exe',
  'sihost.exe',
  'ctfmon.exe',
  'conhost.exe',
  'runtimebroker.exe',
  'searchhost.exe',
  'startmenuexperiencehost.exe',
  'shellhost.exe',
  'applicationframehost.exe',
  'textinputhost.exe',
  'securityhealthservice.exe',
  'msmpeng.exe',
  'nissrv.exe',
  'chrome.exe',
  'msedge.exe',
  'firefox.exe',
  'code.exe',
  'powershell.exe',
  'pwsh.exe',
  'cmd.exe',
  'windowsterminal.exe',
  'python.exe',
  'pythonw.exe',
  'hard_study_app.exe',
  'flutter.exe',
  'dart.exe',
  'ollama.exe',
  'ollama app.exe',
  'audiodg.exe',
  'fontdrvhost.exe',
  'spoolsv.exe',
  'wudfhost.exe',
  'dllhost.exe',
  'searchindexer.exe',
  'shellexperiencehost.exe',
  'widgets.exe',
  'widgetservice.exe',
  'smartscreen.exe',
  'nvidia share.exe',
  'nvcontainer.exe',
  'nvdisplay.container.exe',
  'wmiprvse.exe',
};

/// Scans common Windows game libraries across C:\..F:\ plus currently running user executables.
Future<List<ScannedGame>> scanInstalledAndRunningGames() async {
  if (!_isWindowsDesktop()) return const [];
  final found = <String, ScannedGame>{};

  // 1. Installed game folders across C..F drives
  const drives = ['C', 'D', 'E', 'F'];
  const relRoots = [
    r'Program Files (x86)\Steam\steamapps\common',
    r'Program Files\Steam\steamapps\common',
    r'Steam\steamapps\common',
    r'SteamLibrary\steamapps\common',
    r'Riot Games',
    r'Nexon',
    r'Smilegate',
    r'Program Files\Epic Games',
  ];

  for (final d in drives) {
    for (final rel in relRoots) {
      final rootDir = Directory('$d:\\$rel');
      if (!await rootDir.exists()) continue;
      try {
        await for (final gameDir in rootDir.list(followLinks: false)) {
          if (gameDir is! Directory) continue;
          final gameTitle = gameDir.path.split(RegExp(r'[\\/]')).last;
          await _collectTopLevelExes(gameDir, gameTitle, found, maxDepth: 2, depth: 0);
        }
      } catch (_) {}
    }
  }

  // 2. Currently running non-system processes
  for (final exe in listRunningProcessExes()) {
    final lower = exe.toLowerCase();
    if (_systemExeIgnore.contains(lower) || _isIgnoredExeName(lower)) continue;
    found.putIfAbsent(
      lower,
      () => ScannedGame(exe: exe, label: '실행 중 프로세스', source: 'running'),
    );
  }

  final list = found.values.toList()
    ..sort((a, b) {
      if (a.source != b.source) return a.source == 'running' ? -1 : 1;
      return a.exe.toLowerCase().compareTo(b.exe.toLowerCase());
    });
  return list;
}

Future<void> _collectTopLevelExes(
  Directory dir,
  String gameTitle,
  Map<String, ScannedGame> out, {
  required int maxDepth,
  required int depth,
}) async {
  if (depth > maxDepth) return;
  try {
    await for (final entity in dir.list(followLinks: false)) {
      if (entity is File) {
        final name = entity.path.split(RegExp(r'[\\/]')).last;
        final lower = name.toLowerCase();
        if (_isIgnoredExeName(lower)) continue;
        out.putIfAbsent(
          lower,
          () => ScannedGame(
            exe: name,
            label: gameTitle,
            source: 'installed',
            path: entity.path,
          ),
        );
      } else if (entity is Directory && depth < maxDepth) {
        final subName = entity.path.split(RegExp(r'[\\/]')).last.toLowerCase();
        if (subName == 'redist' ||
            subName == '_commonredist' ||
            subName == 'engine' ||
            subName == 'easyanticheat' ||
            subName == 'battleye' ||
            subName == 'crashreport' ||
            subName == 'logs') {
          continue;
        }
        await _collectTopLevelExes(entity, gameTitle, out, maxDepth: maxDepth, depth: depth + 1);
      }
    }
  } catch (_) {}
}

/// Checks if a given `.exe` exists anywhere in the scanned set (case-insensitive).
Set<String> extractExeNamesLower(Iterable<ScannedGame> scanned) =>
    scanned.map((g) => g.exe.toLowerCase()).toSet();

/// Opens an external URL in the default Windows browser.
Future<void> openExternalUrlWindows(String url) async {
  if (!_isWindowsDesktop()) return;
  try {
    await Process.run('cmd.exe', ['/c', 'start', '', url], runInShell: false);
  } catch (_) {}
}
