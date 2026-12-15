import 'package:lumaely_ui/lumaely_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;

final ValueNotifier<String> _selected = ValueNotifier('journal');

@widgetbook.UseCase(
  name: 'Playground',
  type: LmSegmentedTabs,
  path: '[Components]',
)
Widget segmentedTabsPlayground(BuildContext context) {
  return Scaffold(
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(LmSpace.s5),
        child: ValueListenableBuilder(
          valueListenable: _selected,
          builder: (context, selected, _) => LmSegmentedTabs(
            tabs: const [
              ('activities', 'Activities'),
              ('patterns', 'Patterns'),
              ('journal', 'Journal'),
            ],
            selected: selected,
            onChanged: (value) => _selected.value = value,
          ),
        ),
      ),
    ),
  );
}
