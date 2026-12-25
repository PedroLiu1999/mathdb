import 'package:material_ui/material_ui.dart';

import '../../../../domain/models/math_entry.dart';
import '../../../../domain/models/math_field.dart';
import '../../../core/theme/mathdb_theme.dart';
import '../../../core/widgets/math_text.dart';
import '../../../core/widgets/metadata_badges.dart';
import '../../shell/app_controller.dart';
import '../view_models/entries_view_model.dart';
import 'entry_detail_view.dart';

class EntriesView extends StatefulWidget {
  const EntriesView({
    super.key,
    required this.viewModel,
    required this.controller,
  });

  final EntriesViewModel viewModel;
  final AppController controller;

  @override
  State<EntriesView> createState() => _EntriesViewState();
}

class _EntriesViewState extends State<EntriesView> {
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
        if (_searchController.text != vm.filter.query) {
          _searchController.value = TextEditingValue(
            text: vm.filter.query,
            selection: TextSelection.collapsed(offset: vm.filter.query.length),
          );
        }

        return LayoutBuilder(
          builder: (context, constraints) {
            final isSplitPane = constraints.maxWidth >= 1040;
            final listPane = Column(
              children: [
                _FilterBar(
                  searchController: _searchController,
                  viewModel: vm,
                ),
                const Divider(),
                Expanded(
                  child: vm.results.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.search_off,
                                  size: 36,
                                  color: context.mutedTextColor,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'No entries match the current filters.',
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                                const SizedBox(height: 8),
                                OutlinedButton(
                                  onPressed: vm.clearFilters,
                                  child: const Text('Clear filters'),
                                ),
                              ],
                            ),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.all(14),
                          itemCount: vm.results.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final entry = vm.results[index];
                            final selected = isSplitPane &&
                                vm.selectedEntry?.entryId == entry.entryId;
                            return _EntryListCard(
                              entry: entry,
                              selected: selected,
                              onTap: () {
                                vm.selectEntry(entry);
                                if (!isSplitPane) {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => EntryDetailView(
                                        entry: entry,
                                        viewModel: vm,
                                        controller: widget.controller,
                                      ),
                                    ),
                                  );
                                }
                              },
                            );
                          },
                        ),
                ),
              ],
            );

            if (!isSplitPane) {
              return listPane;
            }

            return Row(
              children: [
                SizedBox(
                  width: 440,
                  child: listPane,
                ),
                const VerticalDivider(),
                Expanded(
                  child: vm.selectedEntry == null
                      ? Center(
                          child: Text(
                            'Select an entry to inspect details.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        )
                      : EntryDetailPanel(
                          entry: vm.selectedEntry!,
                          viewModel: vm,
                          controller: widget.controller,
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _FilterBar extends StatelessWidget {
  const _FilterBar({
    required this.searchController,
    required this.viewModel,
  });

  final TextEditingController searchController;
  final EntriesViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final filter = viewModel.filter;
    return Container(
      color: context.surfaceColor,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: searchController,
            onChanged: viewModel.updateQuery,
            decoration: InputDecoration(
              hintText: 'Search theorems, conjectures, authors, MSC codes...',
              prefixIcon: const Icon(Icons.search, size: 18),
              suffixIcon: filter.query.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close, size: 16),
                      onPressed: () => viewModel.updateQuery(''),
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _CompactDropdown(
                hint: 'All domains',
                value: filter.primaryField,
                items: [
                  for (final f in MathField.all)
                    DropdownMenuItem(
                      value: f.name,
                      child: Text('[${f.code}] ${f.shortName}'),
                    ),
                ],
                onChanged: viewModel.setPrimaryField,
              ),
              _CompactDropdown(
                hint: 'All levels',
                value: filter.educationLevel,
                items: [
                  for (final level in kEducationLevels)
                    DropdownMenuItem(
                      value: level,
                      child: Text(humanizeToken(level)),
                    ),
                ],
                onChanged: viewModel.setEducationLevel,
              ),
              _CompactDropdown(
                hint: 'All statuses',
                value: filter.status,
                items: [
                  for (final status in kEntryStatuses)
                    DropdownMenuItem(
                      value: status,
                      child: Text(humanizeToken(status)),
                    ),
                ],
                onChanged: viewModel.setStatus,
              ),
              _CompactDropdown(
                hint: 'All types',
                value: filter.entryType,
                items: [
                  for (final type in kEntryTypes)
                    DropdownMenuItem(
                      value: type,
                      child: Text(humanizeToken(type)),
                    ),
                ],
                onChanged: viewModel.setEntryType,
              ),
              _CompactDropdown(
                hint: 'All eras',
                value: filter.eraTier,
                items: [
                  for (final era in kEraTiers)
                    DropdownMenuItem(
                      value: era,
                      child: Text(humanizeToken(era)),
                    ),
                ],
                onChanged: viewModel.setEraTier,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Text(
                '${viewModel.results.length} entries',
                style: mathDbMonoStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: context.secondaryTextColor,
                ),
              ),
              const Spacer(),
              if (!filter.isEmpty)
                TextButton(
                  onPressed: viewModel.clearFilters,
                  child: const Text('Clear filters'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CompactDropdown extends StatelessWidget {
  const _CompactDropdown({
    required this.hint,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final String hint;
  final String? value;
  final List<DropdownMenuItem<String>> items;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 34,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: value != null
            ? context.brandAccent.withValues(alpha: context.isDark ? 0.16 : 0.08)
            : context.subtleSurfaceColor,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: value != null
              ? context.brandAccent.withValues(alpha: 0.45)
              : context.borderColor,
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String?>(
          value: value,
          isDense: true,
          hint: Text(
            hint,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: context.secondaryTextColor,
                ),
          ),
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: context.inkColor,
                fontWeight: FontWeight.w500,
              ),
          items: [
            DropdownMenuItem<String?>(
              value: null,
              child: Text(hint),
            ),
            ...items.map(
              (item) => DropdownMenuItem<String?>(
                value: item.value,
                child: item.child,
              ),
            ),
          ],
          onChanged: onChanged,
        ),
      ),
    );
  }
}

class _EntryListCard extends StatelessWidget {
  const _EntryListCard({
    required this.entry,
    required this.selected,
    required this.onTap,
  });

  final MathEntry entry;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: selected
          ? context.brandAccent.withValues(alpha: context.isDark ? 0.14 : 0.06)
          : context.surfaceColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(
          color: selected ? context.brandAccent : context.borderColor,
          width: selected ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  FieldCodeBadge(
                    code: entry.fieldCode,
                    highlighted: selected,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      entry.entryId,
                      overflow: TextOverflow.ellipsis,
                      style: mathDbMonoStyle(
                        fontSize: 10.5,
                        color: context.mutedTextColor,
                      ),
                    ),
                  ),
                  if (entry.yearFormulated != null)
                    Text(
                      '${entry.yearFormulated}',
                      style: mathDbMonoStyle(
                        fontSize: 11,
                        color: context.secondaryTextColor,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              MathText(
                entry.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 6),
              MathText(
                entry.statementSummary,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  MetadataPill(label: humanizeToken(entry.entryType)),
                  MetadataPill(
                    label: humanizeToken(entry.status),
                    accent: entry.status == 'open',
                  ),
                  MetadataPill(label: humanizeToken(entry.educationLevel)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
