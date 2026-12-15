import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lumaely/core/router/router_paths.dart';
import 'package:lumaely/core/ui/empty_state.dart';
import 'package:lumaely/core/ui/load_error.dart';
import 'package:lumaely/data/entries/entry_providers.dart';
import 'package:lumaely/features/journal/ui/day_moods_view.dart';
import 'package:lumaely_core/lumaely_core.dart';
import 'package:lumaely_ui/lumaely_ui.dart';
import 'package:material_ui/material_ui.dart';

/// one day of the journal, to read it again
class DayPage extends ConsumerWidget {
  const new({required this.date, super.key});

  final LocalDate date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void back() =>
        context.canPop() ? context.pop() : context.go(RouterPaths.journal);
    void write() => context.push(RouterPaths.entryOn(date));

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            LmSpace.s5,
            LmSpace.s2,
            LmSpace.s5,
            LmSpace.s5,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: LmSpace.s4,
            children: [
              LmTopBar(
                // FIXME: english for now, the locale comes with translations
                title: DateFormat('EEEE, MMM d, y').format(date.toDateTime()),
                onBack: back,
              ),
              Expanded(
                child: switch (ref.watch(dayEntryProvider(date))) {
                  AsyncValue(hasError: true) => LoadError(
                    message: 'This day could not be read.',
                    onRetry: () => ref.invalidate(dayEntryProvider(date)),
                  ),
                  AsyncData(value: null) => EmptyState(
                    icon: LmIcons.journal,
                    title: 'No entry for this day yet.',
                    message:
                        'You can write for any past day. '
                        'The entry keeps that day’s date.',
                    actionLabel: 'Write this day’s entry',
                    onAction: write,
                  ),
                  AsyncData(value: final entry?) => _Day(
                    entry: entry,
                    onEdit: () => context.push(RouterPaths.editOn(date)),
                  ),
                  _ => const SizedBox.shrink(),
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// the parts of a day, one shown at a time
enum _DayTab { activities, patterns, journal }

class _Day extends StatefulWidget {
  const new({required this.entry, required this.onEdit});

  final DayEntry entry;
  final VoidCallback onEdit;

  @override
  State<_Day> createState() => _DayState();
}

class _DayState extends State<_Day> {
  // the only one with something in it for now
  _DayTab _tab = _DayTab.journal;

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: LmSpace.s4,
      children: [
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: LmSpace.s4,
              children: [
                DayMoodsView(moods: entry.moods),
                LmSegmentedTabs(
                  tabs: const [
                    (_DayTab.activities, 'Activities'),
                    (_DayTab.patterns, 'Patterns'),
                    (_DayTab.journal, 'Journal'),
                  ],
                  selected: _tab,
                  onChanged: (tab) => setState(() => _tab = tab),
                ),
                switch (_tab) {
                  // FIXME: activities and patterns come after v0.1
                  _DayTab.activities ||
                  _DayTab.patterns => const _Note('wip lol'),
                  _DayTab.journal when entry.journal.isEmpty => const _Note(
                    'Nothing written this day.',
                  ),
                  _DayTab.journal => _Journal(entry.journal),
                },
              ],
            ),
          ),
        ),
        LmButton(
          label: 'Edit',
          variant: LmButtonVariant.secondary,
          onPressed: widget.onEdit,
        ),
      ],
    );
  }
}

/// a short line instead of a part with nothing in it
class _Note extends StatelessWidget {
  const new(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return LmTile(
      child: Padding(
        padding: const EdgeInsets.all(LmSpace.s4),
        child: Text(
          text,
          style: LmTypography.bodyMedium.copyWith(
            color: context.colors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _Journal extends StatelessWidget {
  const new(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return LmTile(
      child: Padding(
        padding: const EdgeInsets.all(LmSpace.s4),
        child: Text(
          text,
          style: LmTypography.journal.copyWith(
            color: context.colors.textPrimary,
          ),
        ),
      ),
    );
  }
}
