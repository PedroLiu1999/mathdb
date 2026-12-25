import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../domain/models/math_entry.dart';
import '../../../core/theme/mathdb_theme.dart';
import '../../../core/widgets/math_text.dart';
import '../../../core/widgets/mathdb_logo.dart';
import '../../../core/widgets/metadata_badges.dart';
import '../../shell/app_controller.dart';
import '../view_models/entries_view_model.dart';

class EntryDetailPanel extends StatelessWidget {
  const EntryDetailPanel({
    super.key,
    required this.entry,
    required this.viewModel,
    required this.controller,
    this.showBackButton = false,
  });

  final MathEntry entry;
  final EntriesViewModel viewModel;
  final AppController controller;
  final bool showBackButton;

  @override
  Widget build(BuildContext context) {
    final bridges = viewModel.bridgesFor(entry.entryId);
    final outgoing = viewModel.outgoingFor(entry.entryId);
    final incoming = viewModel.incomingFor(entry.entryId);
    final refs = viewModel.referencesFor(entry.entryId);
    final sources = viewModel.sourcesFor(entry.entryId);
    final courses = controller.repository.getCoursesForEntry(entry.entryId);

    return ColoredBox(
      color: context.surfaceColor,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (showBackButton) ...[
              TextButton.icon(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.arrow_back, size: 16),
                label: const Text('Back to entries'),
              ),
              const SizedBox(height: 8),
            ],
            // Header badges
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                FieldCodeBadge(code: entry.fieldCode),
                MetadataPill(
                  label: humanizeToken(entry.entryType),
                ),
                MetadataPill(
                  label: humanizeToken(entry.status),
                  accent: entry.status == 'open' || entry.status == 'proved',
                ),
                MetadataPill(label: humanizeToken(entry.educationLevel)),
                MetadataPill(label: humanizeToken(entry.eraTier)),
                if (entry.yearFormulated != null)
                  MetadataPill(
                    label: '${entry.yearFormulated}',
                    mono: true,
                  ),
              ],
            ),
            const SizedBox(height: 12),
            MathText(
              entry.name,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 6),
            SelectableText(
              entry.entryId,
              style: mathDbMonoStyle(
                fontSize: 12,
                color: context.mutedTextColor,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              entry.primaryField,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),

            // Actions
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: () {
                    if (showBackButton) {
                      Navigator.of(context).pop();
                    }
                    controller.openStudyPathForEntry(entry.entryId);
                  },
                  icon: const Icon(Icons.school_outlined, size: 16),
                  label: const Text('Study this topic'),
                ),
                OutlinedButton.icon(
                  onPressed: () {
                    if (showBackButton) {
                      Navigator.of(context).pop();
                    }
                    controller.openPathFrom(entry.entryId);
                  },
                  icon: const Icon(Icons.route_outlined, size: 16),
                  label: const Text('Find path from here'),
                ),
                if (entry.sourcePaperUrl != null)
                  OutlinedButton.icon(
                    onPressed: () => launchUrl(
                      Uri.parse(entry.sourcePaperUrl!),
                    ),
                    icon: const Icon(Icons.open_in_new, size: 16),
                    label: Text(
                      entry.sourcePaperId != null
                          ? 'Source paper (${entry.sourcePaperId})'
                          : 'Open source paper',
                    ),
                  ),
              ],
            ),
            if (courses.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'FEATURED IN COURSES:',
                    style: mathDbMonoStyle(
                      fontSize: 10,
                      color: context.mutedTextColor,
                    ),
                  ),
                  for (final c in courses)
                    ActionChip(
                      avatar: const Icon(Icons.school_outlined, size: 14),
                      label: Text(c.title),
                      onPressed: () {
                        if (showBackButton) {
                          Navigator.of(context).pop();
                        }
                        controller.openCourseById(c.courseId);
                      },
                    ),
                ],
              ),
            ],
            const SizedBox(height: 20),
            const Divider(),
            const SizedBox(height: 20),

            // Statement Summary
            _DetailSectionTitle(title: 'Statement summary'),
            const SizedBox(height: 8),
            MathText(
              entry.statementSummary,
              selectable: true,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    height: 1.6,
                  ),
            ),

            if (entry.resolutionDetails != null &&
                entry.resolutionDetails!.trim().isNotEmpty) ...[
              const SizedBox(height: 20),
              _DetailSectionTitle(title: 'Resolution and progress'),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: context.subtleSurfaceColor,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: context.borderColor),
                ),
                child: MathText(
                  entry.resolutionDetails!,
                  selectable: true,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: context.inkColor,
                        height: 1.55,
                      ),
                ),
              ),
            ],

            // Metadata tags (Originators, Aliases, Subfields, MSC2020)
            if (entry.originators.isNotEmpty ||
                entry.aliases.isNotEmpty ||
                entry.msc2020Codes.isNotEmpty ||
                entry.subfields.isNotEmpty) ...[
              const SizedBox(height: 20),
              _DetailSectionTitle(title: 'Classification and attribution'),
              const SizedBox(height: 10),
              if (entry.originators.isNotEmpty)
                _LabeledTextRow(
                  label: 'Originators',
                  value: entry.originators.join(', '),
                ),
              if (entry.aliases.isNotEmpty)
                _LabeledTextRow(
                  label: 'Aliases',
                  value: entry.aliases.join(' · '),
                ),
              if (entry.msc2020Codes.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final code in entry.msc2020Codes)
                      MetadataPill(label: 'MSC $code', mono: true),
                  ],
                ),
              ],
              if (entry.subfields.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final sf in entry.subfields) MetadataPill(label: sf),
                  ],
                ),
              ],
            ],

            // Cross-Field Bridges
            const SizedBox(height: 24),
            _DetailSectionTitle(
              title: 'Cross-field bridges (${bridges.length})',
            ),
            const SizedBox(height: 10),
            if (bridges.isEmpty)
              Text(
                'No cross-field bridges directly attached to this entry.',
                style: Theme.of(context).textTheme.bodySmall,
              )
            else
              Column(
                children: [
                  for (final bridge in bridges) ...[
                    Builder(
                      builder: (context) {
                        final isOutgoing =
                            bridge.sourceEntryId == entry.entryId;
                        final otherId = isOutgoing
                            ? bridge.targetEntryId
                            : bridge.sourceEntryId;
                        final otherCode = isOutgoing
                            ? bridge.targetCode
                            : bridge.sourceCode;
                        return Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: context.subtleSurfaceColor,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: context.borderColor),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  FieldCodeBadge(
                                    code: otherCode,
                                    highlighted: bridge.origin == 'curated',
                                  ),
                                  MetadataPill(
                                    label: humanizeToken(bridge.origin),
                                    accent: bridge.origin == 'curated',
                                    leadingQed: bridge.origin == 'curated',
                                  ),
                                  MetadataPill(
                                    label: humanizeToken(bridge.relationType),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              InkWell(
                                onTap: () {
                                  final target =
                                      viewModel.repository.getEntry(otherId);
                                  if (target != null) {
                                    viewModel.selectEntry(target);
                                  }
                                },
                                child: Text(
                                  '${isOutgoing ? '→' : '←'} ${viewModel.entryName(otherId)}',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleSmall
                                      ?.copyWith(color: context.brandAccent),
                                ),
                              ),
                              const SizedBox(height: 6),
                              MathText(
                                bridge.mechanism,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ],
              ),

            // Outgoing & Incoming Relations
            if (outgoing.isNotEmpty || incoming.isNotEmpty) ...[
              const SizedBox(height: 20),
              _DetailSectionTitle(
                title:
                    'Resolved relations (${outgoing.length + incoming.length})',
              ),
              const SizedBox(height: 10),
              if (outgoing.isNotEmpty) ...[
                Text(
                  'Outgoing (${outgoing.length})',
                  style: Theme.of(context).textTheme.labelMedium,
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final rel in outgoing)
                      ActionChip(
                        avatar: FieldCodeBadge(
                          code: viewModel.repository
                                  .getEntry(rel.targetEntryId)
                                  ?.fieldCode ??
                              '??',
                        ),
                        label: Text(
                          viewModel.entryName(rel.targetEntryId),
                          overflow: TextOverflow.ellipsis,
                        ),
                        onPressed: () {
                          final target =
                              viewModel.repository.getEntry(rel.targetEntryId);
                          if (target != null) {
                            viewModel.selectEntry(target);
                          }
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
              if (incoming.isNotEmpty) ...[
                Text(
                  'Incoming (${incoming.length})',
                  style: Theme.of(context).textTheme.labelMedium,
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final rel in incoming)
                      ActionChip(
                        avatar: FieldCodeBadge(
                          code: viewModel.repository
                                  .getEntry(rel.sourceEntryId)
                                  ?.fieldCode ??
                              '??',
                        ),
                        label: Text(
                          viewModel.entryName(rel.sourceEntryId),
                          overflow: TextOverflow.ellipsis,
                        ),
                        onPressed: () {
                          final target =
                              viewModel.repository.getEntry(rel.sourceEntryId);
                          if (target != null) {
                            viewModel.selectEntry(target);
                          }
                        },
                      ),
                  ],
                ),
              ],
            ],

            // Verified Provenance Excerpts
            if (sources.isNotEmpty) ...[
              const SizedBox(height: 24),
              Row(
                children: [
                  const QedSquare(size: 8),
                  const SizedBox(width: 8),
                  _DetailSectionTitle(
                    title: 'Verified provenance (${sources.length})',
                  ),
                ],
              ),
              const SizedBox(height: 10),
              for (final src in sources)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(6),
                    border: Border(
                      left: BorderSide(color: context.brandAccent, width: 3),
                      top: BorderSide(color: context.borderColor),
                      right: BorderSide(color: context.borderColor),
                      bottom: BorderSide(color: context.borderColor),
                    ),
                    color: context.surfaceColor,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          if (src.paperId != null)
                            Text(
                              src.paperId!,
                              style: mathDbMonoStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: context.brandAccent,
                              ),
                            ),
                          if (src.pageNumber != null)
                            Text(
                              'p. ${src.pageNumber}',
                              style: mathDbMonoStyle(
                                fontSize: 11,
                                color: context.secondaryTextColor,
                              ),
                            ),
                          if (src.sourceType != null)
                            Text(
                              src.sourceType!,
                              style: mathDbMonoStyle(
                                fontSize: 11,
                                color: context.mutedTextColor,
                              ),
                            ),
                        ],
                      ),
                      if (src.targetText != null &&
                          src.targetText!.trim().isNotEmpty) ...[
                        const SizedBox(height: 8),
                        MathText(
                          '"${src.targetText!.trim()}"',
                          selectable: true,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                fontStyle: FontStyle.italic,
                                color: context.inkColor,
                                height: 1.5,
                              ),
                        ),
                      ],
                    ],
                  ),
                ),
            ],

            // Primary References
            if (refs.isNotEmpty) ...[
              const SizedBox(height: 24),
              _DetailSectionTitle(
                title: 'Primary references (${refs.length})',
              ),
              const SizedBox(height: 10),
              for (final ref in refs)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: context.subtleSurfaceColor,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: context.borderColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          if (ref.role != null)
                            MetadataPill(
                              label: humanizeToken(ref.role!),
                              accent: ref.role == 'origin' ||
                                  ref.role == 'proof' ||
                                  ref.role == 'disproof',
                            ),
                          if (ref.year != null)
                            MetadataPill(label: '${ref.year}', mono: true),
                          if (ref.doiOrArxiv != null &&
                              ref.doiOrArxiv!.isNotEmpty)
                            MetadataPill(label: ref.doiOrArxiv!, mono: true),
                        ],
                      ),
                      const SizedBox(height: 6),
                      MathText(
                        ref.citationText,
                        selectable: true,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: context.inkColor,
                            ),
                      ),
                    ],
                  ),
                ),
            ],
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class EntryDetailView extends StatelessWidget {
  const EntryDetailView({
    super.key,
    required this.entry,
    required this.viewModel,
    required this.controller,
  });

  final MathEntry entry;
  final EntriesViewModel viewModel;
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          entry.name,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: ListenableBuilder(
        listenable: viewModel,
        builder: (context, _) {
          final current = viewModel.selectedEntry ?? entry;
          return EntryDetailPanel(
            entry: current,
            viewModel: viewModel,
            controller: controller,
            showBackButton: false,
          );
        },
      ),
    );
  }
}

class _DetailSectionTitle extends StatelessWidget {
  const _DetailSectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleMedium,
    );
  }
}

class _LabeledTextRow extends StatelessWidget {
  const _LabeledTextRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: RichText(
        text: TextSpan(
          style: Theme.of(context).textTheme.bodySmall,
          children: [
            TextSpan(
              text: '$label: ',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: context.inkColor,
              ),
            ),
            TextSpan(text: value),
          ],
        ),
      ),
    );
  }
}
