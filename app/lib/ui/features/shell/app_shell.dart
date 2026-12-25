import 'package:material_ui/material_ui.dart';

import '../../core/theme/mathdb_theme.dart';
import '../../core/widgets/mathdb_logo.dart';
import '../bridges/view_models/bridges_view_model.dart';
import '../bridges/views/bridges_view.dart';
import '../courses/view_models/courses_view_model.dart';
import '../courses/views/courses_view.dart';
import '../entries/view_models/entries_view_model.dart';
import '../entries/views/entries_view.dart';
import '../overview/view_models/overview_view_model.dart';
import '../overview/views/overview_view.dart';
import '../papers/view_models/papers_view_model.dart';
import '../papers/views/papers_view.dart';
import '../path_finder/view_models/path_finder_view_model.dart';
import '../path_finder/views/path_finder_view.dart';
import 'app_controller.dart';

class AppShell extends StatelessWidget {
  const AppShell({
    super.key,
    required this.controller,
    required this.overviewViewModel,
    required this.coursesViewModel,
    required this.entriesViewModel,
    required this.bridgesViewModel,
    required this.pathFinderViewModel,
    required this.papersViewModel,
  });

  final AppController controller;
  final OverviewViewModel overviewViewModel;
  final CoursesViewModel coursesViewModel;
  final EntriesViewModel entriesViewModel;
  final BridgesViewModel bridgesViewModel;
  final PathFinderViewModel pathFinderViewModel;
  final PapersViewModel papersViewModel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final activeTab = controller.activeTab;
        final body = IndexedStack(
          index: activeTab.index,
          children: [
            OverviewView(viewModel: overviewViewModel, controller: controller),
            CoursesView(viewModel: coursesViewModel, controller: controller),
            EntriesView(viewModel: entriesViewModel, controller: controller),
            BridgesView(viewModel: bridgesViewModel, controller: controller),
            PathFinderView(
              viewModel: pathFinderViewModel,
              controller: controller,
            ),
            PapersView(viewModel: papersViewModel, controller: controller),
          ],
        );

        return LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth >= 960) {
              return Scaffold(
                body: Row(
                  children: [
                    _Sidebar(controller: controller),
                    const VerticalDivider(),
                    Expanded(child: body),
                  ],
                ),
              );
            }

            if (constraints.maxWidth >= 600) {
              return Scaffold(
                body: Row(
                  children: [
                    NavigationRail(
                      selectedIndex: activeTab.index,
                      onDestinationSelected: (i) =>
                          controller.setTab(AppTab.values[i]),
                      labelType: NavigationRailLabelType.all,
                      leading: Padding(
                        padding: const EdgeInsets.only(top: 12, bottom: 16),
                        child: const MathDbLogo.symbol(size: 32),
                      ),
                      trailing: Expanded(
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: IconButton(
                              tooltip: 'Toggle theme',
                              onPressed: controller.toggleTheme,
                              icon: Icon(
                                controller.themeMode == ThemeMode.dark
                                    ? Icons.light_mode_outlined
                                    : Icons.dark_mode_outlined,
                              ),
                            ),
                          ),
                        ),
                      ),
                      destinations: [
                        for (final tab in AppTab.values)
                          NavigationRailDestination(
                            icon: Icon(tab.icon),
                            label: Text(tab.label),
                          ),
                      ],
                    ),
                    const VerticalDivider(),
                    Expanded(child: body),
                  ],
                ),
              );
            }

            return Scaffold(
              appBar: AppBar(
                title: const MathDbLogo.horizontal(
                  width: 124,
                  includeClearSpace: false,
                ),
                actions: [
                  IconButton(
                    tooltip: 'Toggle theme',
                    onPressed: controller.toggleTheme,
                    icon: Icon(
                      controller.themeMode == ThemeMode.dark
                          ? Icons.light_mode_outlined
                          : Icons.dark_mode_outlined,
                    ),
                  ),
                ],
              ),
              body: body,
              bottomNavigationBar: Container(
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: context.borderColor)),
                ),
                child: NavigationBar(
                  selectedIndex: activeTab.index < 4 ? activeTab.index : 4,
                  onDestinationSelected: (i) {
                    if (i < 4) {
                      controller.setTab(AppTab.values[i]);
                    } else {
                      showModalBottomSheet<void>(
                        context: context,
                        builder: (ctx) => SafeArea(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ListTile(
                                leading: Icon(AppTab.pathFinder.icon),
                                title: Text(AppTab.pathFinder.label),
                                onTap: () {
                                  Navigator.pop(ctx);
                                  controller.setTab(AppTab.pathFinder);
                                },
                              ),
                              ListTile(
                                leading: Icon(AppTab.papers.icon),
                                title: Text(AppTab.papers.label),
                                onTap: () {
                                  Navigator.pop(ctx);
                                  controller.setTab(AppTab.papers);
                                },
                              ),
                            ],
                          ),
                        ),
                      );
                    }
                  },
                  destinations: [
                    for (final tab in AppTab.values.take(4))
                      NavigationDestination(
                        icon: Icon(tab.icon),
                        label: tab.label,
                      ),
                    const NavigationDestination(
                      icon: Icon(Icons.more_horiz),
                      label: 'More',
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final stats = controller.repository.getStats();
    final isDark = controller.themeMode == ThemeMode.dark;

    return Container(
      width: 244,
      color: context.surfaceColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
            child: const MathDbLogo.horizontal(width: 152),
          ),
          const Divider(),
          const SizedBox(height: 12),
          for (final tab in AppTab.values) ...[
            Builder(
              builder: (context) {
                final selected = controller.activeTab == tab;
                return Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(6),
                    onTap: () => controller.setTab(tab),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? context.brandAccent
                                .withValues(alpha: context.isDark ? 0.18 : 0.09)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(6),
                        border: selected
                            ? Border(
                                left: BorderSide(
                                  color: context.brandAccent,
                                  width: 3,
                                ),
                              )
                            : null,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            tab.icon,
                            size: 19,
                            color: selected
                                ? context.brandAccent
                                : context.secondaryTextColor,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            tab.label,
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(
                                  color: selected
                                      ? context.inkColor
                                      : context.secondaryTextColor,
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
          const Spacer(),
          const Divider(),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const QedSquare(size: 7),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${stats.entryCount} entries · 100% verified',
                        style: mathDbMonoStyle(
                          fontSize: 10.5,
                          color: context.secondaryTextColor,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: controller.toggleTheme,
                    icon: Icon(
                      isDark
                          ? Icons.light_mode_outlined
                          : Icons.dark_mode_outlined,
                      size: 16,
                    ),
                    label: Text(isDark ? 'Light mode' : 'Dark mode'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
