import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../notifiers/app_tab_notifier.dart';
import '../notifiers/window_mode_notifier.dart';
import '../window/app_window.dart';
import 'check_in_card.dart';
import 'level_view.dart';
import 'palette.dart';

/// What a click on the menu-bar glyph shows: the level over the last hour,
/// the one thing to do, and why. Everything else is behind ⋯.
class GlanceView extends ConsumerStatefulWidget {
  /// The size the panel opens at, before it fits its content.
  static const Size size = Size(330, 520);

  const GlanceView({super.key});

  @override
  ConsumerState<GlanceView> createState() => _GlanceViewState();
}

enum _More { open, fatigue, settings, feedback, quit }

class _GlanceViewState extends ConsumerState<GlanceView> {
  final GlobalKey _content = GlobalKey();
  double? _fitted;

  /// The window takes the content's height.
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

  void _more(_More choice) => switch (choice) {
    _More.open => _open(AppTab.now),
    _More.fatigue => () {
      ref.read(fatigueRequestNotifierProvider.notifier).request();
      _open(AppTab.history);
    }(),
    _More.settings => _open(AppTab.settings),
    _More.feedback => _open(AppTab.feedback),
    _More.quit => exit(0),
  };

  @override
  Widget build(BuildContext context) {
    final palette = UnswitchPalette.of(context);
    WidgetsBinding.instance.addPostFrameCallback((_) => _fit());
    return ColoredBox(
      color: palette.surface,
      child: SingleChildScrollView(
        child: Padding(
          key: _content,
          // Room at the top for the hidden title bar, which still drags.
          padding: const EdgeInsets.fromLTRB(16, 22, 16, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: 10),
                    child: Text(
                      'LAST HOUR',
                      style: unswitchText(
                        12,
                        weight: 600,
                        letterSpacing: 0.4,
                        color: palette.secondaryInk,
                      ),
                    ),
                  ),
                  const Spacer(),
                  PopupMenuButton<_More>(
                    key: const ValueKey('glance-more'),
                    tooltip: 'More',
                    icon: Icon(Icons.more_horiz, color: palette.secondaryInk),
                    onSelected: _more,
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: _More.open,
                        child: Text('Open Unswitch'),
                      ),
                      PopupMenuItem(
                        value: _More.fatigue,
                        child: Text('Record fatigue…'),
                      ),
                      PopupMenuDivider(),
                      PopupMenuItem(
                        value: _More.settings,
                        child: Text('Settings…'),
                      ),
                      PopupMenuItem(
                        value: _More.feedback,
                        child: Text('Send feedback…'),
                      ),
                      PopupMenuDivider(),
                      PopupMenuItem(
                        value: _More.quit,
                        child: Text('Quit Unswitch'),
                      ),
                    ],
                  ),
                ],
              ),
              const CheckInCard(),
              const LevelView(),
            ],
          ),
        ),
      ),
    );
  }
}
