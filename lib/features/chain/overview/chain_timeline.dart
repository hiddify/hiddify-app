import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/chain/model/chain_enum.dart';
import 'package:hiddify/features/chain/overview/chain_timeline_arrow.dart';
import 'package:hiddify/features/chain/overview/chain_timeline_header.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class ChainTimeline extends HookConsumerWidget {
  const ChainTimeline({super.key, required this.level, this.childeren = const []});
  final ChainTimelineLevel level;
  final List<Widget> childeren;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final theme = Theme.of(context);
    return Column(
      children: [
        ChainTimelineHeader(level),
        // The content sets the height and the arrow is stretched over it. An IntrinsicHeight here
        // only estimated the height, and a tile with a long subtitle (a ListTile measures its text
        // without its icon and switch) came out shorter and was painted over the next section.
        Stack(
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.only(start: ChainTimelineArrow.start + ChainTimelineArrow.width),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!level.isMainProfile())
                    Padding(
                      padding: EdgeInsets.fromLTRB(16, 10, 16, childeren.isEmpty ? 10 : 4),
                      child: Text(
                        level.present(t).message,
                        style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                      ),
                    ),
                  ...childeren,
                ],
              ),
            ),
            PositionedDirectional(
              top: 0,
              bottom: 0,
              start: ChainTimelineArrow.start,
              width: ChainTimelineArrow.width,
              child: ChainTimelineArrow(showArrow: !level.isFiltering()),
            ),
          ],
        ),
      ],
    );
  }
}
