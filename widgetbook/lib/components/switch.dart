import 'package:lumaely_ui/lumaely_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:widgetbook/widgetbook.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;

final ValueNotifier<bool> _on = ValueNotifier(false);

@widgetbook.UseCase(name: 'Playground', type: LmSwitchRow, path: '[Components]')
Widget switchRowPlayground(BuildContext context) {
  final title = context.knobs.string(
    label: 'Title',
    initialValue: 'One mood for the whole day',
  );
  final enabled = context.knobs.boolean(label: 'Enabled', initialValue: true);

  return Scaffold(
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(LmSpace.s5),
        child: LmTile(
          child: ValueListenableBuilder(
            valueListenable: _on,
            builder: (context, on, _) => LmSwitchRow(
              title: title,
              value: on,
              onChanged: enabled ? (value) => _on.value = value : null,
            ),
          ),
        ),
      ),
    ),
  );
}
