import 'dart:io' show Platform;
import 'dart:math';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import '../models/api_models.dart';
import '../services/edge_neural_tts.dart';
import '../services/stt_service.dart';
import '../services/tts_service.dart';
import '../services/windows_system_bridge.dart';
import '../theme/app_theme.dart';
import 'ime_safe_text_field.dart';
import 'references_card.dart';
import 'subject_visuals.dart';

/// Joins selected word-block tokens with spaces for Korean/English blocks,
/// and without spaces for pure Japanese Kana/Kanji blocks.
String assembleWordBlocks(List<String> tokens) {
  if (tokens.isEmpty) return '';
  final joined = tokens.join(' ');
  if (RegExp(r'[\uAC00-\uD7AFa-zA-Z]').hasMatch(joined)) {
    return joined.replaceAll(RegExp(r'\s+'), ' ').trim();
  }
  return tokens.join('');
}

/// Unbiased Fisher-Yates permutation of `0..length-1`.
/// Guarantees non-identity order for `length >= 2`, and non-reverse order for `length >= 4`.
List<int> buildShuffledIndices(int length, {Random? random}) {
  if (length <= 1) return List<int>.generate(length, (i) => i);
  final rng = random ?? Random();
  final base = List<int>.generate(length, (i) => i);

  bool isIdentity(List<int> list) {
    for (var i = 0; i < list.length; i++) {
      if (list[i] != i) return false;
    }
    return true;
  }

  bool isReverse(List<int> list) {
    for (var i = 0; i < list.length; i++) {
      if (list[i] != list.length - 1 - i) return false;
    }
    return true;
  }

  for (var attempt = 0; attempt < 30; attempt++) {
    final arr = List<int>.from(base);
    for (var i = arr.length - 1; i > 0; i--) {
      final j = rng.nextInt(i + 1);
      final tmp = arr[i];
      arr[i] = arr[j];
      arr[j] = tmp;
    }
    if (isIdentity(arr)) continue;
    if (length >= 4 && isReverse(arr)) continue;
    return arr;
  }

  // Deterministic non-identity fallback
  return List<int>.generate(length, (i) => (i + 1) % length);
}

class QuizPlayerCard extends StatefulWidget {
  final QuizQuestion question;
  final int position;
  final int total;
  final QuizSubmitResult? result;
  final bool submitting;
  final bool isOfflineMode;
  final TtsService ttsService;
  final SttService sttService;
  final Future<void> Function({
    String? userAnswer,
    String? selfGrade,
    String? spokenTranscript,
    bool dontKnow,
  }) onSubmit;
  final Future<void> Function() onNext;
  final VoidCallback onSkip;

  const QuizPlayerCard({
    super.key,
    required this.question,
    required this.position,
    required this.total,
    required this.result,
    required this.submitting,
    required this.isOfflineMode,
    required this.ttsService,
    required this.sttService,
    required this.onSubmit,
    required this.onNext,
    required this.onSkip,
  });

  @override
  State<QuizPlayerCard> createState() => _QuizPlayerCardState();
}

class _QuizPlayerCardState extends State<QuizPlayerCard> {
  final TextEditingController _textController = TextEditingController();
  final List<int> _pickedBlockIndices = [];
  List<int> _blockBankOrder = [];
  List<String> _displayChoices = [];
  bool _solutionRevealed = false;
  bool _showHint = false;
  bool _showFurigana = false;
  bool _showBlockFurigana = true;
  bool _listeningMic = false;
  bool _startingMic = false;
  bool _analyzingStt = false;
  double _playbackSpeed = 1.0;
  String? _sttHint;
  String? _selectedChoice;

  @override
  void initState() {
    super.initState();
    _showBlockFurigana = widget.question.subjectCode == 'Japanese';
    _prepareShuffledOptions(widget.question);
    _textController.addListener(_onTextChanged);
    _prefetchCurrentQuestionAudio();
  }

  void _prepareShuffledOptions(QuizQuestion q) {
    final blocks = q.wordBlocks;
    _blockBankOrder = (blocks != null && blocks.isNotEmpty)
        ? buildShuffledIndices(blocks.length)
        : [];
    final choices = q.choices;
    if (choices != null && choices.isNotEmpty) {
      final order = buildShuffledIndices(choices.length);
      _displayChoices = order.map((i) => choices[i]).toList();
    } else {
      _displayChoices = [];
    }
  }

  void _prefetchCurrentQuestionAudio() {
    final q = widget.question;
    final text = (q.ttsText?.trim().isNotEmpty == true)
        ? q.ttsText!.trim()
        : (q.questionType == 'listening' || q.questionType == 'speaking' ? q.prompt.trim() : '');
    if (text.isEmpty) return;
    final lang = q.ttsLang ?? (q.subjectCode == 'English' ? 'en-US' : 'ja-JP');
    widget.ttsService.prefetch(text, lang: lang, rate: _playbackSpeed);
  }

  void _onTextChanged() {
    final comp = _textController.value.composing;
    if (comp.isValid && !comp.isCollapsed) return;
    if (widget.question.subjectCode == 'English' && widget.question.questionType == 'speaking') {
      setState(() {});
    }
  }

  @override
  void didUpdateWidget(covariant QuizPlayerCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.question.id != widget.question.id) {
      widget.ttsService.stop();
      _textController.clear();
      _pickedBlockIndices.clear();
      _solutionRevealed = false;
      _showHint = false;
      _showFurigana = false;
      _showBlockFurigana = widget.question.subjectCode == 'Japanese';
      _listeningMic = false;
      _startingMic = false;
      _analyzingStt = false;
      _sttHint = null;
      _selectedChoice = null;
      _prepareShuffledOptions(widget.question);
      _prefetchCurrentQuestionAudio();
    }
  }

  @override
  void dispose() {
    _textController.removeListener(_onTextChanged);
    _textController.dispose();
    widget.ttsService.stop();
    widget.sttService.stopListening();
    super.dispose();
  }

  Future<void> _playTts() async {
    if (widget.ttsService.playbackState.value.isActive) {
      await widget.ttsService.stop();
      return;
    }
    final rawText = widget.question.ttsText ?? widget.question.prompt;
    final lang = widget.question.ttsLang ?? (widget.question.subjectCode == 'English' ? 'en-US' : 'ja-JP');
    final text = sanitizeTtsTextForLang(rawText, lang);
    final ok = await widget.ttsService.speak(text, lang: lang, rate: _playbackSpeed);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            lang.startsWith('ja')
                ? '오프라인 상태이며 시스템에 일본어(ja-JP) 음성이 없어 재생할 수 없습니다.'
                : '오프라인 상태이며 시스템에 영어(en-US) 음성이 없어 재생할 수 없습니다.',
          ),
        ),
      );
    }
  }

  void _insertSymbol(String symbol) {
    final text = _textController.text;
    final sel = _textController.selection;
    final start = sel.start >= 0 ? sel.start : text.length;
    final end = sel.end >= 0 ? sel.end : text.length;
    final updated = text.replaceRange(start, end, symbol);
    _textController.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: start + symbol.length),
    );
  }

  void _applySttResult(SttStopResult? stopRes, String langLabel) {
    if (!mounted) return;
    setState(() {
      _listeningMic = false;
      _startingMic = false;
      _analyzingStt = false;
      if (stopRes != null) {
        if (stopRes.transcript.isNotEmpty) {
          _textController.text = stopRes.transcript;
        }
        if (stopRes.lowVolumeWarning) {
          _sttHint = '마이크 입력이 작아 자동 증폭(AGC)했습니다. 좀 더 크게 말해 보세요. ($langLabel)';
        } else if (stopRes.transcript.isNotEmpty) {
          _sttHint = 'Whisper Neural 인식 완료 · 자동 입력됨 ($langLabel)';
        } else {
          _sttHint = '감지된 음성이 없습니다. 다시 말하거나 직접 입력해 주세요. ($langLabel)';
        }
      } else {
        _sttHint = '음성 인식이 종료되었습니다. ($langLabel)';
      }
    });
  }

  Future<void> _toggleMic() async {
    if (_startingMic) return;
    final locale = widget.question.subjectCode == 'English' ? 'en-US' : 'ja-JP';
    final langLabel = locale == 'en-US' ? '영어 고정' : '일본어 고정';

    if (_listeningMic) {
      setState(() {
        _listeningMic = false;
        _analyzingStt = true;
        _sttHint = 'Whisper Neural 음성 분석 중... ($langLabel)';
      });
      final stopRes = await widget.sttService.stopListening();
      _applySttResult(stopRes, langLabel);
      return;
    }

    // Stop any active TTS playback before opening microphone
    if (widget.ttsService.playbackState.value.isActive) {
      await widget.ttsService.stop();
    }

    setState(() {
      _startingMic = true;
      _sttHint = '마이크 준비 중... ($langLabel)';
    });

    final started = await widget.sttService.startListening(
      localeId: locale,
      onResult: (text, isFinal) {
        if (!mounted) return;
        setState(() {
          _textController.text = text;
          if (isFinal) _listeningMic = false;
        });
      },
      onPhaseChanged: (phase) {
        if (!mounted) return;
        setState(() {
          if (phase == 'speech_detected') {
            _sttHint = '음성 감지됨 · 말을 멈추고 2초 뒤 자동으로 적어줍니다 ($langLabel)';
          } else if (phase == 'transcribing') {
            _listeningMic = false;
            _analyzingStt = true;
            _sttHint = 'Whisper Neural 음성 분석 중... ($langLabel)';
          }
        });
      },
      onAutoStopped: (res) => _applySttResult(res, langLabel),
    );
    if (!mounted) return;
    if (started) {
      setState(() {
        _startingMic = false;
        _listeningMic = true;
        _analyzingStt = false;
        _sttHint = '듣는 중... 말을 멈추고 2초 뒤 자동 완료 ($langLabel)';
      });
    } else {
      final errMsg = widget.sttService.lastError ??
          '마이크(STT)를 사용할 수 없어 아래 입력창에 직접 입력해 제출할 수 있습니다.';
      setState(() {
        _startingMic = false;
        _listeningMic = false;
        _analyzingStt = false;
        _sttHint = errMsg;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errMsg),
          action: (!kIsWeb && Platform.isWindows)
              ? SnackBarAction(
                  label: '권한 설정',
                  onPressed: () => const WindowsSystemBridge().openMicPrivacySettings(),
                )
              : null,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = widget.question;
    final hasResult = widget.result != null;
    final isListeningQuestion = q.questionType == 'listening';
    final hasHint = q.hint != null && q.hint!.trim().isNotEmpty;
    final hasBlockReadings = q.questionType == 'word_blocks' &&
        q.wordBlockReadings != null &&
        q.wordBlockReadings!.isNotEmpty;
    final hasFuriganaPrompt = q.questionType != 'word_blocks' &&
        q.furiganaPrompt != null &&
        q.furiganaPrompt!.trim().isNotEmpty;
    final trustCount = q.independentSourceCount > 0 ? q.independentSourceCount : q.sourceCount;
    final codeParts = q.subjectCode == 'CS'
        ? extractCodeBlock(q.prompt)
        : (before: q.prompt, code: null, after: '', lang: 'code');
    final csTopic = q.subjectCode == 'CS'
        ? classifyCsTopic(q.prompt, q.tags)
        : CsDiagramTopic.none;
    final isWide = MediaQuery.of(context).size.width >= 960;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: CustomPaint(
        painter: DotGridPainter(),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 18, 24, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: isWide ? 1 : 0,
                child: SingleChildScrollView(
                  physics: isWide ? const ClampingScrollPhysics() : const NeverScrollableScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
              // Workbench Top Header
              Container(
                color: Colors.white.withValues(alpha: 0.94),
                padding: const EdgeInsets.only(bottom: 8),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          '${subjectLabel(q.subjectCode)} · ${questionTypeLabel(q.questionType)}',
                          style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
                        ),
                        if (q.languagePart != null && q.languagePart!.isNotEmpty)
                          Container(
                            key: const Key('question_language_part_badge'),
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEEF2FF),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: const Color(0xFFC7D2FE)),
                            ),
                            child: Text(
                              languagePartLabel(q.languagePart, subjectCode: q.subjectCode),
                              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: Color(0xFF4338CA)),
                            ),
                          ),
                        if (widget.isOfflineMode) _badge('오프라인 팩', AppTheme.warningDark, AppTheme.warningSoft, AppTheme.warningBorder),
                      ],
                    ),
                    if (trustCount >= 2 && q.sourceProviders.isNotEmpty)
                      ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: isWide ? 560 : 340),
                        child: Container(
                          key: const Key('verification_trust_badge'),
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppTheme.successSoft,
                            borderRadius: BorderRadius.circular(7),
                            border: Border.all(color: AppTheme.successBorder),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.verified_rounded, size: 13.5, color: AppTheme.successDark),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  '교차 검증 · 독립 출처 $trustCount곳 (${q.sourceProviders.join(' · ')})',
                                  softWrap: true,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppTheme.successDark),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    Text(
                      '오늘 미션 ${widget.position} / ${widget.total}',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppTheme.primary),
                    ),
                  ],
                ),
              ),

              // Thin Cobalt Progress Track
              Container(
                width: double.infinity,
                height: 5,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(color: AppTheme.hairline, borderRadius: BorderRadius.circular(4)),
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: (widget.total > 0 ? widget.position / widget.total : 0.0).clamp(0.0, 1.0),
                  child: Container(decoration: BoxDecoration(color: AppTheme.primary, borderRadius: BorderRadius.circular(4))),
                ),
              ),

              // Prompt & specialized stage
              if (isListeningQuestion && !hasResult) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceElevated,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.surfaceBorder),
                  ),
                  child: Column(
                    children: [
                      Text(
                        (q.prompt.trim().isNotEmpty && q.prompt.trim() != (q.ttsText ?? '').trim())
                            ? q.prompt
                            : '음성을 듣고 알맞은 답을 고르거나 입력하세요.',
                        style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      if (q.subjectCode == 'English')
                        ValueListenableBuilder<TtsPlaybackState>(
                          valueListenable: widget.ttsService.playbackState,
                          builder: (_, ttsState, _) => AudioWaveformPlayer(
                            speed: _playbackSpeed,
                            isLoading: ttsState.isLoading,
                            isPlaying: ttsState.isPlaying,
                            duration: ttsState.duration,
                            onSpeedChanged: (s) {
                              setState(() => _playbackSpeed = s);
                              _prefetchCurrentQuestionAudio();
                            },
                            onPlay: _playTts,
                          ),
                        )
                      else
                        ValueListenableBuilder<TtsPlaybackState>(
                          valueListenable: widget.ttsService.playbackState,
                          builder: (_, ttsState, _) => ElevatedButton.icon(
                            onPressed: _playTts,
                            style: ElevatedButton.styleFrom(minimumSize: const Size(220, 50)),
                            icon: ttsState.isLoading
                                ? const SizedBox(
                                    width: 17,
                                    height: 17,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                  )
                                : ttsState.isPlaying
                                    ? const TtsEqualizerBadge(color: Colors.white, active: true)
                                    : const Icon(Icons.volume_up_rounded),
                            label: Text(
                              ttsState.isLoading
                                  ? '음성 준비 중...'
                                  : ttsState.isPlaying
                                      ? '음성 재생 중 (중지)'
                                      : '음성 재생 / 다시 듣기',
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ] else ...[
                Container(
                  width: double.infinity,
                  color: Colors.white.withValues(alpha: 0.94),
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    codeParts.code != null ? codeParts.before : q.prompt,
                    style: const TextStyle(
                      fontSize: 19.5,
                      fontWeight: FontWeight.w800,
                      height: 1.42,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ),

                // Side-by-side 2-column stage on PC for CS (only when topic diagram applies)
                if (q.subjectCode == 'CS') ...[
                  if (codeParts.code != null && csTopic != CsDiagramTopic.none && isWide)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 11, child: CsCodeViewer(code: codeParts.code!, lang: codeParts.lang)),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 10,
                          child: CsArchitectureStrip(explicitTopic: csTopic, compact: true),
                        ),
                      ],
                    )
                  else ...[
                    if (codeParts.code != null) ...[
                      CsCodeViewer(code: codeParts.code!, lang: codeParts.lang),
                      if (csTopic != CsDiagramTopic.none) const SizedBox(height: 10),
                    ],
                    if (csTopic != CsDiagramTopic.none)
                      CsArchitectureStrip(explicitTopic: csTopic, compact: hasResult),
                  ],
                  if (codeParts.after.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(codeParts.after, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
                  ],
                ] else if (q.subjectCode == 'Physics' || q.subjectCode == 'Quantum') ...[
                  QuantumCircuitCard(prompt: q.prompt, tags: q.tags, compact: hasResult),
                ] else if (q.subjectCode == 'English' && q.ttsText != null && q.ttsText!.isNotEmpty) ...[
                  ValueListenableBuilder<TtsPlaybackState>(
                    valueListenable: widget.ttsService.playbackState,
                    builder: (_, ttsState, _) => AudioWaveformPlayer(
                      speed: _playbackSpeed,
                      isLoading: ttsState.isLoading,
                      isPlaying: ttsState.isPlaying,
                      duration: ttsState.duration,
                      onSpeedChanged: (s) {
                        setState(() => _playbackSpeed = s);
                        _prefetchCurrentQuestionAudio();
                      },
                      onPlay: _playTts,
                    ),
                  ),
                ],

                if (hasFuriganaPrompt && hasResult) ...[
                  const SizedBox(height: 8),
                  Text(q.furiganaPrompt!, style: const TextStyle(fontSize: 14, color: AppTheme.primary, fontWeight: FontWeight.w700)),
                ],
              ],

              // Inline toggles for Furigana / TTS
              if (!hasResult && (hasBlockReadings || hasFuriganaPrompt || (q.ttsText != null && q.ttsText!.isNotEmpty && !isListeningQuestion && q.subjectCode != 'English'))) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (hasBlockReadings)
                      OutlinedButton.icon(
                        key: const Key('toggle_block_furigana_button'),
                        onPressed: () => setState(() => _showBlockFurigana = !_showBlockFurigana),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 40),
                          backgroundColor: _showBlockFurigana ? AppTheme.primarySoft : AppTheme.surfaceElevated,
                          foregroundColor: _showBlockFurigana ? AppTheme.primary : AppTheme.textSecondary,
                          iconColor: _showBlockFurigana ? AppTheme.primary : AppTheme.textSecondary,
                          side: BorderSide(color: _showBlockFurigana ? AppTheme.primary : AppTheme.surfaceBorder),
                        ),
                        icon: const Icon(Icons.translate_rounded, size: 17),
                        label: Text(_showBlockFurigana ? '한자 후리가나 ON' : '한자 후리가나 OFF'),
                      ),
                    if (hasFuriganaPrompt)
                      OutlinedButton.icon(
                        key: const Key('toggle_furigana_prompt_button'),
                        onPressed: () => setState(() => _showFurigana = !_showFurigana),
                        style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40)),
                        icon: const Icon(Icons.translate_rounded, size: 17),
                        label: Text(_showFurigana ? '후리가나 숨기기' : '후리가나 표시'),
                      ),
                    if (q.ttsText != null && q.ttsText!.isNotEmpty && !isListeningQuestion && q.subjectCode != 'English')
                      ValueListenableBuilder<TtsPlaybackState>(
                        valueListenable: widget.ttsService.playbackState,
                        builder: (_, ttsState, _) => OutlinedButton.icon(
                          onPressed: _playTts,
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 40),
                            backgroundColor: ttsState.isActive ? AppTheme.primarySoft : AppTheme.surfaceElevated,
                            foregroundColor: ttsState.isActive ? AppTheme.primary : const Color(0xFF334155),
                            iconColor: ttsState.isActive ? AppTheme.primary : const Color(0xFF334155),
                            side: BorderSide(color: ttsState.isActive ? AppTheme.primary : AppTheme.surfaceBorder),
                          ),
                          icon: ttsState.isLoading
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(strokeWidth: 1.9, color: AppTheme.primary),
                                )
                              : ttsState.isPlaying
                                  ? const TtsEqualizerBadge(color: AppTheme.primary, active: true)
                                  : const Icon(Icons.volume_up_rounded, size: 17),
                          label: Text(
                            ttsState.isLoading
                                ? '음성 준비 중...'
                                : ttsState.isPlaying
                                    ? '음성 재생 중 (중지)'
                                    : '음성 듣기',
                          ),
                        ),
                      ),
                  ],
                ),
                if (hasFuriganaPrompt && _showFurigana) ...[
                  const SizedBox(height: 8),
                  Text(q.furiganaPrompt!, style: const TextStyle(fontSize: 14, color: AppTheme.primary, fontWeight: FontWeight.w600)),
                ],
              ],

              const SizedBox(height: 14),

              // Answer Input
              if (!hasResult) _buildAnswerInput(q, isWide: isWide),

              // Non-spoiler Amber Hint Box
              if (!hasResult && hasHint && _showHint) ...[
                const SizedBox(height: 12),
                ClipRRect(
                  key: const Key('quiz_hint_box'),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: AppTheme.warningSoft,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppTheme.warningBorder),
                    ),
                    child: IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(width: 4, color: AppTheme.warning),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Row(
                                    children: [
                                      Icon(Icons.lightbulb_rounded, color: AppTheme.warningDark, size: 17),
                                      SizedBox(width: 6),
                                      Text('힌트', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppTheme.warningDark)),
                                    ],
                                  ),
                                  const SizedBox(height: 3),
                                  Text(q.hint!, style: const TextStyle(fontSize: 13.5, height: 1.5, color: Color(0xFF1E293B))),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],

              // Result Panel
              if (hasResult) _buildResultPanel(widget.result!),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Bottom-Pinned Action Row matching sample_1..4.png
              Container(
                padding: const EdgeInsets.only(top: 12),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: AppTheme.hairline)),
                ),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (!hasResult && hasHint)
                          OutlinedButton.icon(
                            key: const Key('toggle_hint_button'),
                            onPressed: () => setState(() => _showHint = !_showHint),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 44),
                              backgroundColor: _showHint ? AppTheme.warningSoft : AppTheme.surfaceElevated,
                              foregroundColor: _showHint ? AppTheme.warningDark : const Color(0xFF334155),
                              iconColor: _showHint ? AppTheme.warningDark : const Color(0xFF334155),
                              side: BorderSide(color: _showHint ? AppTheme.warning : AppTheme.surfaceBorder),
                            ),
                            icon: Icon(_showHint ? Icons.lightbulb_rounded : Icons.lightbulb_outline_rounded, size: 17),
                            label: Text(_showHint ? '힌트 숨기기' : '힌트 보기'),
                          ),
                        if (!hasResult &&
                            (q.questionType == 'word_blocks' ||
                                (q.questionType == 'listening' &&
                                    q.wordBlocks != null &&
                                    q.wordBlocks!.isNotEmpty)))
                          OutlinedButton(
                            onPressed: _pickedBlockIndices.isEmpty ? null : () => setState(() => _pickedBlockIndices.clear()),
                            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
                            child: const Text('초기화'),
                          ),
                        if (!hasResult)
                          OutlinedButton.icon(
                            key: const Key('dont_know_button'),
                            onPressed: widget.submitting ? null : () => widget.onSubmit(dontKnow: true),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 44),
                              backgroundColor: const Color(0xFFEEF2FF),
                              foregroundColor: const Color(0xFF4338CA),
                              iconColor: const Color(0xFF4338CA),
                              side: const BorderSide(color: Color(0xFFC7D2FE)),
                            ),
                            icon: const Icon(Icons.help_outline_rounded, size: 17),
                            label: const Text('모르겠습니다'),
                          ),
                        if (!hasResult)
                          OutlinedButton.icon(
                            onPressed: widget.submitting ? null : widget.onSkip,
                            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
                            icon: const Icon(Icons.directions_run_rounded, size: 16),
                            label: const Text('오늘은 무시하기 (건너뛰기)'),
                          ),
                      ],
                    ),
                    if (hasResult)
                      ElevatedButton.icon(
                        onPressed: widget.onNext,
                        style: ElevatedButton.styleFrom(minimumSize: const Size(160, 46)),
                        icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                        label: Text(widget.position < widget.total ? '다음 문제 풀기' : '세트 완료하기'),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWordBlockChip({
    required String word,
    required String? reading,
    required bool isPicked,
    required bool disabled,
    required VoidCallback? onTap,
  }) {
    final showReading = _showBlockFurigana && reading != null && reading.isNotEmpty;
    return Material(
      color: isPicked
          ? AppTheme.primarySoft
          : disabled
              ? AppTheme.bg
              : AppTheme.surface,
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11),
        child: Container(
          constraints: const BoxConstraints(minHeight: 54, minWidth: 64),
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              color: isPicked
                  ? AppTheme.primary
                  : disabled
                      ? AppTheme.hairline
                      : AppTheme.surfaceBorder,
              width: isPicked ? 1.5 : 1,
            ),
            boxShadow: disabled
                ? null
                : [
                    BoxShadow(
                      color: isPicked ? AppTheme.primarySoftBorder : AppTheme.surfaceBorder,
                      offset: const Offset(0, 2),
                    ),
                  ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (showReading)
                Text(
                  reading,
                  style: TextStyle(
                    fontSize: 10.5,
                    height: 1.1,
                    fontWeight: FontWeight.w700,
                    color: disabled ? AppTheme.textMuted.withValues(alpha: 0.45) : AppTheme.primary,
                  ),
                ),
              Text(
                word,
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: disabled ? AppTheme.textMuted.withValues(alpha: 0.45) : AppTheme.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAnswerInput(QuizQuestion q, {required bool isWide}) {
    switch (q.questionType) {
      case 'mcq':
        final rawChoices = q.choices ?? const [];
        final choices = _displayChoices.length == rawChoices.length ? _displayChoices : rawChoices;
        final cards = List.generate(choices.length, (idx) {
          final choice = choices[idx];
          final selected = _selectedChoice == choice;
          return InkWell(
            borderRadius: BorderRadius.circular(11),
            onTap: widget.submitting
                ? null
                : () {
                    setState(() => _selectedChoice = choice);
                    widget.onSubmit(userAnswer: choice);
                  },
            child: Container(
              constraints: const BoxConstraints(minHeight: 58),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: selected ? AppTheme.primarySoft : AppTheme.surface,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(
                  color: selected ? AppTheme.primary : AppTheme.surfaceBorder,
                  width: selected ? 1.6 : 1.3,
                ),
                boxShadow: selected ? const [BoxShadow(color: AppTheme.primary, offset: Offset(0, 2))] : null,
              ),
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: selected ? AppTheme.primary : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(7),
                      border: Border.all(color: selected ? AppTheme.primary : AppTheme.surfaceBorder),
                    ),
                    child: Text(
                      '${idx + 1}',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: selected ? Colors.white : const Color(0xFF334155),
                      ),
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Text(
                      choice,
                      style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
                    ),
                  ),
                ],
              ),
            ),
          );
        });

        if (isWide && cards.length >= 2) {
          return Column(
            children: [
              for (int i = 0; i < cards.length; i += 2) ...[
                if (i > 0) const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: cards[i]),
                    const SizedBox(width: 10),
                    Expanded(child: i + 1 < cards.length ? cards[i + 1] : const SizedBox.shrink()),
                  ],
                ),
              ],
            ],
          );
        }
        return Column(
          children: cards.map((c) => Padding(padding: const EdgeInsets.only(bottom: 10), child: c)).toList(),
        );

      case 'word_blocks':
        return _buildWordBlocksStage(q);

      case 'listening':
        final rawChoices = q.choices;
        if (rawChoices != null && rawChoices.isNotEmpty) {
          final choices = _displayChoices.length == rawChoices.length ? _displayChoices : rawChoices;
          return Column(
            children: choices.map((choice) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: widget.submitting ? null : () => widget.onSubmit(userAnswer: choice),
                    style: OutlinedButton.styleFrom(
                      alignment: Alignment.centerLeft,
                      minimumSize: const Size.fromHeight(52),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                    ),
                    child: Text(choice, style: const TextStyle(fontSize: 15)),
                  ),
                ),
              );
            }).toList(),
          );
        }
        if (q.wordBlocks != null && q.wordBlocks!.isNotEmpty) {
          return _buildWordBlocksStage(q);
        }
        return _buildShortAnswerBox();

      case 'speaking':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ElevatedButton.icon(
              onPressed: (widget.submitting || _analyzingStt) ? null : _toggleMic,
              style: ElevatedButton.styleFrom(
                backgroundColor: _listeningMic ? AppTheme.danger : AppTheme.primary,
                minimumSize: const Size.fromHeight(52),
              ),
              icon: _analyzingStt
                  ? const SizedBox(
                      width: 17,
                      height: 17,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : Icon(_listeningMic ? Icons.stop_rounded : Icons.mic_rounded),
              label: Text(
                _analyzingStt
                    ? '음성 텍스트 변환 중...'
                    : _listeningMic
                        ? '듣는 중... (2초 무음 시 자동 완료)'
                        : '마이크로 말하기',
              ),
            ),
            if (_sttHint != null) ...[
              const SizedBox(height: 6),
              Text(_sttHint!, style: const TextStyle(fontSize: 12.5, color: AppTheme.textSecondary)),
            ],
            const SizedBox(height: 10),
            ImeSafeTextField(
              controller: _textController,
              isJapaneseMode: q.subjectCode == 'Japanese',
              onTap: () {
                if (_listeningMic) _toggleMic();
              },
              decoration: InputDecoration(
                labelText: '인식된 문장 (또는 직접 입력)',
                hintText: q.subjectCode == 'Japanese'
                    ? 'Enter는 히라가나 확정용 · 제출은 버튼 또는 Ctrl+Enter'
                    : '마이크가 없으면 여기에 직접 입력하세요',
              ),
              onSubmitted: (val) {
                final text = val.replaceAll(RegExp(r'[\r\n]+'), ' ').trim();
                if (text.isNotEmpty && !widget.submitting) {
                  widget.onSubmit(userAnswer: text, spokenTranscript: text);
                }
              },
            ),
            if (q.subjectCode == 'English' && _textController.text.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              SpeakingDiffPreview(target: q.ttsText ?? q.prompt, spoken: _textController.text),
            ],
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: widget.submitting
                  ? null
                  : () {
                      final text = _textController.text.replaceAll(RegExp(r'[\r\n]+'), ' ').trim();
                      if (text.isEmpty) return;
                      widget.onSubmit(userAnswer: text, spokenTranscript: text);
                    },
              style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
              child: const Text('발화 채점 제출'),
            ),
          ],
        );

      case 'self_grade':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (q.subjectCode == 'Physics' || q.subjectCode == 'Quantum') ...[
              MathSymbolPalette(onInsert: _insertSymbol),
              const SizedBox(height: 10),
              ImeSafeTextField(
                controller: _textController,
                minLines: 2,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: '손풀이/수식 메모 (선택 사항)',
                  hintText: '위 기호 버튼으로 |0⟩, |1⟩, ⊗ 등을 바로 입력할 수 있습니다.',
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (!_solutionRevealed)
              ElevatedButton.icon(
                onPressed: () => setState(() => _solutionRevealed = true),
                style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                icon: const Icon(Icons.visibility_rounded),
                label: const Text('정답 및 해설 보기'),
              )
            else ...[
              Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: AppTheme.primarySoft,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: AppTheme.primarySoftBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('손풀이 모범 해설', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppTheme.primary)),
                    const SizedBox(height: 6),
                    Text(
                      q.selfGradeSolution ?? q.offlineAnswer ?? '해설을 확인하고 스스로 채점하세요.',
                      style: const TextStyle(fontSize: 14.5, height: 1.55, color: AppTheme.textPrimary),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        backgroundColor: AppTheme.dangerSoft,
                        foregroundColor: AppTheme.dangerDark,
                        side: const BorderSide(color: AppTheme.dangerBorder),
                        minimumSize: const Size.fromHeight(50),
                      ),
                      onPressed: widget.submitting ? null : () => widget.onSubmit(selfGrade: 'again'),
                      child: const Text('틀림'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        backgroundColor: AppTheme.warningSoft,
                        foregroundColor: AppTheme.warningDark,
                        side: const BorderSide(color: AppTheme.warningBorder),
                        minimumSize: const Size.fromHeight(50),
                      ),
                      onPressed: widget.submitting ? null : () => widget.onSubmit(selfGrade: 'hard'),
                      child: const Text('애매함'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        backgroundColor: AppTheme.successSoft,
                        foregroundColor: AppTheme.successDark,
                        side: const BorderSide(color: AppTheme.successBorder),
                        minimumSize: const Size.fromHeight(50),
                      ),
                      onPressed: widget.submitting ? null : () => widget.onSubmit(selfGrade: 'good'),
                      child: const Text('맞음'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        );

      default:
        return _buildShortAnswerBox();
    }
  }

  Widget _buildWordBlocksStage(QuizQuestion q) {
    final blocks = q.wordBlocks ?? const [];
    final bankOrder = _blockBankOrder.length == blocks.length
        ? _blockBankOrder
        : List<int>.generate(blocks.length, (i) => i);
    final readings = q.wordBlockReadings ?? const {};
    final assembled = assembleWordBlocks(
      _pickedBlockIndices.map((i) => blocks[i]).toList(),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('조립 영역', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppTheme.textSecondary)),
            Text(
              '선택 ${_pickedBlockIndices.length}개 · 전체 ${blocks.length}개 (함정 블록 포함)',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.primary),
            ),
          ],
        ),
        const SizedBox(height: 6),
        DragTarget<int>(
          key: const Key('word_block_assembly_zone'),
          onWillAcceptWithDetails: (details) => !_pickedBlockIndices.contains(details.data),
          onAcceptWithDetails: (details) {
            if (!_pickedBlockIndices.contains(details.data)) {
              setState(() => _pickedBlockIndices.add(details.data));
            }
          },
          builder: (context, candidateData, rejectedData) {
            final isHovering = candidateData.isNotEmpty;
            return Container(
              width: double.infinity,
              constraints: const BoxConstraints(minHeight: 74),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isHovering ? const Color(0xFFEFF6FF) : AppTheme.surfaceElevated,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isHovering ? AppTheme.primary : AppTheme.surfaceBorder,
                  width: isHovering ? 2 : 1,
                ),
              ),
              child: _pickedBlockIndices.isEmpty
                  ? const Text(
                      '아래 보기 블록을 탭하거나 이곳으로 끌어다 놓아 완성하세요.',
                      style: TextStyle(color: AppTheme.textMuted, fontSize: 13.5),
                    )
                  : Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: _pickedBlockIndices.map((idx) {
                        final word = blocks[idx];
                        final chip = _buildWordBlockChip(
                          word: word,
                          reading: readings[word],
                          isPicked: true,
                          disabled: false,
                          onTap: () => setState(() => _pickedBlockIndices.remove(idx)),
                        );
                        return Draggable<int>(
                          data: idx,
                          feedback: Material(
                            color: Colors.transparent,
                            child: Transform.scale(scale: 1.05, child: chip),
                          ),
                          childWhenDragging: Opacity(opacity: 0.35, child: chip),
                          child: chip,
                        );
                      }).toList(),
                    ),
            );
          },
        ),
        const SizedBox(height: 14),
        DragTarget<int>(
          onWillAcceptWithDetails: (details) => _pickedBlockIndices.contains(details.data),
          onAcceptWithDetails: (details) {
            if (_pickedBlockIndices.contains(details.data)) {
              setState(() => _pickedBlockIndices.remove(details.data));
            }
          },
          builder: (context, candidateData, rejectedData) {
            return Wrap(
              key: const Key('word_block_bank'),
              spacing: 10,
              runSpacing: 10,
              children: bankOrder.map((origIdx) {
                final word = blocks[origIdx];
                final used = _pickedBlockIndices.contains(origIdx);
                final chip = _buildWordBlockChip(
                  word: word,
                  reading: readings[word],
                  isPicked: false,
                  disabled: used,
                  onTap: used ? null : () => setState(() => _pickedBlockIndices.add(origIdx)),
                );
                if (used) return chip;
                return Draggable<int>(
                  data: origIdx,
                  feedback: Material(
                    color: Colors.transparent,
                    child: Transform.scale(scale: 1.05, child: chip),
                  ),
                  childWhenDragging: Opacity(opacity: 0.35, child: chip),
                  child: chip,
                );
              }).toList(),
            );
          },
        ),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: (_pickedBlockIndices.isEmpty || widget.submitting)
                ? null
                : () => widget.onSubmit(userAnswer: assembled),
            style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
            child: const Text('제출하기'),
          ),
        ),
      ],
    );
  }

  Widget _buildShortAnswerBox() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.question.subjectCode == 'Physics' || widget.question.subjectCode == 'Quantum') ...[
          MathSymbolPalette(onInsert: _insertSymbol),
          const SizedBox(height: 10),
        ],
        ImeSafeTextField(
          controller: _textController,
          isJapaneseMode: widget.question.subjectCode == 'Japanese',
          onTap: () {
            if (_listeningMic) _toggleMic();
          },
          decoration: InputDecoration(
            labelText: '정답 입력',
            hintText: widget.question.subjectCode == 'Japanese'
                ? 'Enter는 히라가나 확정용 · 제출은 버튼 또는 Ctrl+Enter'
                : '여기에 답을 입력하세요',
          ),
          onSubmitted: (val) {
            final text = val.replaceAll(RegExp(r'[\r\n]+'), ' ').trim();
            if (text.isNotEmpty && !widget.submitting) {
              widget.onSubmit(userAnswer: text);
            }
          },
        ),
        const SizedBox(height: 10),
        ElevatedButton(
          onPressed: widget.submitting
              ? null
              : () {
                  final text = _textController.text.replaceAll(RegExp(r'[\r\n]+'), ' ').trim();
                  if (text.isEmpty) return;
                  widget.onSubmit(userAnswer: text);
                },
          style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
          child: const Text('제출하기'),
        ),
      ],
    );
  }

  Widget _buildResultPanel(QuizSubmitResult res) {
    final color = res.isDontKnow
        ? const Color(0xFF4338CA)
        : (res.isCorrect ? AppTheme.successDark : AppTheme.dangerDark);
    final bg = res.isDontKnow
        ? const Color(0xFFEEF2FF)
        : (res.isCorrect ? AppTheme.successSoft : AppTheme.dangerSoft);
    final border = res.isDontKnow
        ? const Color(0xFFC7D2FE)
        : (res.isCorrect ? AppTheme.successBorder : AppTheme.dangerBorder);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    res.isDontKnow
                        ? Icons.help_outline_rounded
                        : (res.isCorrect ? Icons.check_circle_rounded : Icons.cancel_rounded),
                    color: color,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      res.isDontKnow
                          ? '모르겠음 · 정답 확인 및 복습장 등록'
                          : (res.isCorrect ? '정답입니다!' : '아쉽네요, 오답입니다.'),
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: color),
                    ),
                  ),
                  if (!res.isDontKnow)
                    Text('일치도 ${(res.similarityScore * 100).round()}%', style: const TextStyle(fontSize: 12.5, color: AppTheme.textSecondary)),
                ],
              ),
              if (res.isDontKnow) ...[
                const SizedBox(height: 6),
                const Text(
                  '오답 통계에는 잡히지 않으며, 모르겠음 항목으로 별도 집계되어 오답 복습장에 추가되었습니다.',
                  style: TextStyle(fontSize: 12.5, height: 1.4, color: Color(0xFF3730A3), fontWeight: FontWeight.w600),
                ),
              ],
              const SizedBox(height: 8),
              Text('정답: ${res.correctAnswer}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: AppTheme.textPrimary)),
              if (res.explanation.isNotEmpty) ...[
                const SizedBox(height: 5),
                Text(res.explanation, style: const TextStyle(fontSize: 13.5, height: 1.48, color: Color(0xFF1E293B))),
              ],
            ],
          ),
        ),
        const SizedBox(height: 10),
        ClipRRect(
          key: const Key('history_reminder_card'),
          borderRadius: BorderRadius.circular(10),
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppTheme.warningSoft,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.warningBorder),
            ),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(width: 4, color: AppTheme.warning),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(13),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.history_rounded, color: AppTheme.warningDark, size: 20),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('과거 이력 리마인드', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppTheme.warningDark)),
                                const SizedBox(height: 3),
                                Text(res.historyReminder.message, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (res.references.isNotEmpty || (res.consensusNote?.trim().isNotEmpty ?? false)) ...[
          const SizedBox(height: 10),
          ReferencesCard(references: res.references, consensusNote: res.consensusNote),
        ],
      ],
    );
  }

  Widget _badge(String label, Color fg, Color bg, Color border) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: border),
      ),
      child: Text(label, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: fg)),
    );
  }
}
