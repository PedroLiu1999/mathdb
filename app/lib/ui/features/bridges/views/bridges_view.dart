import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../domain/models/math_bridge.dart';
import '../../../../domain/models/math_field.dart';
import '../../../core/theme/mathdb_theme.dart';
import '../../../core/widgets/math_text.dart';
import '../../../core/widgets/metadata_badges.dart';
import '../../shell/app_controller.dart';
import '../view_models/bridges_view_model.dart';

class BridgesView extends StatefulWidget {
  const BridgesView({
    super.key,
    required this.viewModel,
    required this.controller,
  });

  final BridgesViewModel viewModel;
  final AppController controller;

  @override
  State<BridgesView> createState() => _BridgesViewState();
}

class _BridgesViewState extends State<BridgesView> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController =
        TextEditingController(text: widget.viewModel.filter.query);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        final matrix = vm.matrix;
        if (_searchController.text != vm.filter.query) {
          _searchController.value = TextEditingValue(
            text: vm.filter.query,
            selection: TextSelection.collapsed(offset: vm.filter.query.length),
          );
        }

        return CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
              sliver: SliverToBoxAdapter(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1180),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Cross-field bridge graph',
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineMedium,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${matrix.connectedPairs}/${matrix.totalPairs} domain pairs connected · ${matrix.connectedComponents} connected component(s)',
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            const MetadataPill(
                              label: 'VERIFIED EDGES',
                              accent: true,
                              leadingQed: true,
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _BridgeMatrixCard(
                          matrix: matrix,
                          selectedFieldA: vm.filter.fieldA,
                          selectedFieldB: vm.filter.fieldB,
                          onSelectPair: vm.toggleFieldPair,
                        ),
                        const SizedBox(height: 16),
                        // Search & filters
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            SizedBox(
                              width: 340,
                              child: TextField(
                                controller: _searchController,
                                onChanged: vm.updateQuery,
                                decoration: InputDecoration(
                                  hintText:
                                      'Search bridges, mechanisms, entry names...',
                                  prefixIcon:
                                      const Icon(Icons.search, size: 18),
                                  suffixIcon: vm.filter.query.isNotEmpty
                                      ? IconButton(
                                          icon: const Icon(Icons.close,
                                              size: 16),
                                          onPressed: () => vm.updateQuery(''),
                                        )
                                      : null,
                                ),
                              ),
                            ),
                            _OriginSegmented(
                              selected: vm.filter.origin,
                              onChanged: vm.setOrigin,
                            ),
                            Container(
                              height: 36,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 10),
                              decoration: BoxDecoration(
                                color: context.surfaceColor,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: context.borderColor),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String?>(
                                  value: vm.filter.relationType,
                                  isDense: true,
                                  hint: Text(
                                    'All relation types',
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  ),
                                  items: [
                                    const DropdownMenuItem<String?>(
                                      value: null,
                                      child: Text('All relation types'),
                                    ),
                                    for (final rel in vm.relationTypes)
                                      DropdownMenuItem<String?>(
                                        value: rel,
                                        child: Text(humanizeToken(rel)),
                                      ),
                                  ],
                                  onChanged: vm.setRelationType,
                                ),
                              ),
                            ),
                            if (vm.filter.fieldA != null &&
                                vm.filter.fieldB != null)
                              InputChip(
                                label: Text(
                                  '${MathField.codeFor(vm.filter.fieldA!)} ↔ ${MathField.codeFor(vm.filter.fieldB!)}',
                                  style: mathDbMonoStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: context.brandAccent,
                                  ),
                                ),
                                onDeleted: vm.clearPair,
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Text(
                              '${vm.results.length} bridges',
                              style: mathDbMonoStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: context.secondaryTextColor,
                              ),
                            ),
                            const Spacer(),
                            if (!vm.filter.isEmpty)
                              TextButton(
                                onPressed: vm.clearFilters,
                                child: const Text('Clear all filters'),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (vm.results.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Center(
                    child: Text(
                      'No bridges match your current selection.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                sliver: SliverList.separated(
                  itemCount: vm.results.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final bridge = vm.results[index];
                    return Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1180),
                        child: _BridgeCard(
                          bridge: bridge,
                          sourceName: vm.entryName(bridge.sourceEntryId),
                          targetName: vm.entryName(bridge.targetEntryId),
                          onOpenEntry: widget.controller.openEntryById,
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        );
      },
    );
  }
}

class _BridgeMatrixCard extends StatelessWidget {
  const _BridgeMatrixCard({
    required this.matrix,
    required this.selectedFieldA,
    required this.selectedFieldB,
    required this.onSelectPair,
  });

  final BridgeMatrixData matrix;
  final String? selectedFieldA;
  final String? selectedFieldB;
  final void Function(String fieldA, String fieldB) onSelectPair;

  @override
  Widget build(BuildContext context) {
    final fields = matrix.fields;
    final selA = selectedFieldA != null ? MathField.codeFor(selectedFieldA!) : null;
    final selB = selectedFieldB != null ? MathField.codeFor(selectedFieldB!) : null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  '12×12 domain bridge matrix',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(width: 10),
                Text(
                  'Click any populated cell to filter',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
            const SizedBox(height: 14),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const SizedBox(width: 40),
                      for (final col in fields)
                        SizedBox(
                          width: 40,
                          height: 24,
                          child: Center(
                            child: Tooltip(
                              message: col.name,
                              child: Text(
                                col.code,
                                style: mathDbMonoStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: context.secondaryTextColor,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  for (final row in fields)
                    Row(
                      children: [
                        SizedBox(
                          width: 40,
                          height: 32,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Tooltip(
                              message: row.name,
                              child: Text(
                                row.code,
                                style: mathDbMonoStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: context.secondaryTextColor,
                                ),
                              ),
                            ),
                          ),
                        ),
                        for (final col in fields)
                          Builder(
                            builder: (context) {
                              final isDiag = row.code == col.code;
                              final count =
                                  matrix.countBetween(row.code, col.code);
                              final isSelected = !isDiag &&
                                  ((selA == row.code && selB == col.code) ||
                                      (selA == col.code && selB == row.code));
                              final intensity = matrix.maxCount > 0
                                  ? (count / matrix.maxCount).clamp(0.0, 1.0)
                                  : 0.0;

                              Color bg;
                              Color fg;
                              if (isDiag) {
                                bg = Colors.transparent;
                                fg = context.mutedTextColor;
                              } else if (count == 0) {
                                bg = context.subtleSurfaceColor;
                                fg = context.mutedTextColor
                                    .withValues(alpha: 0.45);
                              } else {
                                bg = context.brandAccent.withValues(
                                  alpha: 0.14 + (0.78 * intensity),
                                );
                                fg = intensity > 0.48
                                    ? MathDbColors.pureWhite
                                    : context.inkColor;
                              }

                              return SizedBox(
                                width: 40,
                                height: 32,
                                child: Padding(
                                  padding: const EdgeInsets.all(2),
                                  child: Tooltip(
                                    message: isDiag
                                        ? row.name
                                        : '${row.shortName} ↔ ${col.shortName}: $count',
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(4),
                                      onTap: (!isDiag && count > 0)
                                          ? () =>
                                              onSelectPair(row.name, col.name)
                                          : null,
                                      child: DecoratedBox(
                                        decoration: BoxDecoration(
                                          color: bg,
                                          borderRadius:
                                              BorderRadius.circular(4),
                                          border: isSelected
                                              ? Border.all(
                                                  color: context.inkColor,
                                                  width: 2,
                                                )
                                              : null,
                                        ),
                                        child: Center(
                                          child: Text(
                                            isDiag
                                                ? '·'
                                                : (count == 0 ? '0' : '$count'),
                                            style: mathDbMonoStyle(
                                              fontSize: 10.5,
                                              fontWeight: count > 0
                                                  ? FontWeight.w700
                                                  : FontWeight.w400,
                                              color: fg,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OriginSegmented extends StatelessWidget {
  const _OriginSegmented({
    required this.selected,
    required this.onChanged,
  });

  final String? selected;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final options = <(String?, String)>[
      (null, 'All'),
      ('curated', 'Curated'),
      ('resolved_relation', 'Relation'),
      ('shared_reference', 'Shared ref'),
    ];
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final (value, label) in options)
          ChoiceChip(
            label: Text(label),
            selected: selected == value,
            onSelected: (_) => onChanged(value),
          ),
      ],
    );
  }
}

class _BridgeCard extends StatelessWidget {
  const _BridgeCard({
    required this.bridge,
    required this.sourceName,
    required this.targetName,
    required this.onOpenEntry,
  });

  final MathBridge bridge;
  final String sourceName;
  final String targetName;
  final ValueChanged<String> onOpenEntry;

  @override
  Widget build(BuildContext context) {
    final isCurated = bridge.origin == 'curated';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  bridge.bridgeId,
                  style: mathDbMonoStyle(
                    fontSize: 11,
                    color: context.mutedTextColor,
                  ),
                ),
                MetadataPill(
                  label: humanizeToken(bridge.origin),
                  accent: isCurated,
                  leadingQed: isCurated,
                ),
                MetadataPill(
                  label: humanizeToken(bridge.relationType),
                ),
                if (bridge.sourcePaperUrl != null)
                  InkWell(
                    onTap: () => launchUrl(Uri.parse(bridge.sourcePaperUrl!)),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.open_in_new,
                          size: 13,
                          color: context.brandAccent,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          bridge.sourcePaperId ?? 'Source paper',
                          style: mathDbMonoStyle(
                            fontSize: 11,
                            color: context.brandAccent,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _EndpointLink(
                  code: bridge.sourceCode,
                  name: sourceName,
                  onTap: () => onOpenEntry(bridge.sourceEntryId),
                ),
                Icon(
                  Icons.sync_alt,
                  size: 16,
                  color: context.brandAccent,
                ),
                _EndpointLink(
                  code: bridge.targetCode,
                  name: targetName,
                  onTap: () => onOpenEntry(bridge.targetEntryId),
                ),
              ],
            ),
            const SizedBox(height: 10),
            MathText(
              bridge.mechanism,
              selectable: true,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: context.inkColor,
                    height: 1.5,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EndpointLink extends StatelessWidget {
  const _EndpointLink({
    required this.code,
    required this.name,
    required this.onTap,
  });

  final String code;
  final String name;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(4),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            FieldCodeBadge(code: code),
            const SizedBox(width: 6),
            Flexible(
              child: MathText(
                name,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      decoration: TextDecoration.underline,
                      decorationColor: context.borderStrongColor,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
