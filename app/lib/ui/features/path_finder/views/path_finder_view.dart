import 'package:material_ui/material_ui.dart';

import '../../../../domain/models/math_entry.dart';
import '../../../core/theme/mathdb_theme.dart';
import '../../../core/widgets/math_text.dart';
import '../../../core/widgets/mathdb_logo.dart';
import '../../../core/widgets/metadata_badges.dart';
import '../../shell/app_controller.dart';
import '../view_models/path_finder_view_model.dart';

class PathFinderView extends StatelessWidget {
  const PathFinderView({
    super.key,
    required this.viewModel,
    required this.controller,
  });

  final PathFinderViewModel viewModel;
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final path = viewModel.path;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Shortest-path explorer',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Find the shortest path between two entries across cross-field bridges and resolved relations.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 20),

                  // Controls card
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final startPicker = _EntryPickerButton(
                                label: 'Start entry',
                                entry: viewModel.startEntry,
                                onSearch: viewModel.searchOptions,
                                onSelected: (e) =>
                                    viewModel.setStart(e.entryId),
                              );
                              final targetPicker = _EntryPickerButton(
                                label: 'Target entry',
                                entry: viewModel.targetEntry,
                                onSearch: viewModel.searchOptions,
                                onSelected: (e) =>
                                    viewModel.setTarget(e.entryId),
                              );
                              final swapBtn = IconButton.outlined(
                                tooltip: 'Swap start and target',
                                onPressed: viewModel.swap,
                                icon: const Icon(Icons.swap_horiz),
                              );
                              if (constraints.maxWidth >= 680) {
                                return Row(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Expanded(child: startPicker),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10),
                                      child: swapBtn,
                                    ),
                                    Expanded(child: targetPicker),
                                  ],
                                );
                              }
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  startPicker,
                                  const SizedBox(height: 8),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: swapBtn,
                                  ),
                                  const SizedBox(height: 8),
                                  targetPicker,
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Preset paths',
                            style: Theme.of(context).textTheme.labelMedium,
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final preset in PathFinderViewModel.presets)
                                ActionChip(
                                  label: Text(preset.label),
                                  onPressed: () =>
                                      viewModel.applyPreset(preset),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  if (!viewModel.searched)
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'Select a start and target entry to compute a path.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    )
                  else if (path == null)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Row(
                          children: [
                            Icon(
                              Icons.link_off,
                              color: context.brandAccent,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'No connecting path exists between these two entries in the current graph.',
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else ...[
                    Row(
                      children: [
                        MetadataPill(
                          label: '${path.hopCount} HOPS',
                          accent: true,
                          mono: true,
                          leadingQed: true,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          '${path.hops.length} entries traversed',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    for (var i = 0; i < path.hops.length; i++) ...[
                      if (i > 0)
                        Padding(
                          padding: const EdgeInsets.only(left: 16),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 2,
                                height: path.hops[i].mechanism != null ? 58 : 30,
                                color: path.hops[i].edgeKind == 'bridge'
                                    ? context.brandAccent
                                    : context.borderStrongColor,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 4),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      MetadataPill(
                                        label: path.hops[i].edgeLabel ?? 'edge',
                                        accent:
                                            path.hops[i].edgeKind == 'bridge',
                                        mono: true,
                                      ),
                                      if (path.hops[i].mechanism != null) ...[
                                        const SizedBox(height: 4),
                                        MathText(
                                          path.hops[i].mechanism!,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall,
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      Card(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: () => controller
                              .openEntryById(path.hops[i].entry.entryId),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 28,
                                  child: Text(
                                    '$i',
                                    textAlign: TextAlign.center,
                                    style: mathDbMonoStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: (i == 0 ||
                                              i == path.hops.length - 1)
                                          ? context.brandAccent
                                          : context.mutedTextColor,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                FieldCodeBadge(
                                  code: path.hops[i].entry.fieldCode,
                                  highlighted:
                                      i == 0 || i == path.hops.length - 1,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      MathText(
                                        path.hops[i].entry.name,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleSmall,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${path.hops[i].entry.entryId} · ${humanizeToken(path.hops[i].entry.status)}',
                                        style: mathDbMonoStyle(
                                          fontSize: 11,
                                          color: context.mutedTextColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (i == 0 || i == path.hops.length - 1)
                                  const Padding(
                                    padding: EdgeInsets.only(right: 8),
                                    child: QedSquare(size: 7),
                                  ),
                                Icon(
                                  Icons.chevron_right,
                                  size: 18,
                                  color: context.mutedTextColor,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _EntryPickerButton extends StatelessWidget {
  const _EntryPickerButton({
    required this.label,
    required this.entry,
    required this.onSearch,
    required this.onSelected,
  });

  final String label;
  final MathEntry? entry;
  final List<MathEntry> Function(String query) onSearch;
  final ValueChanged<MathEntry> onSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelMedium),
        const SizedBox(height: 6),
        InkWell(
          borderRadius: BorderRadius.circular(6),
          onTap: () async {
            final chosen = await showDialog<MathEntry>(
              context: context,
              builder: (_) => _EntrySearchDialog(
                title: 'Select ${label.toLowerCase()}',
                onSearch: onSearch,
              ),
            );
            if (chosen != null) {
              onSelected(chosen);
            }
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: context.subtleSurfaceColor,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: context.borderColor),
            ),
            child: Row(
              children: [
                if (entry != null) ...[
                  FieldCodeBadge(code: entry!.fieldCode),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    entry?.name ?? 'Choose an entry...',
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: entry != null
                              ? context.inkColor
                              : context.mutedTextColor,
                        ),
                  ),
                ),
                const Icon(Icons.search, size: 16),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _EntrySearchDialog extends StatefulWidget {
  const _EntrySearchDialog({
    required this.title,
    required this.onSearch,
  });

  final String title;
  final List<MathEntry> Function(String query) onSearch;

  @override
  State<_EntrySearchDialog> createState() => _EntrySearchDialogState();
}

class _EntrySearchDialogState extends State<_EntrySearchDialog> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final options = widget.onSearch(_query);
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560, maxHeight: 520),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                autofocus: true,
                onChanged: (v) => setState(() => _query = v),
                decoration: const InputDecoration(
                  hintText: 'Type entry name, ID, or originator...',
                  prefixIcon: Icon(Icons.search, size: 18),
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: ListView.separated(
                  itemCount: options.length,
                  separatorBuilder: (_, _) => const Divider(),
                  itemBuilder: (context, index) {
                    final e = options[index];
                    return ListTile(
                      dense: true,
                      leading: FieldCodeBadge(code: e.fieldCode),
                      title: Text(
                        e.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        e.entryId,
                        style: mathDbMonoStyle(
                          fontSize: 10.5,
                          color: context.mutedTextColor,
                        ),
                      ),
                      onTap: () => Navigator.of(context).pop(e),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
