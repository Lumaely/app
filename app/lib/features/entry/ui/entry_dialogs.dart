import 'package:lumaely_ui/lumaely_ui.dart';
import 'package:material_ui/material_ui.dart';

/// "Discard changes?": true if the person discards them
Future<bool> confirmDiscard(BuildContext context, String message) async {
  final discard = await showLmDialog<bool>(
    context,
    builder: (context) => LmDialog(
      title: 'Discard changes?',
      message: message,
      actions: [
        LmButton(
          label: 'Discard changes',
          variant: LmButtonVariant.danger,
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

  return discard ?? false;
}

/// says the day wasn't saved, the changes are still on screen
Future<void> showSaveError(BuildContext context) {
  return showLmDialog<void>(
    context,
    builder: (context) => LmDialog(
      title: 'Your day could not be saved',
      message: 'Your changes are still here. Try again in a moment.',
      actions: [LmButton(label: 'OK', onPressed: () => Navigator.pop(context))],
    ),
  );
}
