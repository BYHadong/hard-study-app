import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../models/api_models.dart';
import '../services/external_url_opener.dart';
import '../theme/app_theme.dart';

class ReferencesCard extends StatelessWidget {
  final List<SourceReference> references;
  final String? consensusNote;
  final String title;

  const ReferencesCard({
    super.key,
    required this.references,
    this.consensusNote,
    this.title = '검증된 복수 출처 & 일치 근거',
  });

  @override
  Widget build(BuildContext context) {
    final hasConsensus = consensusNote != null && consensusNote!.trim().isNotEmpty;
    if (references.isEmpty && !hasConsensus) {
      return const SizedBox.shrink();
    }

    return Container(
      key: const Key('verified_references_card'),
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.secondary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.secondary.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.verified_rounded, color: AppTheme.secondary, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.secondary,
                  ),
                ),
              ),
              if (references.isNotEmpty)
                Text(
                  '${references.length}곳 일치',
                  style: const TextStyle(fontSize: 11.5, color: AppTheme.textSecondary, fontWeight: FontWeight.w700),
                ),
            ],
          ),
          if (hasConsensus) ...[
            const SizedBox(height: 8),
            Text(
              consensusNote!,
              style: const TextStyle(fontSize: 13.5, height: 1.48, color: AppTheme.textPrimary),
            ),
          ],
          if (references.isNotEmpty) ...[
            const SizedBox(height: 12),
            ...references.map((ref) => _ReferenceTile(reference: ref)),
          ],
        ],
      ),
    );
  }
}

class _ReferenceTile extends StatelessWidget {
  final SourceReference reference;

  const _ReferenceTile({required this.reference});

  @override
  Widget build(BuildContext context) {
    final canOpen = ExternalUrlOpener.isAllowedUrl(reference.url);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.surfaceBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '[${reference.provider}] ${reference.title}',
            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
          ),
          if (reference.snippet.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              reference.snippet,
              style: const TextStyle(fontSize: 12.5, height: 1.45, color: AppTheme.textSecondary),
            ),
          ],
          if (canOpen) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                OutlinedButton.icon(
                  onPressed: () async {
                    final opened = await ExternalUrlOpener.openUrl(reference.url);
                    if (!opened && context.mounted) {
                      await Clipboard.setData(ClipboardData(text: reference.url));
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('브라우저를 열 수 없어 링크를 클립보드에 복사했습니다.')),
                      );
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 36),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  ),
                  icon: const Icon(Icons.open_in_new_rounded, size: 14),
                  label: const Text('원문 열기', style: TextStyle(fontSize: 12)),
                ),
                TextButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: reference.url));
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('출처 링크가 복사되었습니다.')),
                    );
                  },
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, 36),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  ),
                  icon: const Icon(Icons.copy_rounded, size: 14),
                  label: const Text('링크 복사', style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
