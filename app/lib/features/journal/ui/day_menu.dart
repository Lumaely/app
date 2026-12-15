import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoMenuAnchor, CupertinoMenuItem;
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lumaely/core/router/router_paths.dart';
import 'package:lumaely/core/ui/delete_day.dart';
import 'package:lumaely_core/lumaely_core.dart';
import 'package:lumaely_ui/lumaely_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Edit and Delete for a written day: the iOS pull-down menu
List<Widget> _items(VoidCallback edit, VoidCallback delete) => [
  CupertinoMenuItem(onPressed: edit, child: const Text('Edit')),
  CupertinoMenuItem(
    onPressed: delete,
    isDestructiveAction: true,
    child: const Text('Delete'),
  ),
];

/// "..." in the day page's top bar
/// - [onDeleted]: from the page, this button is gone once the day is
class DayMenuButton extends ConsumerWidget {
  const new({required this.date, required this.onDeleted, super.key});

  final LocalDate date;
  final VoidCallback onDeleted;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Future<void> delete() async {
      if (await deleteDay(context, ref, date)) {
        onDeleted();
      }
    }

    return CupertinoMenuAnchor(
      menuChildren: _items(
        () => context.push(RouterPaths.editOn(date)),
        () => unawaited(delete()),
      ),
      builder: (context, controller, _) => LmIconButton(
        icon: LmIcons.more,
        label: 'More',
        onPressed: () =>
            controller.isOpen ? controller.close() : controller.open(),
      ),
    );
  }
}

/// a long press on a written day of the journal opens Edit and Delete
/// - screen readers: the same two as actions of the day
class DayLongPressMenu extends ConsumerWidget {
  const new({required this.date, required this.child, super.key});

  final LocalDate date;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void edit() => unawaited(context.push(RouterPaths.editOn(date)));
    // the list updates itself, nothing to do after
    void delete() => unawaited(deleteDay(context, ref, date));

    return CupertinoMenuAnchor(
      enableLongPressToOpen: true,
      onOpen: () => unawaited(HapticFeedback.mediumImpact()),
      menuChildren: _items(edit, delete),
      child: MergeSemantics(
        child: Semantics(
          customSemanticsActions: {
            const CustomSemanticsAction(label: 'Edit'): edit,
            const CustomSemanticsAction(label: 'Delete'): delete,
          },
          child: child,
        ),
      ),
    );
  }
}
