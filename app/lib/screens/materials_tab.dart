import 'package:material_ui/material_ui.dart';
import '../models/api_models.dart';
import '../services/app_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/ime_safe_text_field.dart';
import '../widgets/ollama_setup_card.dart';

class MaterialsTab extends StatefulWidget {
  final AppController controller;

  const MaterialsTab({super.key, required this.controller});

  @override
  State<MaterialsTab> createState() => _MaterialsTabState();
}

class _MaterialsTabState extends State<MaterialsTab> {
  String _genSubject = 'Physics';
  String _genTheme = 'major_core';
  int _genCount = 3;
  int? _selectedMaterialId;
  int _selectedFormatIndex = 1; // default: 수식 · 양자회로 유도형
  int _selectedPipelineStep = 0;

  static const _formats = [
    (
      title: '코드 · 아키텍처\n다이어그램형',
      sub: 'CS · OS · 자료구조',
      subject: 'CS',
      theme: 'major_core',
    ),
    (
      title: '수식 · 양자회로\n유도형',
      sub: '물리 · 양자컴퓨팅',
      subject: 'Physics',
      theme: 'self_grade',
    ),
    (
      title: '오디오 파형 ·\n발화 채점형',
      sub: '영어 4스킬',
      subject: 'English',
      theme: 'vtuber_daily',
    ),
    (
      title: '한자 루비\n블록 조립형',
      sub: '일본어 회화·통판',
      subject: 'Japanese',
      theme: 'subculture_goods',
    ),
  ];

  void _selectFormat(int index) {
    final fmt = _formats[index];
    setState(() {
      _selectedFormatIndex = index;
      _genSubject = fmt.subject;
      _genTheme = fmt.theme;
    });
  }

  Future<void> _openAddMaterialDialog() async {
    final titleCtrl = TextEditingController();
    final contentCtrl = TextEditingController();
    String subject = _genSubject;

    final added = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text(
            '새 교재 / 강의 노트 등록',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          content: SizedBox(
            width: 520,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '과목 선택',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppTheme.textSecondary),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: const [
                      ('CS', '컴퓨터공학'),
                      ('Physics', '물리학'),
                      ('Quantum', '양자컴퓨터'),
                      ('Japanese', '일본어'),
                      ('English', '영어'),
                    ].map((s) {
                      final active = subject == s.$1;
                      return InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () => setDialogState(() => subject = s.$1),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: active ? const Color(0xFFEFF6FF) : AppTheme.surfaceElevated,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: active ? AppTheme.primary : AppTheme.surfaceBorder,
                              width: active ? 1.5 : 1,
                            ),
                          ),
                          child: Text(
                            s.$2,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: active ? AppTheme.primary : AppTheme.textSecondary,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  ImeSafeTextField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(
                      labelText: '제목 (예: 양자컴퓨팅 노트 Ch.3 — 큐비트와 양자 게이트.md)',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: contentCtrl,
                    maxLines: 6,
                    decoration: const InputDecoration(
                      labelText: '핵심 내용 / 마크다운 노트 붙여넣기',
                      alignLabelWithHint: true,
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('취소'),
            ),
            ElevatedButton.icon(
              onPressed: () async {
                final title = titleCtrl.text.trim();
                final content = contentCtrl.text.trim();
                if (title.isEmpty || content.isEmpty) return;
                final ok = await widget.controller.addMaterial(
                  subjectCode: subject,
                  title: title,
                  content: content,
                );
                if (ctx.mounted) Navigator.of(ctx).pop(ok);
              },
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('교재 등록'),
            ),
          ],
        ),
      ),
    );

    titleCtrl.dispose();
    contentCtrl.dispose();
    if (!mounted || added == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(added ? '교재 노트가 등록되었습니다.' : '저장 실패: 백엔드 연결을 확인하세요.')),
    );
  }

  Future<void> _triggerGenerate() async {
    final result = await widget.controller.generateBatch(
      subjectCode: _genSubject,
      materialId: _selectedMaterialId,
      count: _genCount,
      theme: _genTheme,
    );
    if (!mounted) return;
    final msg = result.ok
        ? '후보 ${result.candidatesChecked}개 중 검증 통과 ${result.inserted}개 등록 · 출처 미달 ${result.rejectedCount}개 자동 제외'
        : (result.errorMessage ?? '문제 생성에 실패했습니다.');
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final materials = widget.controller.materials;
    StudyMaterial? selectedMaterial;
    if (materials.isNotEmpty) {
      selectedMaterial = materials.firstWhere(
        (m) => m.id == _selectedMaterialId,
        orElse: () => materials.first,
      );
      _selectedMaterialId ??= selectedMaterial.id;
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final isPc = constraints.maxWidth >= 900;

        if (!isPc) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildMobileHeader(),
                const SizedBox(height: 12),
                _buildGeneratorCard(selectedMaterial, isPc: false),
                const SizedBox(height: 12),
                _buildVerificationSection(isPc: false),
                const SizedBox(height: 14),
                _buildLibraryHeader(materials.length),
                const SizedBox(height: 8),
                _buildLibraryList(materials, selectedMaterial, scrollable: false),
                const SizedBox(height: 12),
                _buildLibrarySummary(materials.length),
              ],
            ),
          );
        }

        return Container(
          width: constraints.maxWidth,
          height: constraints.maxHeight,
          margin: const EdgeInsets.fromLTRB(6, 14, 14, 14),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFDCE3EC)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              _buildPcHeader(),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        width: 340,
                        child: Container(
                          padding: const EdgeInsets.only(right: 18),
                          decoration: const BoxDecoration(
                            border: Border(right: BorderSide(color: AppTheme.hairline)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildLibraryHeader(materials.length),
                              const SizedBox(height: 12),
                              Expanded(
                                child: _buildLibraryList(materials, selectedMaterial, scrollable: true),
                              ),
                              const SizedBox(height: 12),
                              _buildLibrarySummary(materials.length),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildGeneratorCard(selectedMaterial, isPc: true),
                            const SizedBox(height: 14),
                            Expanded(
                              child: _buildVerificationSection(isPc: true),
                            ),
                            _buildBottomStatusBar(),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPcHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppTheme.hairline)),
      ),
      child: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '교재 · AI 문제 생성 스튜디오',
                  style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: AppTheme.textPrimary, letterSpacing: -0.4),
                ),
                SizedBox(height: 3),
                Text(
                  '내 학습 자료 청크를 로컬 LLM(Ollama)에 주입하고 독립 출처 3곳+ 교차 검증을 통과한 문제만 출제합니다',
                  style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          ElevatedButton.icon(
            onPressed: _openAddMaterialDialog,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            icon: const Icon(Icons.add_rounded, size: 18, color: Colors.white),
            label: const Text('+ 새 교재 업로드 (.md / 노트 추가)', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileHeader() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFDCE3EC)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '교재 · AI 문제 생성 스튜디오',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
          ),
          const SizedBox(height: 4),
          const Text(
            '로컬 LLM(Ollama) 생성 후 독립 출처 3곳+ 교차 검증을 통과한 문제만 출제합니다.',
            style: TextStyle(fontSize: 12.5, color: AppTheme.textSecondary, height: 1.4),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              onPressed: _openAddMaterialDialog,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              icon: const Icon(Icons.add_rounded, color: Colors.white),
              label: const Text('+ 새 교재 업로드 (.md / 노트 추가)'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLibraryHeader(int count) {
    return Row(
      children: [
        const Expanded(
          child: Text(
            '등록된 학습 자료 라이브러리',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
          ),
        ),
        Text(
          '$count개 등록',
          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF64748B)),
        ),
        const SizedBox(width: 4),
        IconButton(
          onPressed: widget.controller.loadMaterials,
          tooltip: '목록 새로고침',
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          padding: EdgeInsets.zero,
          icon: const Icon(Icons.refresh_rounded, size: 18, color: AppTheme.textSecondary),
        ),
      ],
    );
  }

  Widget _buildLibraryList(
    List<StudyMaterial> materials,
    StudyMaterial? selected, {
    required bool scrollable,
  }) {
    if (widget.controller.loadingMaterials) {
      return const Center(
        child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()),
      );
    }

    if (materials.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppTheme.surfaceElevated,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppTheme.hairline),
        ),
        child: const Text(
          '등록된 교재가 없습니다.\n상단의 [+ 새 교재 업로드] 버튼으로 전공 노트를 추가해 보세요.',
          style: TextStyle(fontSize: 13, color: AppTheme.textSecondary, height: 1.5),
        ),
      );
    }

    Widget itemBuilder(StudyMaterial m) {
      final isSelected = selected?.id == m.id;
      final chunkEst = (m.content.length / 180).ceil().clamp(1, 999);
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => setState(() {
            _selectedMaterialId = m.id;
            _genSubject = m.subjectCode;
          }),
          child: Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: isSelected ? const Color(0xFFEFF6FF) : AppTheme.surfaceElevated,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isSelected ? AppTheme.primary : AppTheme.hairline,
                width: isSelected ? 1.5 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.description_outlined,
                      size: 16,
                      color: isSelected ? AppTheme.primary : const Color(0xFF64748B),
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        m.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: isSelected ? AppTheme.textPrimary : AppTheme.textPrimary,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: isSelected ? const Color(0xFFDBEAFE) : AppTheme.surface,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: isSelected ? const Color(0xFFBFDBFE) : AppTheme.hairline,
                        ),
                      ),
                      child: Text(
                        subjectLabel(m.subjectCode),
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: isSelected ? AppTheme.primary : AppTheme.textSecondary,
                        ),
                      ),
                    ),
                    Text(
                      '$chunkEst청크 · ${m.content.length}자',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textSecondary),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (!scrollable) {
      return Column(children: materials.map(itemBuilder).toList());
    }
    return ListView.builder(
      itemCount: materials.length,
      itemBuilder: (_, i) => itemBuilder(materials[i]),
    );
  }

  Widget _buildLibrarySummary(int count) {
    final c = widget.controller;
    final kb = (c.packBytes / 1024).toStringAsFixed(1);
    final verifiedCount = c.health?.questionCount ?? c.packCount;

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.hairline),
      ),
      child: Column(
        children: [
          _summaryRow('전체 등록 교재', '$count개', AppTheme.textPrimary),
          const SizedBox(height: 6),
          _summaryRow('교차 검증 통과 문제', '$verifiedCount문항', AppTheme.textPrimary),
          const SizedBox(height: 6),
          _summaryRow('독립 출처 기준', '3곳+', AppTheme.success),
          const SizedBox(height: 6),
          _summaryRow('오프라인 팩 크기', '$kb KB', AppTheme.textPrimary),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, String value, Color valueColor) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppTheme.textSecondary)),
        Text(value, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: valueColor)),
      ],
    );
  }

  Widget _buildGeneratorCard(StudyMaterial? selectedMaterial, {required bool isPc}) {
    final model = widget.controller.settings.ollamaModel;
    final ollamaReady = widget.controller.ollamaStatus.isReady;

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.surfaceBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.verified_user_outlined, size: 17, color: AppTheme.primary),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      ollamaReady
                          ? 'Ollama ($model, keep_alive=0) + 복수 출처 교차 검증 생성기'
                          : 'Ollama ($model) + 복수 출처 교차 검증 생성기',
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
                    ),
                  ),
                ],
              ),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => showOllamaGpuRecommenderDialog(context, widget.controller),
                    style: OutlinedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      foregroundColor: AppTheme.primary,
                      backgroundColor: Colors.white,
                      side: const BorderSide(color: Color(0xFFBFDBFE)),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    ),
                    icon: const Icon(Icons.memory_rounded, size: 14),
                    label: const Text('GPU 맞춤 모델 추천 · 변경', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: ollamaReady ? const Color(0xFFECFDF5) : const Color(0xFFFFFBEB),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: ollamaReady ? const Color(0xFFA7F3D0) : const Color(0xFFFDE68A),
                      ),
                    ),
                    child: Text(
                      ollamaReady ? 'VRAM 즉시 반환 활성' : 'Ollama 준비 필요',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: ollamaReady ? AppTheme.success : AppTheme.warningDark,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (!ollamaReady) ...[
            const SizedBox(height: 10),
            OllamaSetupCard(controller: widget.controller, compact: true),
          ],
          const SizedBox(height: 12),
          if (isPc)
            Row(
              children: List.generate(_formats.length, (i) {
                final f = _formats[i];
                final active = _selectedFormatIndex == i;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(right: i < _formats.length - 1 ? 8 : 0),
                    child: _FormatTile(
                      title: f.title,
                      sub: f.sub,
                      active: active,
                      onTap: () => _selectFormat(i),
                    ),
                  ),
                );
              }),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: 2.0,
              ),
              itemCount: _formats.length,
              itemBuilder: (_, i) {
                final f = _formats[i];
                return _FormatTile(
                  title: f.title,
                  sub: f.sub,
                  active: _selectedFormatIndex == i,
                  onTap: () => _selectFormat(i),
                );
              },
            ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 14,
            runSpacing: 10,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Wrap(
                spacing: 14,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    '대상 자료: ${selectedMaterial?.title ?? '자유 주제'}',
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        '후보 수: ',
                        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppTheme.textSecondary),
                      ),
                      DropdownButton<int>(
                        value: const [3, 5, 6, 8, 10].contains(_genCount) ? _genCount : 6,
                        isDense: true,
                        underline: const SizedBox.shrink(),
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppTheme.primary),
                        items: const [3, 5, 6, 8, 10]
                            .map((c) => DropdownMenuItem(value: c, child: Text('$c문항')))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _genCount = v);
                        },
                      ),
                    ],
                  ),
                  const Text(
                    '차단 규칙: 독립 출처 3곳+ 일치 강제',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppTheme.textSecondary),
                  ),
                ],
              ),
              SizedBox(
                height: isPc ? 44 : 52,
                child: ElevatedButton.icon(
                  onPressed: widget.controller.generatingBatch ? null : _triggerGenerate,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  icon: widget.controller.generatingBatch
                      ? const SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.bolt_rounded, size: 18, color: Colors.white),
                  label: Text(
                    widget.controller.generatingBatch ? '검증 생성 중...' : '검증 생성 실행',
                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildVerificationSection({required bool isPc}) {
    final res = widget.controller.lastBatchResult;
    final materials = widget.controller.materials;
    final selectedMat = materials.isNotEmpty
        ? materials.firstWhere((m) => m.id == _selectedMaterialId, orElse: () => materials.first)
        : null;
    final c = widget.controller;
    final gpu = c.ollamaStatus.gpuInfo;
    final sourcesForSubject = switch (_genSubject) {
      'CS' => 'Wikipedia·Wikidata(통합 1곳) · OpenAlex · OpenLibrary · arXiv · Crossref · MDN',
      'Physics' => 'Wikipedia·Wikidata(통합 1곳) · OpenAlex · OpenLibrary · arXiv · Crossref',
      'Quantum' => 'IBM Quantum/Qiskit · Wikipedia·Wikidata(통합 1곳) · OpenAlex · OpenLibrary · arXiv',
      'Japanese' => 'Jisho(JMdict) · Wiktionary(JA) · Wikipedia·Wikidata(통합 1곳) · Tatoeba',
      _ => 'Free Dictionary · Wiktionary(EN) · Datamuse · Tatoeba · Wikipedia·Wikidata(통합 1곳)',
    };

    final stepInspector = Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFDBEAFE)),
      ),
      child: switch (_selectedPipelineStep) {
        0 => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    selectedMat != null
                        ? '선택 교재: ${selectedMat.title}'
                        : '선택 교재 없음 (자유 주제 모드)',
                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
                  ),
                  _statusPill(
                    subjectLabel(selectedMat?.subjectCode ?? _genSubject),
                    AppTheme.primary,
                    const Color(0xFFEFF6FF),
                    const Color(0xFFBFDBFE),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                selectedMat != null
                    ? '분량: ${selectedMat.content.length}자 · 청크 약 ${((selectedMat.content.length / 400).ceil()).clamp(1, 99)}개'
                    : '왼쪽 목록에서 교재를 선택하거나 새 강의 노트를 추가하면 해당 개념 위주로 출제합니다.',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textSecondary),
              ),
              if (selectedMat != null) ...[
                const SizedBox(height: 6),
                Text(
                  selectedMat.content,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12.5, color: Color(0xFF334155), height: 1.4),
                ),
              ],
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _openAddMaterialDialog,
                style: OutlinedButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  foregroundColor: AppTheme.primary,
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: Color(0xFF93C5FD)),
                ),
                icon: const Icon(Icons.add_rounded, size: 16),
                label: const Text('+ 새 교재 노트 추가', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
              ),
            ],
          ),
        1 => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '활성 모델: ${c.settings.ollamaModel}'
                '${gpu != null && gpu.detected ? " · ${gpu.gpuName} (${gpu.vramDisplayGb})" : ""}',
                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
              ),
              const SizedBox(height: 6),
              Text(
                c.ollamaStatus.isReady
                    ? '✓ think=false 고속 추론 모드 활성 · 배치 완료 직후 keep_alive=0으로 VRAM 0 MB 즉시 반환'
                    : 'Ollama 서버 또는 모델이 준비되지 않았습니다. 아래 버튼으로 GPU 맞춤 모델을 설치·실행하세요.',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: c.ollamaStatus.isReady ? const Color(0xFF047857) : AppTheme.warningDark,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => showOllamaGpuRecommenderDialog(context, c),
                style: OutlinedButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  foregroundColor: AppTheme.primary,
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: Color(0xFF93C5FD)),
                ),
                icon: const Icon(Icons.memory_rounded, size: 15),
                label: const Text('GPU 맞춤 모델 변경', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
              ),
            ],
          ),
        2 => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${subjectLabel(_genSubject)} 독립 출처 교차 검증 API',
                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
              ),
              const SizedBox(height: 6),
              Text(
                sourcesForSubject,
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppTheme.primary, height: 1.4),
              ),
              const SizedBox(height: 6),
              const Text(
                '규칙: 모든 언어판 Wikipedia와 Wikidata는 1곳으로 통합 집계하며, 최소 3곳 이상의 독립 출처가 일치하는 문항만 통과합니다.',
                style: TextStyle(fontSize: 12, color: AppTheme.textSecondary, height: 1.4),
              ),
            ],
          ),
        _ => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '할루시네이션 차단 · 자동 폐기 게이트',
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
              ),
              const SizedBox(height: 6),
              const Text(
                '독립 출처 3곳 미달 또는 정답/선지 불일치 문항은 DB에 저장하지 않고 즉시 폐기하며, 폐기 사유 리포트를 아래에 투명하게 기록합니다.',
                style: TextStyle(fontSize: 12, color: AppTheme.textSecondary, height: 1.4),
              ),
              const SizedBox(height: 10),
              ElevatedButton.icon(
                onPressed: c.generatingBatch ? null : _triggerGenerate,
                style: ElevatedButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  backgroundColor: AppTheme.primary,
                  foregroundColor: Colors.white,
                ),
                icon: const Icon(Icons.bolt_rounded, size: 16, color: Colors.white),
                label: Text(
                  '지금 $_genCount문항 검증 생성 실행',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
      },
    );

    final pipelineBar = Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var i = 0; i < 4; i++)
          _PipelineStep(
            key: Key('pipeline_step_$i'),
            num: '${i + 1}',
            label: const [
              '교재 청크 추출',
              'Ollama 후보 생성',
              '독립 출처 3곳+ 교차 검증',
              '미달 문항 자동 폐기',
            ][i],
            active: _selectedPipelineStep == i,
            onTap: () => setState(() => _selectedPipelineStep = i),
          ),
      ],
    );

    if (res == null) {
      final waitingContent = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: const Color(0xFFECFDF5),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFA7F3D0)),
            ),
            child: const Row(
              children: [
                Icon(Icons.verified_rounded, color: AppTheme.success, size: 20),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '할루시네이션 차단 검증 대기 중: [검증 생성 실행]을 누르면 후보 생성 → 독립 출처(3곳+) 교차 대조 → 통과/폐기 리포트가 이곳에 표시됩니다.',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF065F46), height: 1.4),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          pipelineBar,
          const SizedBox(height: 12),
          stepInspector,
        ],
      );

      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.hairline),
        ),
        child: isPc
            ? Align(
                alignment: Alignment.topLeft,
                child: SingleChildScrollView(child: waitingContent),
              )
            : waitingContent,
      );
    }

    final total = res.candidatesChecked > 0
        ? res.candidatesChecked
        : (res.inserted + res.rejectedCount).clamp(1, 999);
    final passFlex = res.inserted.clamp(0, total);
    final failFlex = res.rejectedCount.clamp(0, total);
    final isOk = res.ok;

    final reportContent = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        pipelineBar,
        const SizedBox(height: 10),
        stepInspector,
        const SizedBox(height: 12),
        ClipRRect(
          key: const Key('batch_verification_report'),
          borderRadius: BorderRadius.circular(10),
          child: Container(
            decoration: BoxDecoration(
              color: isOk ? const Color(0xFFECFDF5) : const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: isOk ? const Color(0xFFA7F3D0) : const Color(0xFFFECACA)),
            ),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(width: 4, color: isOk ? AppTheme.success : AppTheme.danger),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                      isOk
                          ? '할루시네이션 차단 검증 결과: 후보 ${res.candidatesChecked}문항 → 복수 출처 일치 통과 ${res.inserted}문항 등록 · 출처 미확인 ${res.rejectedCount}문항 자동 폐기'
                          : (res.errorMessage ?? '문제 생성 실패'),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: isOk ? const Color(0xFF065F46) : const Color(0xFF991B1B),
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      isOk
                          ? '검증 소스: OpenStax · Qiskit · Wikipedia·Wikidata (통합 1곳) · OpenAlex · OpenLibrary · 내 등록 교재'
                          : 'Ollama 서버 실행 여부와 네트워크 연결을 확인한 뒤 다시 시도하세요.',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isOk ? const Color(0xFF047857) : const Color(0xFFB91C1C),
                      ),
                    ),
                  ],
                ),
              ),
              if (isOk && (passFlex > 0 || failFlex > 0)) ...[
                const SizedBox(width: 14),
                SizedBox(
                  width: 160,
                  height: 10,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(5),
                    child: Row(
                      children: [
                        if (passFlex > 0) Expanded(flex: passFlex, child: Container(color: AppTheme.success)),
                        if (failFlex > 0) Expanded(flex: failFlex, child: Container(color: AppTheme.danger)),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        if (isOk && res.inserted > 0)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: AppTheme.hairline),
            ),
            child: Row(
              children: [
                _statusPill('✓ 통과', AppTheme.success, const Color(0xFFECFDF5), const Color(0xFFA7F3D0)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${subjectLabel(_genSubject)} 검증 통과 문항 ${res.inserted}건 DB 등록 완료',
                        style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '모델 ${res.model.isEmpty ? widget.controller.settings.ollamaModel : res.model} · 복수 출처 교차 일치 확인 완료',
                        style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                      ),
                    ],
                  ),
                ),
                const Text(
                  '3곳+ 일치',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppTheme.success),
                ),
              ],
            ),
          ),
        ...res.rejectedItems.map(
          (item) => Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: const Color(0xFFFECACA)),
            ),
            child: Row(
              children: [
                _statusPill('✕ 폐기', AppTheme.danger, Colors.white, const Color(0xFFFECACA)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.topic,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF991B1B),
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.reason,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFFB91C1C)),
                      ),
                    ],
                  ),
                ),
                const Text(
                  'DB 등록 차단',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: Color(0xFF991B1B)),
                ),
              ],
            ),
          ),
        ),
      ],
    );

    if (!isPc) return reportContent;
    return SingleChildScrollView(child: reportContent);
  }

  Widget _statusPill(String text, Color fg, Color bg, Color border) {
    return Container(
      width: 68,
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 6),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: border),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: fg),
      ),
    );
  }

  Widget _buildBottomStatusBar() {
    final c = widget.controller;
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.only(top: 10),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppTheme.hairline)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            '오프라인 팩 동기화 대상: ${c.packCount}문항 (${(c.packBytes / 1024).toStringAsFixed(1)} KB)',
            style: const TextStyle(fontSize: 12.5, color: Color(0xFF64748B), fontWeight: FontWeight.w600),
          ),
          Text(
            c.generatingBatch
                ? '로컬 Ollama 생성 중...'
                : (c.ollamaStatus.isReady
                    ? 'keep_alive=0 · VRAM 0 MB 점유'
                    : 'Ollama 미연결 · 위 설치 가이드를 확인하세요'),
            style: TextStyle(
              fontSize: 12.5,
              color: c.ollamaStatus.isReady ? AppTheme.primary : AppTheme.warningDark,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _FormatTile extends StatelessWidget {
  final String title;
  final String sub;
  final bool active;
  final VoidCallback onTap;

  const _FormatTile({
    required this.title,
    required this.sub,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(9),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: active ? Colors.white : AppTheme.surface,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: active ? AppTheme.primary : AppTheme.surfaceBorder,
            width: active ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                height: 1.25,
                color: active ? AppTheme.primary : AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              sub,
              style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B), fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

class _PipelineStep extends StatelessWidget {
  final String num;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _PipelineStep({
    super.key,
    required this.num,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active ? const Color(0xFFEFF6FF) : AppTheme.surfaceElevated,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: active ? AppTheme.primary : AppTheme.hairline,
              width: active ? 1.4 : 1.0,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 20,
                height: 20,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: active ? AppTheme.primary : const Color(0xFFEFF6FF),
                  shape: BoxShape.circle,
                ),
                child: Text(
                  num,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: active ? Colors.white : AppTheme.primary,
                  ),
                ),
              ),
              const SizedBox(width: 7),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: active ? AppTheme.primary : AppTheme.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
