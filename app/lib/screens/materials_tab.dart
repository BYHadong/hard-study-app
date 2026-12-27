import 'package:material_ui/material_ui.dart';
import '../models/api_models.dart';
import '../services/app_controller.dart';
import '../theme/app_theme.dart';

class MaterialsTab extends StatefulWidget {
  final AppController controller;

  const MaterialsTab({super.key, required this.controller});

  @override
  State<MaterialsTab> createState() => _MaterialsTabState();
}

class _MaterialsTabState extends State<MaterialsTab> {
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  String _materialSubject = 'CS';
  String _genSubject = 'Japanese';
  String _genTheme = 'vtuber_daily';
  int _genCount = 5;
  int? _selectedMaterialId;

  static const _themes = [
    ('vtuber_daily', '버튜버·일상 회화'),
    ('subculture_goods', '굿즈·서브컬처'),
    ('major_core', '전공 핵심'),
    ('self_grade', '물리 손풀이'),
  ];

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _submitMaterial() async {
    final title = _titleController.text.trim();
    final content = _contentController.text.trim();
    if (title.isEmpty || content.isEmpty) return;
    final ok = await widget.controller.addMaterial(
      subjectCode: _materialSubject,
      title: title,
      content: content,
    );
    if (!mounted) return;
    if (ok) {
      _titleController.clear();
      _contentController.clear();
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(ok ? '교재 노트가 저장되었습니다.' : '저장 실패: 백엔드 연결을 확인하세요.')),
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
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 960;
        final pad = isWide ? 28.0 : 16.0;

        return SingleChildScrollView(
          padding: EdgeInsets.all(pad),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1680),
              child: isWide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 6, child: _buildLeftPane()),
                        const SizedBox(width: 24),
                        Expanded(flex: 5, child: _buildRightLibrary()),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildLeftPane(),
                        const SizedBox(height: 20),
                        _buildRightLibrary(),
                      ],
                    ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildLeftPane() {
    final materials = widget.controller.materials;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.auto_awesome_rounded, color: AppTheme.primaryBright),
                    SizedBox(width: 8),
                    Text(
                      'AI 문제 일괄 생성 (PC Ollama)',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '모델: ${widget.controller.settings.ollamaModel} · 생성 직후 GPU VRAM을 즉시 반환합니다 (keep_alive=0).',
                  style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.secondary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.secondary.withValues(alpha: 0.45)),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.verified_user_rounded, size: 18, color: AppTheme.secondary),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '독립 출처 3곳 이상(위키피디아 전 언어 1곳 통합) 교차 검증 게이트: 출처가 확인되지 않거나 내용이 불일치하는 AI 문제는 자동으로 폐기됩니다.',
                          style: TextStyle(fontSize: 12.5, height: 1.45, color: AppTheme.textPrimary),
                        ),
                      ),
                    ],
                  ),
                ),
                if (widget.controller.lastBatchResult != null) ...[
                  const SizedBox(height: 12),
                  _buildBatchReport(widget.controller.lastBatchResult!),
                ],
                const SizedBox(height: 16),
                Wrap(
                  spacing: 14,
                  runSpacing: 12,
                  children: [
                    DropdownButton<String>(
                      value: _genSubject,
                      items: const [
                        DropdownMenuItem(value: 'Japanese', child: Text('일본어')),
                        DropdownMenuItem(value: 'English', child: Text('영어')),
                        DropdownMenuItem(value: 'CS', child: Text('컴퓨터공학')),
                        DropdownMenuItem(value: 'Physics', child: Text('물리학')),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => _genSubject = v);
                      },
                    ),
                    DropdownButton<String>(
                      value: _genTheme,
                      items: _themes
                          .map((t) => DropdownMenuItem(value: t.$1, child: Text(t.$2)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _genTheme = v);
                      },
                    ),
                    DropdownButton<int>(
                      value: _genCount,
                      items: const [3, 5, 8, 10]
                          .map((c) => DropdownMenuItem(value: c, child: Text('$c문제')))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _genCount = v);
                      },
                    ),
                  ],
                ),
                if (materials.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int?>(
                    initialValue: _selectedMaterialId,
                    decoration: const InputDecoration(labelText: '기반 교재 선택 (선택 사항)'),
                    items: [
                      const DropdownMenuItem<int?>(value: null, child: Text('자유 주제 / 기본 팩')),
                      ...materials.map(
                        (m) => DropdownMenuItem<int?>(
                          value: m.id,
                          child: Text('[${subjectLabel(m.subjectCode)}] ${m.title}'),
                        ),
                      ),
                    ],
                    onChanged: (v) => setState(() => _selectedMaterialId = v),
                  ),
                ],
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: widget.controller.generatingBatch ? null : _triggerGenerate,
                    style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(54)),
                    icon: widget.controller.generatingBatch
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.bolt_rounded),
                    label: Text(
                      widget.controller.generatingBatch ? 'AI 문제 생성 중...' : 'Ollama로 문제 생성하기',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '교재 / 강의 노트 추가',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                DropdownButton<String>(
                  value: _materialSubject,
                  items: const [
                    DropdownMenuItem(value: 'CS', child: Text('컴퓨터공학')),
                    DropdownMenuItem(value: 'Physics', child: Text('물리학')),
                    DropdownMenuItem(value: 'Japanese', child: Text('일본어')),
                    DropdownMenuItem(value: 'English', child: Text('영어')),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _materialSubject = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _titleController,
                  decoration: const InputDecoration(
                    labelText: '제목 (예: 운영체제 3장 데드락)',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _contentController,
                  maxLines: 5,
                  decoration: const InputDecoration(
                    labelText: '핵심 내용 / 메모 붙여넣기',
                  ),
                ),
                const SizedBox(height: 14),
                ElevatedButton.icon(
                  onPressed: _submitMaterial,
                  style: ElevatedButton.styleFrom(minimumSize: const Size(160, 52)),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('교재 등록'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBatchReport(BatchGenerateResult res) {
    final accent = res.ok ? AppTheme.success : AppTheme.danger;
    return Container(
      key: const Key('batch_verification_report'),
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            res.ok
                ? '검증 리포트: 후보 ${res.candidatesChecked}개 중 검증 통과 ${res.inserted}개 등록 · 출처 미달 ${res.rejectedCount}개 자동 제외'
                : (res.errorMessage ?? '생성 실패'),
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: accent),
          ),
          if (res.rejectedItems.isNotEmpty) ...[
            const SizedBox(height: 8),
            ...res.rejectedItems.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  '• ${item.topic}: ${item.reason}',
                  style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRightLibrary() {
    final materials = widget.controller.materials;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '등록된 교재 라이브러리 (${materials.length})',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            IconButton(
              onPressed: widget.controller.loadMaterials,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (widget.controller.loadingMaterials)
          const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator()))
        else if (materials.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                '아직 등록된 교재가 없습니다. 왼쪽에서 전공 노트를 추가해 보세요.',
                style: TextStyle(color: AppTheme.textSecondary),
              ),
            ),
          )
        else
          ...materials.map(
            (m) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Chip(
                            label: Text(subjectLabel(m.subjectCode)),
                            visualDensity: VisualDensity.compact,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              m.title,
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        m.content,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: AppTheme.textSecondary, height: 1.45),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
