import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../domain/models/math_field.dart';
import '../../../core/theme/mathdb_theme.dart';
import '../../../core/widgets/math_text.dart';
import '../../../core/widgets/metadata_badges.dart';
import '../../shell/app_controller.dart';
import '../view_models/papers_view_model.dart';

class PapersView extends StatefulWidget {
  const PapersView({
    super.key,
    required this.viewModel,
    required this.controller,
  });

  final PapersViewModel viewModel;
  final AppController controller;

  @override
  State<PapersView> createState() => _PapersViewState();
}

class _PapersViewState extends State<PapersView> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.viewModel.query);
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
        return CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
              sliver: SliverToBoxAdapter(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1080),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Source papers',
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Open-access arXiv and OpenAlex papers cited by MathDB entries and bridges.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            SizedBox(
                              width: 360,
                              child: TextField(
                                controller: _searchController,
                                onChanged: vm.updateQuery,
                                decoration: InputDecoration(
                                  hintText:
                                      'Search title, author, arXiv ID, DOI...',
                                  prefixIcon:
                                      const Icon(Icons.search, size: 18),
                                  suffixIcon: vm.query.isNotEmpty
                                      ? IconButton(
                                          icon: const Icon(Icons.close,
                                              size: 16),
                                          onPressed: () {
                                            _searchController.clear();
                                            vm.updateQuery('');
                                          },
                                        )
                                      : null,
                                ),
                              ),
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
                                  value: vm.primaryField,
                                  isDense: true,
                                  hint: Text(
                                    'All domains',
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  ),
                                  items: [
                                    const DropdownMenuItem<String?>(
                                      value: null,
                                      child: Text('All domains'),
                                    ),
                                    for (final f in MathField.all)
                                      DropdownMenuItem<String?>(
                                        value: f.name,
                                        child: Text('[${f.code}] ${f.shortName}'),
                                      ),
                                  ],
                                  onChanged: vm.setPrimaryField,
                                ),
                              ),
                            ),
                            Text(
                              '${vm.results.length} papers',
                              style: mathDbMonoStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: context.secondaryTextColor,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              sliver: SliverList.separated(
                itemCount: vm.results.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final paper = vm.results[index];
                  final expanded = vm.isExpanded(paper.paperId);
                  final entries =
                      expanded ? vm.entriesFor(paper.paperId) : const [];

                  return Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1080),
                      child: Card(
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
                                  FieldCodeBadge(
                                    code: MathField.codeFor(paper.primaryField),
                                  ),
                                  MetadataPill(
                                    label: paper.paperId,
                                    mono: true,
                                  ),
                                  if (paper.year != null)
                                    MetadataPill(
                                      label: '${paper.year}',
                                      mono: true,
                                    ),
                                  MetadataPill(
                                    label: '${paper.entryCount} entries',
                                    accent: true,
                                    mono: true,
                                  ),
                                  if (paper.license != null &&
                                      paper.license!.isNotEmpty)
                                    MetadataPill(label: paper.license!),
                                ],
                              ),
                              const SizedBox(height: 10),
                              MathText(
                                paper.title,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              if (paper.authors.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  paper.authors.join(', '),
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 10,
                                runSpacing: 8,
                                children: [
                                  OutlinedButton.icon(
                                    onPressed: () =>
                                        vm.toggleExpanded(paper.paperId),
                                    icon: Icon(
                                      expanded
                                          ? Icons.expand_less
                                          : Icons.expand_more,
                                      size: 16,
                                    ),
                                    label: Text(
                                      expanded
                                          ? 'Hide extracted entries'
                                          : 'View extracted entries (${paper.entryCount})',
                                    ),
                                  ),
                                  if (paper.url != null)
                                    TextButton.icon(
                                      onPressed: () =>
                                          launchUrl(Uri.parse(paper.url!)),
                                      icon: const Icon(Icons.open_in_new,
                                          size: 15),
                                      label: const Text('Open paper'),
                                    ),
                                ],
                              ),
                              if (expanded && entries.isNotEmpty) ...[
                                const SizedBox(height: 12),
                                const Divider(),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    for (final entry in entries)
                                      ActionChip(
                                        avatar: FieldCodeBadge(
                                          code: entry.fieldCode,
                                        ),
                                        label: MathText(entry.name),
                                        onPressed: () => widget.controller
                                            .openEntryById(entry.entryId),
                                      ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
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
