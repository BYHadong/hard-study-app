import 'package:material_ui/material_ui.dart';
import '../models/api_models.dart';
import '../services/stt_service.dart';
import '../services/tts_service.dart';
import '../theme/app_theme.dart';
import 'references_card.dart';
import 'subject_visuals.dart';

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
  bool _solutionRevealed = false;
  bool _showHint = false;
  bool _showFurigana = false;
  bool _showBlockFurigana = true;
  bool _listeningMic = false;
  double _playbackSpeed = 1.0;
  String? _sttHint;
  String? _selectedChoice;

  @override
  void initState() {
    super.initState();
    _showBlockFurigana = widget.question.subjectCode == 'Japanese';
    _textController.addListener(_onTextChanged);
  }

  void _onTextChanged() {
    if (widget.question.subjectCode == 'English' && widget.question.questionType == 'speaking') {
      setState(() {});
    }
  }

  @override
  void didUpdateWidget(covariant QuizPlayerCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.question.id != widget.question.id) {
      _textController.clear();
      _pickedBlockIndices.clear();
      _solutionRevealed = false;
      _showHint = false;
      _showFurigana = false;
      _showBlockFurigana = widget.question.subjectCode == 'Japanese';
      _listeningMic = false;
      _sttHint = null;
      _selectedChoice = null;
    }
  }

  @override
  void dispose() {
    _textController.removeListener(_onTextChanged);
    _textController.dispose();
    widget.sttService.stopListening();
    super.dispose();
  }

  Future<void> _playTts() async {
    final text = widget.question.ttsText ?? widget.question.prompt;
    final lang = widget.question.ttsLang ?? (widget.question.subjectCode == 'English' ? 'en-US' : 'ja-JP');
    final rate = 0.48 * _playbackSpeed;
    final ok = await widget.ttsService.speak(text, lang: lang, rate: rate);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('이 환경에서는 기기 TTS를 사용할 수 없습니다.')),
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

  Future<void> _toggleMic() async {
    if (_listeningMic) {
      await widget.sttService.stopListening();
      if (mounted) setState(() => _listeningMic = false);
      return;
    }
    final locale = widget.question.ttsLang ?? (widget.question.subjectCode == 'English' ? 'en-US' : 'ja-JP');
    final started = await widget.sttService.startListening(
      localeId: locale,
      onResult: (text, isFinal) {
        if (!mounted) return;
        setState(() {
          _textController.text = text;
          if (isFinal) _listeningMic = false;
        });
      },
    );
    if (!mounted) return;
    if (started) {
      setState(() {
        _listeningMic = true;
        _sttHint = '듣는 중... ($locale)';
      });
    } else {
      setState(() {
        _listeningMic = false;
        _sttHint = '마이크(STT)를 사용할 수 없어 아래 입력창에 직접 입력해 제출할 수 있습니다.';
      });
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
    final codeParts = q.subjectCode == 'CS' ? extractCodeBlock(q.prompt) : (before: q.prompt, code: null, after: '');

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header badges
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _badge(subjectLabel(q.subjectCode), AppTheme.primary),
                _badge(questionTypeLabel(q.questionType), AppTheme.secondary),
                _badge('${widget.position} / ${widget.total}', AppTheme.textSecondary),
                if (widget.isOfflineMode)
                  _badge('오프라인 팩', AppTheme.warning),
                if (trustCount >= 2 && q.sourceProviders.isNotEmpty)
                  Container(
                    key: const Key('verification_trust_badge'),
                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppTheme.success.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: AppTheme.success.withValues(alpha: 0.5)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.verified_rounded, size: 13.5, color: AppTheme.success),
                        const SizedBox(width: 5),
                        Text(
                          '교차 검증 · 독립 출처 $trustCount곳 (${q.sourceProviders.join(' · ')})',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.success,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 18),

            // Prompt area (listening hides transcript until submitted!)
            if (isListeningQuestion && !hasResult) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceElevated,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.secondary.withValues(alpha: 0.4)),
                ),
                child: Column(
                  children: [
                    const Text(
                      '음성을 듣고 알맞은 답을 고르거나 입력하세요.',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    if (q.subjectCode == 'English')
                      AudioWaveformPlayer(
                        speed: _playbackSpeed,
                        onSpeedChanged: (s) => setState(() => _playbackSpeed = s),
                        onPlay: _playTts,
                      )
                    else
                      ElevatedButton.icon(
                        onPressed: _playTts,
                        style: ElevatedButton.styleFrom(minimumSize: const Size(220, 52)),
                        icon: const Icon(Icons.volume_up_rounded),
                        label: const Text('음성 재생 / 다시 듣기'),
                      ),
                  ],
                ),
              ),
            ] else ...[
              if (codeParts.code != null) ...[
                if (codeParts.before.isNotEmpty) ...[
                  Text(
                    codeParts.before,
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, height: 1.45, color: AppTheme.textPrimary),
                  ),
                  const SizedBox(height: 12),
                ],
                CsCodeViewer(code: codeParts.code!),
                if (codeParts.after.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    codeParts.after,
                    style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, height: 1.45, color: AppTheme.textPrimary),
                  ),
                ],
              ] else
                Text(
                  q.prompt,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                    height: 1.48,
                    color: AppTheme.textPrimary,
                  ),
                ),

              // Subject-specialized diagrams
              if (q.subjectCode == 'CS') ...[
                const SizedBox(height: 12),
                CsArchitectureStrip(
                  isHashTopic: q.prompt.contains('해시') || q.prompt.toLowerCase().contains('hash'),
                ),
              ] else if (q.subjectCode == 'Physics') ...[
                const SizedBox(height: 12),
                QuantumCircuitCard(prompt: q.prompt),
              ] else if (q.subjectCode == 'English' && q.ttsText != null && q.ttsText!.isNotEmpty) ...[
                const SizedBox(height: 12),
                AudioWaveformPlayer(
                  speed: _playbackSpeed,
                  onSpeedChanged: (s) => setState(() => _playbackSpeed = s),
                  onPlay: _playTts,
                ),
              ],

              if (hasFuriganaPrompt && hasResult) ...[
                const SizedBox(height: 8),
                Text(
                  q.furiganaPrompt!,
                  style: const TextStyle(fontSize: 14.5, color: AppTheme.secondary, fontWeight: FontWeight.w600),
                ),
              ],
            ],

            // Action Row: Hint Toggle / Furigana Toggle / TTS Play
            if (!hasResult && (hasHint || hasBlockReadings || hasFuriganaPrompt || (q.ttsText != null && q.ttsText!.isNotEmpty && !isListeningQuestion && q.subjectCode != 'English'))) ...[
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (hasHint)
                    OutlinedButton.icon(
                      key: const Key('toggle_hint_button'),
                      onPressed: () => setState(() => _showHint = !_showHint),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 46),
                        foregroundColor: _showHint ? AppTheme.warning : AppTheme.textPrimary,
                        side: BorderSide(color: _showHint ? AppTheme.warning : AppTheme.surfaceBorder),
                      ),
                      icon: Icon(_showHint ? Icons.lightbulb_rounded : Icons.lightbulb_outline_rounded, size: 18),
                      label: Text(_showHint ? '힌트 숨기기' : '힌트 보기'),
                    ),
                  if (hasBlockReadings)
                    OutlinedButton.icon(
                      key: const Key('toggle_block_furigana_button'),
                      onPressed: () => setState(() => _showBlockFurigana = !_showBlockFurigana),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 46),
                        foregroundColor: _showBlockFurigana ? AppTheme.primary : AppTheme.textPrimary,
                        side: BorderSide(color: _showBlockFurigana ? AppTheme.primary : AppTheme.surfaceBorder),
                      ),
                      icon: const Icon(Icons.translate_rounded, size: 18),
                      label: Text(_showBlockFurigana ? '한자 후리가나 ON' : '한자 후리가나 OFF'),
                    ),
                  if (hasFuriganaPrompt)
                    OutlinedButton.icon(
                      key: const Key('toggle_furigana_prompt_button'),
                      onPressed: () => setState(() => _showFurigana = !_showFurigana),
                      style: OutlinedButton.styleFrom(minimumSize: const Size(0, 46)),
                      icon: const Icon(Icons.translate_rounded, size: 18),
                      label: Text(_showFurigana ? '후리가나 숨기기' : '후리가나 표시'),
                    ),
                  if (q.ttsText != null && q.ttsText!.isNotEmpty && !isListeningQuestion && q.subjectCode != 'English')
                    OutlinedButton.icon(
                      onPressed: _playTts,
                      style: OutlinedButton.styleFrom(minimumSize: const Size(0, 46)),
                      icon: const Icon(Icons.volume_up_rounded, size: 18),
                      label: const Text('원문 발음 듣기'),
                    ),
                ],
              ),
              if (hasFuriganaPrompt && _showFurigana) ...[
                const SizedBox(height: 10),
                Text(q.furiganaPrompt!, style: const TextStyle(fontSize: 14.5, color: AppTheme.secondary)),
              ],
              if (hasHint && _showHint) ...[
                const SizedBox(height: 12),
                Container(
                  key: const Key('quiz_hint_box'),
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.warning.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.warning.withValues(alpha: 0.5)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.lightbulb_rounded, color: AppTheme.warning, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('힌트', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppTheme.warning)),
                            const SizedBox(height: 4),
                            Text(q.hint!, style: const TextStyle(fontSize: 14, height: 1.45, color: AppTheme.textPrimary)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
            const SizedBox(height: 20),

            if (!hasResult) ...[
              _buildAnswerInput(q),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton.icon(
                    onPressed: widget.submitting ? null : widget.onSkip,
                    style: TextButton.styleFrom(minimumSize: const Size(0, 48)),
                    icon: const Icon(Icons.directions_run_rounded, size: 18, color: AppTheme.textSecondary),
                    label: const Text('오늘은 무시하기 (건너뛰기)', style: TextStyle(color: AppTheme.textSecondary, fontSize: 14)),
                  ),
                ],
              ),
            ],

            if (hasResult) ...[
              _buildResultPanel(widget.result!),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: widget.onNext,
                  style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                  icon: const Icon(Icons.arrow_forward_rounded),
                  label: Text(widget.position < widget.total ? '다음 문제 풀기' : '세트 완료하기'),
                ),
              ),
            ],
          ],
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
          ? AppTheme.primary.withValues(alpha: 0.12)
          : disabled
              ? AppTheme.bg
              : AppTheme.surface,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          constraints: const BoxConstraints(minHeight: 54, minWidth: 64),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isPicked
                  ? AppTheme.primary
                  : disabled
                      ? AppTheme.hairline
                      : AppTheme.surfaceBorder,
              width: isPicked ? 1.5 : 1,
            ),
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
                    color: disabled ? AppTheme.textSecondary.withValues(alpha: 0.45) : AppTheme.primary,
                  ),
                ),
              Text(
                word,
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: disabled ? AppTheme.textSecondary.withValues(alpha: 0.45) : AppTheme.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAnswerInput(QuizQuestion q) {
    switch (q.questionType) {
      case 'mcq':
        final choices = q.choices ?? const [];
        return Column(
          children: List.generate(choices.length, (idx) {
            final choice = choices[idx];
            final selected = _selectedChoice == choice;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: widget.submitting
                    ? null
                    : () {
                        setState(() => _selectedChoice = choice);
                        widget.onSubmit(userAnswer: choice);
                      },
                child: Container(
                  width: double.infinity,
                  constraints: const BoxConstraints(minHeight: 56),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: selected ? AppTheme.primary.withValues(alpha: 0.10) : AppTheme.surfaceElevated,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: selected ? AppTheme.primary : AppTheme.surfaceBorder,
                      width: selected ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: selected ? AppTheme.primary : AppTheme.surface,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: selected ? AppTheme.primary : AppTheme.surfaceBorder),
                        ),
                        child: Text(
                          '${idx + 1}',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: selected ? Colors.white : AppTheme.textSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          choice,
                          style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        );

      case 'word_blocks':
        final blocks = q.wordBlocks ?? const [];
        final readings = q.wordBlockReadings ?? const {};
        final assembled = _pickedBlockIndices.map((i) => blocks[i]).join(' ');
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              constraints: const BoxConstraints(minHeight: 74),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.surfaceElevated,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.primary.withValues(alpha: 0.45)),
              ),
              child: _pickedBlockIndices.isEmpty
                  ? const Text(
                      '아래 단어 블록을 순서대로 탭해 문장을 완성하세요.',
                      style: TextStyle(color: AppTheme.textSecondary, fontSize: 14),
                    )
                  : Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: _pickedBlockIndices.map((idx) {
                        final word = blocks[idx];
                        return _buildWordBlockChip(
                          word: word,
                          reading: readings[word],
                          isPicked: true,
                          disabled: false,
                          onTap: () => setState(() => _pickedBlockIndices.remove(idx)),
                        );
                      }).toList(),
                    ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: List.generate(blocks.length, (i) {
                final word = blocks[i];
                final used = _pickedBlockIndices.contains(i);
                return _buildWordBlockChip(
                  word: word,
                  reading: readings[word],
                  isPicked: false,
                  disabled: used,
                  onTap: used ? null : () => setState(() => _pickedBlockIndices.add(i)),
                );
              }),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                OutlinedButton(
                  onPressed: _pickedBlockIndices.isEmpty ? null : () => setState(() => _pickedBlockIndices.clear()),
                  style: OutlinedButton.styleFrom(minimumSize: const Size(96, 54)),
                  child: const Text('초기화'),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: (_pickedBlockIndices.isEmpty || widget.submitting)
                        ? null
                        : () => widget.onSubmit(userAnswer: assembled),
                    style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(54)),
                    child: const Text('제출하기'),
                  ),
                ),
              ],
            ),
          ],
        );

      case 'listening':
        final choices = q.choices;
        if (choices != null && choices.isNotEmpty) {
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
                      minimumSize: const Size.fromHeight(54),
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                    ),
                    child: Text(choice, style: const TextStyle(fontSize: 15.5)),
                  ),
                ),
              );
            }).toList(),
          );
        }
        return _buildShortAnswerBox();

      case 'speaking':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ElevatedButton.icon(
              onPressed: widget.submitting ? null : _toggleMic,
              style: ElevatedButton.styleFrom(
                backgroundColor: _listeningMic ? AppTheme.danger : AppTheme.primary,
                minimumSize: const Size.fromHeight(56),
              ),
              icon: Icon(_listeningMic ? Icons.stop_rounded : Icons.mic_rounded),
              label: Text(_listeningMic ? '인식 중지' : '마이크로 말하기'),
            ),
            if (_sttHint != null) ...[
              const SizedBox(height: 8),
              Text(_sttHint!, style: const TextStyle(fontSize: 12.5, color: AppTheme.textSecondary)),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: _textController,
              decoration: const InputDecoration(
                labelText: '인식된 문장 (또는 직접 입력)',
                hintText: '마이크가 없으면 여기에 직접 입력하세요',
              ),
            ),
            if (q.subjectCode == 'English' && _textController.text.trim().isNotEmpty) ...[
              const SizedBox(height: 10),
              SpeakingDiffPreview(
                target: q.ttsText ?? q.prompt,
                spoken: _textController.text,
              ),
            ],
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: widget.submitting
                  ? null
                  : () {
                      final text = _textController.text.trim();
                      if (text.isEmpty) return;
                      widget.onSubmit(userAnswer: text, spokenTranscript: text);
                    },
              style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(54)),
              child: const Text('발화 채점 제출'),
            ),
          ],
        );

      case 'self_grade':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (q.subjectCode == 'Physics') ...[
              MathSymbolPalette(onInsert: _insertSymbol),
              const SizedBox(height: 10),
              TextField(
                controller: _textController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: '손풀이/메모 (선택 사항)',
                  hintText: '위 기호 버튼으로 |0⟩, |1⟩, ⊗ 등을 바로 넣을 수 있습니다.',
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (!_solutionRevealed)
              ElevatedButton.icon(
                onPressed: () => setState(() => _solutionRevealed = true),
                style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                icon: const Icon(Icons.visibility_rounded),
                label: const Text('정답 및 해설 보기'),
              )
            else ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceElevated,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.primary.withValues(alpha: 0.45)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '손풀이 모범 해설',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppTheme.primary),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      q.selfGradeSolution ?? q.offlineAnswer ?? '해설을 확인하고 스스로 채점하세요.',
                      style: const TextStyle(fontSize: 15, height: 1.55, color: AppTheme.textPrimary),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: AppTheme.danger, minimumSize: const Size.fromHeight(54)),
                      onPressed: widget.submitting ? null : () => widget.onSubmit(selfGrade: 'again'),
                      child: const Text('틀림'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: AppTheme.warning, minimumSize: const Size.fromHeight(54)),
                      onPressed: widget.submitting ? null : () => widget.onSubmit(selfGrade: 'hard'),
                      child: const Text('애매함'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: AppTheme.success, minimumSize: const Size.fromHeight(54)),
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

  Widget _buildShortAnswerBox() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.question.subjectCode == 'Physics') ...[
          MathSymbolPalette(onInsert: _insertSymbol),
          const SizedBox(height: 10),
        ],
        TextField(
          controller: _textController,
          decoration: const InputDecoration(
            labelText: '정답 입력',
            hintText: '여기에 답을 입력하세요',
          ),
          onSubmitted: (val) {
            if (val.trim().isNotEmpty && !widget.submitting) {
              widget.onSubmit(userAnswer: val.trim());
            }
          },
        ),
        const SizedBox(height: 12),
        ElevatedButton(
          onPressed: widget.submitting
              ? null
              : () {
                  final text = _textController.text.trim();
                  if (text.isEmpty) return;
                  widget.onSubmit(userAnswer: text);
                },
          style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(54)),
          child: const Text('제출하기'),
        ),
      ],
    );
  }

  Widget _buildResultPanel(QuizSubmitResult res) {
    final color = res.isCorrect ? AppTheme.success : AppTheme.danger;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color.withValues(alpha: 0.5)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(res.isCorrect ? Icons.check_circle_rounded : Icons.cancel_rounded, color: color),
                  const SizedBox(width: 8),
                  Text(
                    res.isCorrect ? '정답입니다!' : '아쉽네요, 오답입니다.',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16.5, color: color),
                  ),
                  const Spacer(),
                  Text('일치도 ${(res.similarityScore * 100).round()}%', style: const TextStyle(fontSize: 12.5, color: AppTheme.textSecondary)),
                ],
              ),
              const SizedBox(height: 10),
              Text('정답: ${res.correctAnswer}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5, color: AppTheme.textPrimary)),
              if (res.explanation.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(res.explanation, style: const TextStyle(fontSize: 13.5, height: 1.48, color: AppTheme.textSecondary)),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          key: const Key('history_reminder_card'),
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.warning.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.warning.withValues(alpha: 0.5)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.history_rounded, color: AppTheme.warning, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('과거 이력 리마인드', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppTheme.warning)),
                    const SizedBox(height: 4),
                    Text(res.historyReminder.message, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (res.references.isNotEmpty || (res.consensusNote?.trim().isNotEmpty ?? false)) ...[
          const SizedBox(height: 12),
          ReferencesCard(references: res.references, consensusNote: res.consensusNote),
        ],
      ],
    );
  }

  Widget _badge(String label, Color color, {Color? textColor}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: textColor ?? color),
      ),
    );
  }
}
