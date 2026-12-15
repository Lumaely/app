import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoMenuAnchor, CupertinoMenuItem;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lumaely/core/router/router_paths.dart';
import 'package:lumaely/core/time/today_provider.dart';
import 'package:lumaely/core/ui/empty_state.dart';
import 'package:lumaely/core/ui/load_error.dart';
import 'package:lumaely/data/entries/entry_providers.dart';
import 'package:lumaely/features/journal/application/journal_items.dart';
import 'package:lumaely/features/journal/application/journal_view.dart';
import 'package:lumaely/features/journal/ui/journal_calendar_list.dart';
import 'package:lumaely/features/journal/ui/journal_list.dart';
import 'package:lumaely/features/journal/ui/journal_month_view.dart';
import 'package:lumaely_core/lumaely_core.dart';
import 'package:lumaely_ui/lumaely_ui.dart';
import 'package:material_ui/material_ui.dart';

/// the written days: a month, the months one under the other, or a list
/// - the view is chosen in the top bar menu, kept on this device
/// - a day opens its page, written or not (to write it from there)
class JournalPage extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(journalViewChoiceProvider);
    final written = ref.watch(writtenDatesProvider);
    void open(LocalDate date) => context.push(RouterPaths.dayOn(date));

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                LmSpace.s5,
                LmSpace.s2,
                LmSpace.s5,
                0,
              ),
              child: LmTopBar.tab(
                title: 'Journal',
                action: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: LmSpace.s2,
                  children: [
                    if (view != JournalView.list)
                      const LmCalendarLegendButton(),
                    _ViewMenu(
                      view: view,
                      onSelected: ref
                          .read(journalViewChoiceProvider.notifier)
                          .choose,
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: switch ((view, written)) {
                (_, AsyncValue(hasError: true)) => LoadError(
                  message: 'Your diary could not be read.',
                  onRetry: () => ref.invalidate(writtenDatesProvider),
                ),
                (JournalView.month, _) => JournalMonthView(onDayTap: open),
                (JournalView.scrollingCalendar, _) => JournalCalendarList(
                  onDayTap: open,
                ),
                (JournalView.list, AsyncData(value: Set(isEmpty: true))) =>
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: LmSpace.s5),
                    child: EmptyState(
                      icon: LmIcons.journal,
                      title: 'Your journal starts today',
                      message: 'The days you write will be here.',
                      actionLabel: 'Write today’s entry',
                      onAction: () => context.push(
                        RouterPaths.entryOn(ref.read(todayProvider)),
                      ),
                    ),
                  ),
                (JournalView.list, AsyncData(:final value)) => JournalList(
                  items: journalItemsOf(value),
                  onDayTap: open,
                ),
                _ => const SizedBox.shrink(),
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// the iOS pull-down menu, the same on android: one look everywhere
class _ViewMenu extends StatelessWidget {
  const new({required this.view, required this.onSelected});

  final JournalView view;
  final ValueChanged<JournalView> onSelected;

  @override
  Widget build(BuildContext context) {
    return CupertinoMenuAnchor(
      menuChildren: [
        for (final (choice, name) in const [
          (JournalView.month, 'Month'),
          (JournalView.scrollingCalendar, 'Scrolling calendar'),
          (JournalView.list, 'List'),
        ])
          CupertinoMenuItem(
            onPressed: () => onSelected(choice),
            leading: choice == view
                ? LmIcon(LmIcons.check, color: context.colors.textPrimary)
                : null,
            // merged with the item: read as "Month, selected"
            child: Semantics(
              selected: choice == view,
              inMutuallyExclusiveGroup: true,
              child: Text(name),
            ),
          ),
      ],
      builder: (context, controller, _) => LmIconButton(
        icon: LmIcons.more,
        label: 'View',
        onPressed: () =>
            controller.isOpen ? controller.close() : controller.open(),
      ),
    );
  }
}
