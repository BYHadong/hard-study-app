import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show rootBundle;

const String _kTrustedClientToken = '6A5AA1D4EAFF4E9FB37E23D68491D6F4';
const double _kWinEpoch = 11644473600.0;
const double _kSToNs = 1e9;
const int _kU32 = 0xFFFFFFFF;

const List<int> _kSha256Initial = [
  0x6A09E667, 0xBB67AE85, 0x3C6EF372, 0xA54FF53A,
  0x510E527F, 0x9B05688C, 0x1F83D9AB, 0x5BE0CD19,
];

const List<int> _kSha256State = [
  0xFD9FBEA2, 0x91243CE7, 0xBE499094, 0xCD2E1E0A,
  0x6C006F49, 0x04BD35AB, 0xFEB0A7E4, 0x03EFFBD2,
];

const List<int> _kSha256Schedule = [
  0xEB24BF9E, 0x1558691F, 0xA0C09EE2, 0x0CFA32BA,
  0xA622EE8C, 0xD1DD9491, 0xC0DD25A0, 0xF9E70AB6,
  0xF0C31573, 0x7058CE4E, 0x7188E606, 0x00E5AB33,
  0xD258B060, 0x72766564,
];

const List<int> _kSha256RoundConstants = [
  0x428A2F98, 0x71374491, 0xB5C0FBCF, 0xE9B5DBA5,
  0x3956C25B, 0x59F111F1, 0x923F82A4, 0xAB1C5ED5,
  0xD807AA98, 0x12835B01, 0x243185BE, 0x550C7DC3,
  0x72BE5D74, 0x80DEB1FE, 0x9BDC06A7, 0xC19BF174,
  0xE49B69C1, 0xEFBE4786, 0x0FC19DC6, 0x240CA1CC,
  0x2DE92C6F, 0x4A7484AA, 0x5CB0A9DC, 0x76F988DA,
  0x983E5152, 0xA831C66D, 0xB00327C8, 0xBF597FC7,
  0xC6E00BF3, 0xD5A79147, 0x06CA6351, 0x14292967,
  0x27B70A85, 0x2E1B2138, 0x4D2C6DFC, 0x53380D13,
  0x650A7354, 0x766A0ABB, 0x81C2C92E, 0x92722C85,
  0xA2BFE8A1, 0xA81A664B, 0xC24B8B70, 0xC76C51A3,
  0xD192E819, 0xD6990624, 0xF40E3585, 0x106AA070,
  0x19A4C116, 0x1E376C08, 0x2748774C, 0x34B0BCB5,
  0x391C0CB3, 0x4ED8AA4A, 0x5B9CCA4F, 0x682E6FF3,
  0x748F82EE, 0x78A5636F, 0x84C87814, 0x8CC70208,
  0x90BEFFFA, 0xA4506CEB, 0xBEF9A3F7, 0xC67178F2,
];

const int _kSha256Adjustment = 0xC9DC06A7;
const int _kSha256Sigma0Adjustment = 0x059C0B80;
const int _kSha256Sigma1Adjustment = 0x000B92C0;

const List<List<int>> _kCs64Coefficients = [
  [0xE82E91B1, 0xB32700D0],
  [0x44DE24C6, 0x88DFF51D],
  [0x3BEB65BC, 0x29514038],
  [0xC89C5933, 0xB328CBDF],
  [0x8D1EC211, 0xD405B4D5],
  [0x314EF5D5, 0x26E55F3C],
  [0xE92491B1, 0x607801C6],
  [0xF0A5B9D5, 0x82B2C1FB],
  [0x06064CF3, 0xFA51A3DA],
  [0xDA79FA60, 0x207CC464],
  [0xBED20560, 0x3C3C74F3],
  [0x89F9C9F8, 0xD2D14B61],
  [0x35FA38C6, 0xBB04A2C1],
  [0xCB49E3C6, 0xC5626167],
];

const int _kCs64Factor = 0x82893933;
const int _kCs64Adjustment0 = 0xF2F90B1A;
const int _kCs64Adjustment1 = 0x0B1A0000;

int _rotr32(int value, int shift) {
  final v = value & _kU32;
  return ((v >>> shift) | (v << (32 - shift))) & _kU32;
}

int _rol16(int value) {
  final v = value & _kU32;
  return ((v << 16) | (v >>> 16)) & _kU32;
}

int _sigma0(int value) {
  final v = value & _kU32;
  return (_rotr32(v, 7) ^ _rotr32(v, 18) ^ (v >>> 3)) & _kU32;
}

int _sigma1(int value) {
  final v = value & _kU32;
  return (_rotr32(v, 17) ^ _rotr32(v, 19) ^ (v >>> 10)) & _kU32;
}

int _bigSigma0(int value) {
  final v = value & _kU32;
  return (_rotr32(v, 2) ^ _rotr32(v, 13) ^ _rotr32(v, 22)) & _kU32;
}

int _bigSigma1(int value) {
  final v = value & _kU32;
  return (_rotr32(v, 6) ^ _rotr32(v, 11) ^ _rotr32(v, 25)) & _kU32;
}

void _expandSha256Schedule(List<int> words, [int firstWord = 16]) {
  for (var i = firstWord; i < 64; i++) {
    final x = words[i - 2];
    final y = words[i - 15];
    final val = (_sigma1(x) + words[i - 7] + _sigma0(y) + words[i - 16]) & _kU32;
    if (i < words.length) {
      words[i] = val;
    } else {
      words.add(val);
    }
  }
}

List<int> _sha256Rounds(List<int> state, List<int> words, [int firstRound = 0]) {
  var a = state[0], b = state[1], c = state[2], d = state[3];
  var e = state[4], f = state[5], g = state[6], h = state[7];

  for (var i = firstRound; i < 64; i++) {
    final k = (firstRound == 14 && i == 14) ? _kSha256Adjustment : _kSha256RoundConstants[i];
    final ch = (g ^ (e & (f ^ g))) & _kU32;
    final maj = ((a & b) | (c & (a | b))) & _kU32;
    final t1 = (h + _bigSigma1(e) + ch + k + words[i]) & _kU32;
    final t2 = (_bigSigma0(a) + maj) & _kU32;
    h = g;
    g = f;
    f = e;
    e = (d + t1) & _kU32;
    d = c;
    c = b;
    b = a;
    a = (t1 + t2) & _kU32;
  }
  return [a, b, c, d, e, f, g, h];
}

List<int> _sha256Init(List<int> salt7) {
  final words = List<int>.filled(14, 0, growable: true);
  words.add(((salt7[0] << 16) | (salt7[1] << 8) | salt7[2]) & _kU32);
  words.add(((salt7[3] << 24) | (salt7[4] << 16) | (salt7[5] << 8) | salt7[6]) & _kU32);

  for (var i = 16; i < 30; i++) {
    var value = _kSha256Schedule[i - 16];
    if (i - 2 >= 14) {
      final s1 = _sigma1(words[i - 2]);
      value += (i == 16) ? (s1 ^ _kSha256Sigma1Adjustment) : s1;
    }
    if (i - 7 >= 14) {
      value += words[i - 7];
    }
    if (i - 15 >= 14) {
      final s0 = _sigma0(words[i - 15]);
      value += (i == 29) ? (s0 ^ _kSha256Sigma0Adjustment) : s0;
    }
    words.add(value & _kU32);
  }
  words.add(
    (_sigma1(words[28]) +
            words[23] +
            _sigma0(words[15]) +
            words[14] +
            _kSha256Adjustment -
            _kSha256RoundConstants[14]) &
        _kU32,
  );
  _expandSha256Schedule(words, 31);
  final working = _sha256Rounds(_kSha256State, words, 14);
  return List<int>.generate(8, (i) => (_kSha256Initial[i] + working[i]) & _kU32);
}

Uint8List _sha256DigestV2(Uint8List data) {
  final totalLen = 57 + data.length;
  final tail = <int>[...data.sublist(7), 0x80];
  final zeroCount = (55 - totalLen) % 64;
  final padZeros = zeroCount < 0 ? zeroCount + 64 : zeroCount;
  tail.addAll(List<int>.filled(padZeros, 0));

  final bitLen = totalLen * 8;
  final lenBytes = ByteData(8)..setUint64(0, bitLen, Endian.big);
  for (var i = 0; i < 8; i++) {
    tail.add(lenBytes.getUint8(i));
  }

  var state = _sha256Init(data.sublist(0, 7));
  final tailBytes = Uint8List.fromList(tail);
  final bd = ByteData.sublistView(tailBytes);
  for (var offset = 0; offset < tailBytes.length; offset += 64) {
    final words = List<int>.generate(16, (i) => bd.getUint32(offset + i * 4, Endian.big), growable: true);
    _expandSha256Schedule(words);
    final working = _sha256Rounds(state, words);
    state = List<int>.generate(8, (i) => (state[i] + working[i]) & _kU32);
  }

  final out = ByteData(32);
  for (var i = 0; i < 8; i++) {
    out.setUint32(i * 4, state[i], Endian.big);
  }
  return out.buffer.asUint8List();
}

List<int> _wordsLe4Even(Uint8List data) {
  final pad = (-data.length) % 4;
  final paddedLen = data.length + (pad < 0 ? pad + 4 : pad);
  if (paddedLen == 0) return const [];
  final padded = Uint8List(paddedLen)..setRange(0, data.length, data);
  final bd = ByteData.sublistView(padded);
  final words = List<int>.generate(paddedLen ~/ 4, (i) => bd.getUint32(i * 4, Endian.little), growable: true);
  if (words.length.isOdd) words.add(0);
  return words;
}

(int, int) _cs64Digest(Uint8List data, Uint8List digest) {
  final bd = ByteData.sublistView(digest);
  final keyA = (bd.getUint32(0, Endian.little) | 1) & _kU32;
  final keyB = (bd.getUint32(4, Endian.little) | 1) & _kU32;
  final factors = [(keyA * _kCs64Factor) & _kU32, (keyB * _kCs64Factor) & _kU32];

  final terms = <int>[];
  final offsets = <int>[];
  for (var i = 0; i < _kCs64Coefficients.length; i++) {
    terms.add((_kCs64Coefficients[i][0] * factors[i % 2]) & _kU32);
    offsets.add(_kCs64Coefficients[i][1]);
  }

  final prepended = Uint8List(data.length + 1)..setRange(1, data.length + 1, data);
  final words = _wordsLe4Even(prepended);
  for (var i = 0; i < words.length; i++) {
    final w = words[i];
    var term = (w * (i.isEven ? keyA : keyB)) & _kU32;
    var offset = (_rol16(w) * (i.isEven ? 0xEF0569FB : 0xC31713DB)) & _kU32;
    if (i == 0) {
      term = (term + ((_kCs64Adjustment0 * factors[0]) & _kU32)) & _kU32;
      offset = (offset + _kCs64Adjustment1) & _kU32;
    }
    terms.add(term);
    offsets.add(offset);
  }

  var swapAcc = 0;
  var swapLast = 0;
  var state = 0;
  var acc = 0;

  for (var i = 0; i < terms.length; i += 2) {
    final x = terms[i];
    final y = terms[i + 1];

    var t = _rol16((offsets[i] + x) & _kU32);
    var q = (t * 0x76F50F34) & _kU32;
    swapAcc = (swapAcc + ((_rol16(q) * 0xC3EFEA97 + q) & _kU32)) & _kU32;

    t = _rol16((offsets[i + 1] + y) & _kU32);
    q = (t * 0x1881CE3C) & _kU32;
    swapLast = (_rol16(q) * 0x35BD1EC9 + q) & _kU32;
    swapAcc = (swapAcc + swapLast) & _kU32;

    state = (state * keyA + x) & _kU32;
    state = (_rol16(state) * 0xCF98B111) & _kU32;
    state = (_rol16(state) * 0x87085B9F) & _kU32;
    state = (_rol16(state) * 0x12CEB96D) & _kU32;
    state = (_rol16(state) * 0x257E1D83) & _kU32;
    acc = (acc + state) & _kU32;

    t = (state * keyB + y) & _kU32;
    t = (_rol16(t) * 0xA27416F5) & _kU32;
    t = (_rol16(t) * 0xD38396FF) & _kU32;
    state = (_rol16((_rol16(t) * 0x7C932B89) & _kU32) * 0xBFA49F69) & _kU32;
    acc = (acc + state) & _kU32;
  }

  return ((swapLast ^ state) & _kU32, (swapAcc ^ acc) & _kU32);
}

String _bytesToUpperHex(Uint8List bytes) {
  final sb = StringBuffer();
  for (final b in bytes) {
    sb.write(b.toRadixString(16).padLeft(2, '0').toUpperCase());
  }
  return sb.toString();
}

/// Bit-exact Dart port of `edge_tts.drm.generate_sec_ms_gec_v2`.
String generateSecMsGecV2({double? unixTimestamp}) {
  var ticks = unixTimestamp ?? (DateTime.now().toUtc().millisecondsSinceEpoch / 1000.0);
  ticks += _kWinEpoch;
  ticks -= ticks % 300.0;
  ticks *= _kSToNs / 100.0;
  final strToHash = '${ticks.toStringAsFixed(0)}$_kTrustedClientToken';
  final data = Uint8List.fromList(ascii.encode(strToHash));
  final digest = _sha256DigestV2(data);
  final (csA, csB) = _cs64Digest(data, digest);
  final csBytes = ByteData(8)
    ..setUint32(0, csA, Endian.little)
    ..setUint32(4, csB, Endian.little);
  return '${_bytesToUpperHex(csBytes.buffer.asUint8List())}-${_bytesToUpperHex(digest)}';
}

/// Formats playback rate multiplier (0.6..1.5) to Edge TTS SSML rate string (`-20%`, `+0%`, `+20%`).
String ttsRateToEdgeStr(double rate) {
  final clamped = rate.clamp(0.6, 1.5);
  final pct = ((clamped - 1.0) * 100.0).round();
  return pct >= 0 ? '+$pct%' : '$pct%';
}

/// Full 64-char lowercase SHA-256 hex matching `app/assets/tts_pack/` and Python backend cache keys.
String ttsSha256KeyHex(String text, String lang, double rate) {
  final rateStr = ttsRateToEdgeStr(rate);
  final canonical = '$lang|$rateStr|$text';
  return sha256.convert(utf8.encode(canonical)).toString();
}

/// Strips Korean Hangul commentary and inline duplicate furigana so TTS always speaks pure target-language text.
String sanitizeTtsTextForLang(String rawText, String lang) {
  var text = rawText.replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]'), ' ').trim();
  if (text.isEmpty) return '';

  final isJa = lang.toLowerCase().startsWith('ja');
  final isEn = lang.toLowerCase().startsWith('en');
  final hasHangul = RegExp(r'[\uAC00-\uD7AF\u3130-\u318F]').hasMatch(text);

  if (isJa) {
    // Strip redundant inline pure-hiragana reading right after Kanji: 受注生産(じゅちゅうせいさん) -> 受注生産
    text = text.replaceAllMapped(
      RegExp(r'([\u4E00-\u9FFF々]+)\s*[\(\（][\u3040-\u309Fー・\s]+[\)\）]'),
      (m) => m.group(1)!,
    );
    if (hasHangul) {
      final quotes = RegExp(r'[「『"“' "'" r']([^」』"”' "'" r']+)[」』"”' "'" r']').allMatches(text);
      for (final m in quotes) {
        final inner = (m.group(1) ?? '').trim();
        if (RegExp(r'[\u3040-\u30FF\u4E00-\u9FFF]').hasMatch(inner)) {
          return inner.replaceAll(RegExp(r'\s+'), ' ').trim();
        }
      }
      text = text.replaceAll(RegExp(r'[\uAC00-\uD7AF\u3130-\u318F]+'), ' ');
    }
  } else if (isEn && hasHangul) {
    final quotes = RegExp(r'["“' "'" r']([^"”' "'" r']+)["”' "'" r']').allMatches(text);
    for (final m in quotes) {
      final inner = (m.group(1) ?? '').trim();
      if (RegExp(r'[A-Za-z]{2,}').hasMatch(inner)) {
        return inner.replaceAll(RegExp(r'\s+'), ' ').trim();
      }
    }
    text = text.replaceAll(RegExp(r'[\uAC00-\uD7AF\u3130-\u318F]+'), ' ');
  }

  return text.replaceAll(RegExp(r'\s+'), ' ').trim();
}

/// Loads bundled offline neural MP3 clips from `assets/tts_pack/`.
class BundledTtsAssetLoader {
  static Map<String, dynamic>? _index;
  static bool _loadAttempted = false;

  static Future<void> _ensureIndexLoaded() async {
    if (_loadAttempted) return;
    _loadAttempted = true;
    try {
      final raw = await rootBundle.loadString('assets/tts_pack/index.json');
      _index = jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      _index = {};
    }
  }

  static Future<int> indexedCount() async {
    await _ensureIndexLoaded();
    return _index?.length ?? 0;
  }

  static Future<Uint8List?> loadBundledMp3({
    required String text,
    required String lang,
    required double rate,
  }) async {
    await _ensureIndexLoaded();
    final key = ttsSha256KeyHex(text, lang, rate);
    if (_index == null || !_index!.containsKey(key)) return null;
    try {
      final data = await rootBundle.load('assets/tts_pack/$key.mp3');
      final bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      return bytes.length >= 1000 ? bytes : null;
    } catch (_) {
      return null;
    }
  }
}

/// Zero-Python direct Microsoft Edge Neural TTS WebSocket client with persistent disk cache.
class EdgeNeuralTtsClient {
  static Directory cacheDirectory() {
    if (Platform.isWindows) {
      final localAppData = Platform.environment['LOCALAPPDATA'] ?? Directory.systemTemp.path;
      return Directory('$localAppData${Platform.pathSeparator}HardStudyApp${Platform.pathSeparator}tts_cache');
    }
    return Directory('${Directory.systemTemp.path}${Platform.pathSeparator}hard_study_tts_cache');
  }

  static File cacheFileForKey(String keyHex) {
    final dir = cacheDirectory();
    return File('${dir.path}${Platform.pathSeparator}$keyHex.mp3');
  }

  static String _randomHex(int bytes) {
    final rng = math.Random.secure();
    final sb = StringBuffer();
    for (var i = 0; i < bytes; i++) {
      sb.write(rng.nextInt(256).toRadixString(16).padLeft(2, '0'));
    }
    return sb.toString();
  }

  static String _xmlEscape(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll("'", '&apos;');

  static List<String> _voicesForLang(String lang) {
    if (lang.toLowerCase().startsWith('ja')) {
      return const ['ja-JP-NanamiNeural', 'ja-JP-KeitaNeural'];
    }
    return const ['en-US-AriaNeural', 'en-US-ChristopherNeural', 'en-US-JennyNeural'];
  }

  static String _rfcDate() => HttpDate.format(DateTime.now().toUtc());

  static Future<Uint8List?> synthesizeMp3(
    String rawText, {
    required String lang,
    double rate = 1.0,
  }) async {
    if (kIsWeb) return null;
    final text = sanitizeTtsTextForLang(rawText, lang);
    if (text.isEmpty) return null;
    final normalizedLang = lang.toLowerCase().startsWith('ja') ? 'ja-JP' : 'en-US';
    final keyHex = ttsSha256KeyHex(text, normalizedLang, rate);

    // 1. Check disk cache
    try {
      final cached = cacheFileForKey(keyHex);
      if (await cached.exists() && await cached.length() >= 1000) {
        return await cached.readAsBytes();
      }
    } catch (_) {}

    // 2. Check bundled 78 neural MP3 assets
    final bundled = await BundledTtsAssetLoader.loadBundledMp3(
      text: text,
      lang: normalizedLang,
      rate: rate,
    );
    if (bundled != null) return bundled;

    // 3. Direct Edge Neural WebSocket synthesis
    final rateStr = ttsRateToEdgeStr(rate);
    final voices = _voicesForLang(normalizedLang);
    for (final voice in voices) {
      final bytes = await _synthesizeWithVoice(
        text: text,
        lang: normalizedLang,
        voice: voice,
        rateStr: rateStr,
      );
      if (bytes != null && bytes.length >= 1000) {
        try {
          final dir = cacheDirectory();
          if (!await dir.exists()) await dir.create(recursive: true);
          final target = cacheFileForKey(keyHex);
          final tmp = File('${target.path}.tmp');
          await tmp.writeAsBytes(bytes, flush: true);
          if (await target.exists()) await target.delete();
          await tmp.rename(target.path);
        } catch (_) {}
        return bytes;
      }
    }
    return null;
  }

  static Future<Uint8List?> _synthesizeWithVoice({
    required String text,
    required String lang,
    required String voice,
    required String rateStr,
  }) async {
    WebSocket? ws;
    try {
      final gec = generateSecMsGecV2();
      final connId = _randomHex(16);
      final reqId = _randomHex(16);
      final muid = _randomHex(16).toUpperCase();
      final url =
          'wss://speech.platform.bing.com/consumer/speech/synthesize/readaloud/edge/v1'
          '?TrustedClientToken=$_kTrustedClientToken'
          '&Sec-MS-GEC=$gec'
          '&Sec-MS-GEC-Version=2-143.0.3650.75'
          '&ConnectionId=$connId';

      ws = await WebSocket.connect(
        url,
        headers: {
          'Pragma': 'no-cache',
          'Cache-Control': 'no-cache',
          'Origin': 'chrome-extension://jdiccldimpdaibmpdkjnbmckianbfold',
          'User-Agent':
              'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/143.0.0.0 Safari/537.36 Edg/143.0.0.0',
          'Cookie': 'muid=$muid;',
        },
      ).timeout(const Duration(seconds: 4));

      final ts = _rfcDate();
      ws.add(
        'X-Timestamp:$ts\r\n'
        'Content-Type:application/json; charset=utf-8\r\n'
        'Path:speech.config\r\n\r\n'
        '{"context":{"synthesis":{"audio":{"metadataoptions":{"sentenceBoundaryEnabled":"false","wordBoundaryEnabled":"false"},"outputFormat":"audio-24khz-48kbitrate-mono-mp3"}}}}',
      );

      final ssml =
          "<speak version='1.0' xmlns='http://www.w3.org/2001/10/synthesis' xml:lang='$lang'>"
          "<voice name='$voice'><prosody pitch='+0Hz' rate='$rateStr' volume='+0%'>${_xmlEscape(text)}</prosody></voice></speak>";
      ws.add(
        'X-RequestId:$reqId\r\n'
        'Content-Type:application/ssml+xml\r\n'
        'X-Timestamp:${ts}Z\r\n'
        'Path:ssml\r\n\r\n'
        '$ssml',
      );

      final audio = BytesBuilder(copy: false);
      final done = Completer<void>();

      final sub = ws.listen(
        (event) {
          if (event is String) {
            if (event.contains('Path:turn.end')) {
              if (!done.isCompleted) done.complete();
            }
          } else if (event is List<int> && event.length > 2) {
            final headerLen = ((event[0] & 0xFF) << 8) | (event[1] & 0xFF);
            final bodyStart = 2 + headerLen;
            if (bodyStart < event.length) {
              final headerStr = utf8.decode(event.sublist(2, bodyStart), allowMalformed: true);
              if (headerStr.contains('Path:audio')) {
                audio.add(event.sublist(bodyStart));
              }
            }
          }
        },
        onError: (_) {
          if (!done.isCompleted) done.complete();
        },
        onDone: () {
          if (!done.isCompleted) done.complete();
        },
      );

      await done.future.timeout(const Duration(milliseconds: 4500), onTimeout: () {});
      await sub.cancel();
      final bytes = audio.takeBytes();
      return bytes.length >= 1000 ? bytes : null;
    } catch (_) {
      return null;
    } finally {
      try {
        await ws?.close();
      } catch (_) {}
    }
  }
}
