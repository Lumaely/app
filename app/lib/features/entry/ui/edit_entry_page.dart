import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lumaely/core/router/router_paths.dart';
import 'package:lumaely/core/ui/delete_day.dart';
import 'package:lumaely/core/ui/load_error.dart';
import 'package:lumaely/data/moments/moments_provider.dart';
import 'package:lumaely/features/entry/application/entry_draft.dart';
import 'package:lumaely/features/entry/application/entry_editor.dart';
import 'package:lumaely/features/entry/ui/entry_dialogs.dart';
import 'package:lumaely/features/entry/ui/mood_input.dart';
import 'package:lumaely_core/lumaely_core.dart';
import 'package:lumaely_ui/lumaely_ui.dart';
import 'package:material_ui/material_ui.dart';

/// changes a written day, all in one page
/// - Save saves the moods and the journal at once, then goes back
/// - leaving with changes asks first
/// - Delete (written days only) asks first, then goes to the journal
class EditEntryPage extends ConsumerStatefulWidget {
  const new({required this.date, super.key});

  final LocalDate date;

  @override
  ConsumerState<EditEntryPage> createState() => _EditEntryPageState();
}

class _EditEntryPageState extends ConsumerState<EditEntryPage> {
  var _triedSave = false;
  var _saving = false;
  var _deleting = false;

  bool get _busy => _saving || _deleting;

  EntryEditorProvider get _provider => entryEditorProvider(widget.date);

  EntryEditor get _editor => ref.read(_provider.notifier);

  Future<void> _save() async {
    setState(() => _triedSave = true);

    if (ref.read(_provider).requireValue.moods == null) {
      return;
    }

    setState(() => _saving = true);

    try {
      await _editor.save();
    } on Exception {
      if (mounted) {
        setState(() => _saving = false);
        await showSaveError(context);
      }
      return;
    }

    if (mounted) {
      setState(() => _saving = false);
      _leave();
    }
  }

  Future<void> _delete() async {
    final deleted = await deleteDay(
      context,
      ref,
      widget.date,
      onDeleting: () => setState(() => _deleting = true),
    );

    if (!mounted) {
      return;
    }

    if (deleted) {
      // the day page would be empty now
      context.go(RouterPaths.journal);
    } else {
      setState(() => _deleting = false);
    }
  }

  Future<void> _cancel() async {
    final hasChanges = ref.read(_provider).value?.hasChanges ?? false;

    if (!hasChanges ||
        await confirmDiscard(
          context,
          'Your changes to this entry won’t be saved.',
        )) {
      _leave();
    }
  }

  void _leave() {
    if (!mounted) {
      return;
    }

    // opened by its path: nothing to go back to
    context.canPop()
        ? context.pop()
        : context.go(RouterPaths.dayOn(widget.date));
  }

  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(_provider);
    final hasChanges = draft.value?.hasChanges ?? false;

    return PopScope(
      canPop: !_busy && !hasChanges,
      onPopInvokedWithResult: (didPop, _) async {
        if (!didPop && !_busy) {
          await _cancel();
        }
      },
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  LmSpace.s5,
                  LmSpace.s2,
                  LmSpace.s5,
                  0,
                ),
                child: LmTopBar(
                  // short weekday: Save is on the same line
                  // FIXME: english for now, the locale comes with translations
                  title: DateFormat('EEE, MMM d, y')
                      .format(widget.date.toDateTime()),
                  onBack: _busy ? null : _cancel,
                  action: LmButton(
                    label: 'Save',
                    variant: LmButtonVariant.text,
                    loading: _saving,
                    onPressed: hasChanges && !_deleting ? _save : null,
                  ),
                ),
              ),
              Expanded(
                child: switch (draft) {
                  AsyncValue(:final value?) => _Form(
                    date: widget.date,
                    draft: value,
                    busy: _busy,
                    showErrors: _triedSave,
                    onDelete: _delete,
                  ),
                  AsyncValue(hasError: true) => LoadError(
                    message: 'This day could not be read.',
                    onRetry: () => ref.invalidate(_provider),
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

/// the parts of the day, one under the other
class _Form extends ConsumerStatefulWidget {
  const new({
    required this.date,
    required this.draft,
    required this.busy,
    required this.showErrors,
    required this.onDelete,
  });

  final LocalDate date;
  final EntryDraft draft;

  /// saving or deleting: nothing can change
  final bool busy;

  /// after the first Save
  final bool showErrors;

  final VoidCallback onDelete;

  @override
  ConsumerState<_Form> createState() => _FormState();
}

class _FormState extends ConsumerState<_Form> {
  late final _text = TextEditingController(text: widget.draft.journal);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final draft = widget.draft;
    final busy = widget.busy;
    final editor = ref.read(entryEditorProvider(widget.date).notifier);

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        LmSpace.s5,
        LmSpace.s4,
        LmSpace.s5,
        LmSpace.s5 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: LmSpace.s6,
        children: [
          LmTileGroup(
            title: 'Mood',
            children: [
              Padding(
                padding: const EdgeInsets.all(LmSpace.s4),
                child: IgnorePointer(
                  ignoring: busy,
                  child: MoodInput(
                    draft: draft,
                    moments: ref.watch(momentsProvider),
                    onMomentChanged: editor.setMomentScore,
                    onDayChanged: editor.setDayScore,
                    error: widget.showErrors && draft.moods == null
                        ? 'Set at least one mood first.'
                        : null,
                  ),
                ),
              ),
              LmSwitchRow(
                title: 'One mood for the whole day',
                value: draft.wholeDay,
                onChanged: busy ? null : (_) => editor.switchMode(),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const LmTileGroupTitle('Journal'),
              LmJournalField(
                controller: _text,
                readOnly: busy,
                onChanged: editor.setJournal,
              ),
            ],
          ),
          // nothing to delete on a day not written yet
          if (draft.savedMoods != null)
            LmTile(
              child: LmTileRow(
                leading: const LmIcon(LmIcons.trash, size: 20),
                title: 'Delete this entry',
                destructive: true,
                onTap: busy ? null : widget.onDelete,
              ),
            ),
        ],
      ),
    );
  }
}
