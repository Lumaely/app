import 'dart:async';

import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lumaely/data/entries/entry_providers.dart';
import 'package:lumaely_core/lumaely_core.dart';
import 'package:lumaely_ui/lumaely_ui.dart';
import 'package:material_ui/material_ui.dart';

/// asks first, then deletes the day (moods and journal); true once deleted
/// - used by the edit page, the day page menu and the journal's long press
/// - [onDeleting]: after the yes, before the delete (e.g. a spinner)
/// - an error is shown here, the day stays
Future<bool> deleteDay(
  BuildContext context,
  WidgetRef ref,
  LocalDate date, {
  VoidCallback? onDeleting,
}) async {
  if (!await _confirm(context, date) || !context.mounted) {
    return false;
  }

  // read now: the widget may be gone once the day is deleted
  final entries = ref.read(entryRepositoryProvider);
  final view = View.of(context);
  final direction = Directionality.of(context);

  onDeleting?.call();

  try {
    await entries.delete(date);
  } on Exception {
    if (context.mounted) {
      await _showError(context);
    }
    return false;
  }

  unawaited(
    SemanticsService.sendAnnouncement(view, 'Entry deleted', direction),
  );
  return true;
}

Future<bool> _confirm(BuildContext context, LocalDate date) async {
  // FIXME: english for now, the locale comes with translations
  final day = DateFormat('EEEE, MMMM d, y').format(date.toDateTime());

  final delete = await showLmDialog<bool>(
    context,
    builder: (context) => LmDialog(
      title: 'Delete this entry?',
      message: '$day will be removed from your diary. This can’t be undone.',
      actions: [
        LmButton(
          label: 'Delete entry',
          variant: LmButtonVariant.danger,
          leading: const LmIcon(LmIcons.trash, size: 20),
          onPressed: () => Navigator.pop(context, true),
        ),
        LmButton(
          label: 'Cancel',
          variant: LmButtonVariant.text,
          onPressed: () => Navigator.pop(context, false),
        ),
      ],
    ),
  );

  return delete ?? false;
}

Future<void> _showError(BuildContext context) {
  return showLmDialog<void>(
    context,
    builder: (context) => LmDialog(
      title: 'Your entry could not be deleted',
      message: 'It is still in your diary. Try again in a moment.',
      actions: [LmButton(label: 'OK', onPressed: () => Navigator.pop(context))],
    ),
  );
}
