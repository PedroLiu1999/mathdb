import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../domain/models/math_field.dart';
import '../../../core/theme/mathdb_theme.dart';
import '../../../core/widgets/math_text.dart';
import '../../../core/widgets/mathdb_logo.dart';
import '../../../core/widgets/metadata_badges.dart';
import '../../shell/app_controller.dart';
import '../view_models/overview_view_model.dart';

class OverviewView extends StatelessWidget {
  const OverviewView({
    super.key,
    required this.viewModel,
    required this.controller,
  });

  final OverviewViewModel viewModel;
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final stats = viewModel.stats;
    final featured = viewModel.featuredBridges;
    final maxLevelCount = stats.byEducationLevel.values.fold<int>(
      1,
      (m, v) => v > m ? v : m,
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1180),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Editorial header
              Wrap(
                spacing: 12,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const MetadataPill(
                    label: '100% PROVENANCE VERIFIED',
                    accent: true,
                    leadingQed: true,
                  ),
                  MetadataPill(
                    label: '${stats.paperCount} OPEN-ACCESS PAPERS',
                    mono: true,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                'Literature-grounded mathematics knowledge base & cross-field bridge graph',
                style: Theme.of(context).textTheme.displaySmall,
              ),
              const SizedBox(height: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 740),
                child: Text(
                  'Browse ${_formatInt(stats.entryCount)} verified theories, theorems, conjectures, hypotheses, and open problems across 12 MSC2020 domains, from primary school to research frontier.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: context.secondaryTextColor,
                      ),
                ),
              ),
              const SizedBox(height: 24),

              // KPI strip
              LayoutBuilder(
                builder: (context, constraints) {
                  final kpis = [
                    _KpiItem(
                      label: 'Entries',
                      value: _formatInt(stats.entryCount),
                      sub: 'deduplicated records',
                      onTap: () => controller.setTab(AppTab.entries),
                    ),
                    _KpiItem(
                      label: 'Cross-field bridges',
                      value: _formatInt(stats.bridgeCount),
                      sub: '${stats.bridgesByOrigin['curated'] ?? 0} curated',
                      accent: true,
                      onTap: () => controller.setTab(AppTab.bridges),
                    ),
                    _KpiItem(
                      label: 'Resolved relations',
                      value: _formatInt(stats.resolvedRelationCount),
                      sub: 'entry-to-entry links',
                      onTap: () => controller.setTab(AppTab.pathFinder),
                    ),
                    _KpiItem(
                      label: 'Primary references',
                      value: _formatInt(stats.referenceCount),
                      sub: 'cited milestone works',
                      onTap: () => controller.setTab(AppTab.entries),
                    ),
                    _KpiItem(
                      label: 'Source papers',
                      value: _formatInt(stats.paperCount),
                      sub: 'arXiv & OpenAlex',
                      onTap: () => controller.setTab(AppTab.papers),
                    ),
                  ];
                  final crossCount = constraints.maxWidth >= 900
                      ? 5
                      : (constraints.maxWidth >= 560 ? 3 : 2);
                  return GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossCount,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      mainAxisExtent: 102,
                    ),
                    itemCount: kpis.length,
                    itemBuilder: (context, index) => _KpiCard(item: kpis[index]),
                  );
                },
              ),
              const SizedBox(height: 18),
              if (stats.courseCount > 0) ...[
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => controller.setTab(AppTab.courses),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: context.surfaceColor,
                      border: Border.all(
                        color: context.brandAccent.withValues(alpha: 0.45),
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 16,
                      runSpacing: 10,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.school_outlined,
                                size: 22, color: context.brandAccent),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Guided courses & worksheets',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                                Text(
                                  '${stats.courseCount} courses · ${stats.lessonCount} lessons · '
                                  '${stats.worksheetProblemCount} scaffolded problems with worked solutions',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        color: context.secondaryTextColor,
                                      ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        FilledButton.icon(
                          onPressed: () => controller.setTab(AppTab.courses),
                          icon: const Icon(Icons.arrow_forward, size: 16),
                          label: const Text('Start learning'),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 22),
              ],

              // Education Ladder
              _SectionHeader(
                title: 'Education ladder',
                subtitle: 'Click a tier to filter entries by curriculum level.',
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      for (final level in kEducationLevels) ...[
                        _BarRow(
                          label: humanizeToken(level),
                          count: stats.byEducationLevel[level] ?? 0,
                          maxCount: maxLevelCount,
                          isHighlight: level == 'research_frontier',
                          onTap: () => controller.openEntriesWithFilter(
                            educationLevel: level,
                          ),
                        ),
                        if (level != kEducationLevels.last)
                          const SizedBox(height: 10),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 28),

              // 12 MSC2020 Domains
              _SectionHeader(
                title: '12 MSC2020 domains',
                subtitle: 'Select a domain to filter entries.',
              ),
              const SizedBox(height: 12),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 290,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  mainAxisExtent: 96,
                ),
                itemCount: MathField.all.length,
                itemBuilder: (context, index) {
                  final field = MathField.all[index];
                  final count = stats.byField[field.name] ?? 0;
                  return _DomainCard(
                    field: field,
                    count: count,
                    onTap: () => controller.openEntriesWithFilter(
                      primaryField: field.name,
                    ),
                  );
                },
              ),
              const SizedBox(height: 28),

              // Status & Entry Type Summary Strip
              LayoutBuilder(
                builder: (context, constraints) {
                  final statusCard = _TokenSummaryCard(
                    title: 'By status',
                    counts: stats.byStatus,
                    onSelect: (token) =>
                        controller.openEntriesWithFilter(status: token),
                  );
                  final typeCard = _TokenSummaryCard(
                    title: 'By entry type',
                    counts: stats.byType,
                    onSelect: (token) =>
                        controller.openEntriesWithFilter(entryType: token),
                  );
                  if (constraints.maxWidth >= 720) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: statusCard),
                        const SizedBox(width: 12),
                        Expanded(child: typeCard),
                      ],
                    );
                  }
                  return Column(
                    children: [
                      statusCard,
                      const SizedBox(height: 12),
                      typeCard,
                    ],
                  );
                },
              ),
              const SizedBox(height: 28),

              // Featured Curated Bridges
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: _SectionHeader(
                      title: 'Curated bridges',
                      subtitle: 'Connections between entries in different domains, cited from source papers.',
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => controller.setTab(AppTab.bridges),
                    icon: const Icon(Icons.arrow_forward, size: 16),
                    label: const Text('Explore all'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 420,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  mainAxisExtent: 196,
                ),
                itemCount: featured.length,
                itemBuilder: (context, index) {
                  final bridge = featured[index];
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              FieldCodeBadge(code: bridge.sourceCode),
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 6),
                                child: Icon(
                                  Icons.sync_alt,
                                  size: 14,
                                  color: context.brandAccent,
                                ),
                              ),
                              FieldCodeBadge(
                                code: bridge.targetCode,
                                highlighted: true,
                              ),
                              const Spacer(),
                              MetadataPill(
                                label: humanizeToken(bridge.relationType),
                                accent: true,
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          InkWell(
                            onTap: () =>
                                controller.openEntryById(bridge.sourceEntryId),
                            child: MathText(
                              '${viewModel.entryName(bridge.sourceEntryId)} ↔ ${viewModel.entryName(bridge.targetEntryId)}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Expanded(
                            child: MathText(
                              bridge.mechanism,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              const QedSquare(size: 6),
                              const SizedBox(width: 6),
                              Text(
                                bridge.bridgeId,
                                style: mathDbMonoStyle(
                                  fontSize: 10.5,
                                  color: context.mutedTextColor,
                                ),
                              ),
                              const Spacer(),
                              if (bridge.sourcePaperUrl != null)
                                InkWell(
                                  onTap: () => launchUrl(
                                    Uri.parse(bridge.sourcePaperUrl!),
                                  ),
                                  child: Text(
                                    bridge.sourcePaperId ?? 'Source',
                                    style: mathDbMonoStyle(
                                      fontSize: 10.5,
                                      color: context.brandAccent,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 2),
        Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class _KpiItem {
  const _KpiItem({
    required this.label,
    required this.value,
    required this.sub,
    required this.onTap,
    this.accent = false,
  });

  final String label;
  final String value;
  final String sub;
  final VoidCallback onTap;
  final bool accent;
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({required this.item});

  final _KpiItem item;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: item.onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      item.label,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                  ),
                  if (item.accent) const QedSquare(size: 7),
                ],
              ),
              Text(
                item.value,
                style: mathDbMonoStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: item.accent ? context.brandAccent : context.inkColor,
                ),
              ),
              Text(
                item.sub,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 11.5,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BarRow extends StatelessWidget {
  const _BarRow({
    required this.label,
    required this.count,
    required this.maxCount,
    required this.onTap,
    this.isHighlight = false,
  });

  final String label;
  final int count;
  final int maxCount;
  final VoidCallback onTap;
  final bool isHighlight;

  @override
  Widget build(BuildContext context) {
    final ratio = maxCount > 0 ? (count / maxCount).clamp(0.0, 1.0) : 0.0;
    return InkWell(
      borderRadius: BorderRadius.circular(4),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
        child: Row(
          children: [
            SizedBox(
              width: 132,
              child: Text(
                label,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return Stack(
                    children: [
                      Container(
                        height: 10,
                        decoration: BoxDecoration(
                          color: context.subtleSurfaceColor,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      Container(
                        height: 10,
                        width: (constraints.maxWidth * ratio)
                            .clamp(count > 0 ? 4.0 : 0.0, constraints.maxWidth),
                        decoration: BoxDecoration(
                          color: isHighlight
                              ? context.brandAccent
                              : context.inkColor,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              width: 48,
              child: Text(
                _formatInt(count),
                textAlign: TextAlign.right,
                style: mathDbMonoStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: context.inkColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DomainCard extends StatelessWidget {
  const _DomainCard({
    required this.field,
    required this.count,
    required this.onTap,
  });

  final MathField field;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  FieldCodeBadge(code: field.code),
                  const Spacer(),
                  Text(
                    _formatInt(count),
                    style: mathDbMonoStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: context.inkColor,
                    ),
                  ),
                ],
              ),
              Text(
                field.shortName,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TokenSummaryCard extends StatelessWidget {
  const _TokenSummaryCard({
    required this.title,
    required this.counts,
    required this.onSelect,
  });

  final String title;
  final Map<String, int> counts;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final sorted = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final entry in sorted)
                  InkWell(
                    borderRadius: BorderRadius.circular(6),
                    onTap: () => onSelect(entry.key),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: context.subtleSurfaceColor,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: context.borderColor),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            humanizeToken(entry.key),
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: context.inkColor,
                                  fontWeight: FontWeight.w500,
                                ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '${entry.value}',
                            style: mathDbMonoStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: context.brandAccent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

String _formatInt(int value) {
  final s = value.toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) {
      buf.write(',');
    }
    buf.write(s[i]);
  }
  return buf.toString();
}
