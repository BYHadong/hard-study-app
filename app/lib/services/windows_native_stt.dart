import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart' show ValueListenable, ValueNotifier, kIsWeb;
import 'text_normalizer.dart';

class WindowsNativeWhisperStt {
  WindowsNativeWhisperStt._();
  static final WindowsNativeWhisperStt instance = WindowsNativeWhisperStt._();

  static const String _modelFilename = 'ggml-base-q5_1.bin';
  static const int _minModelBytes = 50000000;
  static const String _modelDownloadUrl =
      'https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-base-q5_1.bin';

  final ValueNotifier<double?> _downloadProgress = ValueNotifier<double?>(null);
  ValueListenable<double?> get downloadProgress => _downloadProgress;

  Future<bool>? _inflightDownload;

  static Directory _localAppDir() {
    final base = Platform.environment['LOCALAPPDATA'] ?? Directory.systemTemp.path;
    return Directory('$base${Platform.pathSeparator}HardStudyApp${Platform.pathSeparator}whisper');
  }

  static File modelFile() {
    return File('${_localAppDir().path}${Platform.pathSeparator}$_modelFilename');
  }

  static Future<File?> findWhisperCli() async {
    if (kIsWeb || !Platform.isWindows) return null;
    final exeDir = File(Platform.resolvedExecutable).parent.path;
    final candidates = [
      '$exeDir${Platform.pathSeparator}whisper${Platform.pathSeparator}whisper-cli.exe',
      r'd:\project\hard_study_working\app\windows\.tools\whisper\whisper-cli.exe',
      '${_localAppDir().path}${Platform.pathSeparator}bin${Platform.pathSeparator}whisper-cli.exe',
    ];
    for (final p in candidates) {
      final f = File(p);
      if (await f.exists()) return f;
    }
    return null;
  }

  Future<bool> isModelReady() async {
    if (kIsWeb || !Platform.isWindows) return false;
    final f = modelFile();
    return await f.exists() && await f.length() >= _minModelBytes;
  }

  Future<bool> isReady() async {
    final cli = await findWhisperCli();
    if (cli == null) return false;
    return isModelReady();
  }

  Future<void> warmupInBackground() async {
    if (kIsWeb || !Platform.isWindows) return;
    final cli = await findWhisperCli();
    if (cli == null) return;
    if (await isModelReady()) return;
    unawaited(ensureModelDownloaded());
  }

  Future<bool> ensureModelDownloaded() async {
    if (kIsWeb || !Platform.isWindows) return false;
    if (await isModelReady()) return true;
    final existing = _inflightDownload;
    if (existing != null) return existing;

    final future = _downloadModel();
    _inflightDownload = future;
    try {
      return await future;
    } finally {
      _inflightDownload = null;
    }
  }

  Future<bool> _downloadModel() async {
    HttpClient? client;
    try {
      final dir = _localAppDir();
      if (!await dir.exists()) await dir.create(recursive: true);
      final target = modelFile();
      final part = File('${target.path}.part');
      if (await part.exists()) await part.delete();

      _downloadProgress.value = 0.0;
      client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
      final req = await client.getUrl(Uri.parse(_modelDownloadUrl));
      req.followRedirects = true;
      req.maxRedirects = 8;
      final resp = await req.close().timeout(const Duration(seconds: 30));
      if (resp.statusCode != 200) {
        return false;
      }

      final total = resp.contentLength > 0 ? resp.contentLength : 59700000;
      var received = 0;
      final sink = part.openWrite();
      await for (final chunk in resp) {
        sink.add(chunk);
        received += chunk.length;
        _downloadProgress.value = (received / total).clamp(0.0, 0.99);
      }
      await sink.flush();
      await sink.close();

      if (await part.length() < _minModelBytes) {
        await part.delete();
        return false;
      }
      if (await target.exists()) await target.delete();
      await part.rename(target.path);
      _downloadProgress.value = 1.0;
      return true;
    } catch (_) {
      return false;
    } finally {
      client?.close(force: true);
      _downloadProgress.value = null;
    }
  }

  /// Removes Whisper CLI noise artifacts (`[BLANK_AUDIO]`, `[MUSIC]`, `(music)`, `[침묵]`, etc.).
  static String stripWhisperArtifacts(String raw) {
    var s = raw
        .replaceAll(RegExp(r'\[(?:BLANK_AUDIO|MUSIC|NOISE|SILENCE|APPLAUSE|LAUGHTER|침묵|무음|음악|박수|[^\]]{1,24})\]', caseSensitive: false), ' ')
        .replaceAll(RegExp(r'\((?:music|silence|noise|applause|laughter|침묵|무음|음악|[^)]{1,24})\)', caseSensitive: false), ' ')
        .replaceAll(RegExp(r'[♪♫]+'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return s;
  }

  Future<String?> transcribeWavFile(
    String wavPath, {
    required String lang,
  }) async {
    if (kIsWeb || !Platform.isWindows) return null;
    final wav = File(wavPath);
    if (!await wav.exists() || await wav.length() < 100) return null;

    final cli = await findWhisperCli();
    if (cli == null) return null;

    final modelReady = await ensureModelDownloaded();
    if (!modelReady) return null;

    final isJa = lang.toLowerCase().startsWith('ja');
    final langCode = isJa ? 'ja' : 'en';
    final prompt = isJa
        ? '日本語の会話です。句読点を自然に入れてください。'
        : 'English speaking practice sentence.';

    try {
      final result = await Process.run(
        cli.path,
        [
          '-m',
          modelFile().path,
          '-f',
          wavPath,
          '-l',
          langCode,
          '-nt',
          '-np',
          '-t',
          '4',
          '--prompt',
          prompt,
        ],
        workingDirectory: cli.parent.path,
        stdoutEncoding: utf8,
        stderrEncoding: utf8,
      ).timeout(const Duration(seconds: 25));

      if (result.exitCode != 0) return null;
      final stripped = stripWhisperArtifacts(result.stdout.toString());
      return TextNormalizer.sanitizeTranscriptForLanguage(stripped, lang);
    } catch (_) {
      return null;
    }
  }
}
