import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../notifiers/app_tab_notifier.dart';
import '../notifiers/window_mode_notifier.dart';
import '../window/app_window.dart';
import 'check_in_card.dart';
import 'load_card.dart';
import 'palette.dart';

/// What a click on the menu-bar glyph shows: the level at a glance, and the
/// way to the rest. The menu stays on a right click.
class GlanceView extends ConsumerStatefulWidget {
  /// The size the panel opens at, before it fits its content.
  static const Size size = Size(400, 480);

  const GlanceView({super.key});

  @override
  ConsumerState<GlanceView> createState() => _GlanceViewState();
}

class _GlanceViewState extends ConsumerState<GlanceView> {
  final GlobalKey _content = GlobalKey();
  double? _fitted;

  /// The window takes the content's height (an opened "why" grows it).
  void _fit() {
    final box = _content.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final height = box.size.height;
    if (_fitted != null && (height - _fitted!).abs() < 1) return;
    _fitted = height;
    const AppWindow().fitGlance(height);
  }

  void _open(AppTab tab) {
    ref.read(appTabNotifierProvider.notifier).show(tab);
    ref.read(windowModeNotifierProvider.notifier).show(WindowMode.full);
    const AppWindow().show();
  }

  @override
  Widget build(BuildContext context) {
    final palette = UnswitchPalette.of(context);
    WidgetsBinding.instance.addPostFrameCallback((_) => _fit());
    return SingleChildScrollView(
      child: Column(
        key: _content,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Room for the hidden title bar, which still drags the panel.
          const SizedBox(height: 24),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 12),
            child: Column(children: [CheckInCard(), LoadCard()]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
            child: Wrap(
              children: [
                for (final (label, tab) in [
                  ('Dashboard', AppTab.now),
                  ('History', AppTab.history),
                  ('Settings', AppTab.settings),
                  ('Feedback', AppTab.feedback),
                ])
                  TextButton(
                    key: ValueKey('glance-${tab.name}'),
                    onPressed: () => _open(tab),
                    child: Text(label),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Right-click the glyph for the menu.',
                style: TextStyle(color: palette.mutedInk, fontSize: 11),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
