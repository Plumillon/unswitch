import 'package:flutter/material.dart';

import '../window/app_window.dart';

/// The height around a [FittedPage] in its window: the top bar, or the
/// walkthrough's dots and buttons.
class FitChrome extends InheritedWidget {
  final double height;

  const FitChrome({super.key, required this.height, required super.child});

  static double of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<FitChrome>()?.height ?? 0;

  @override
  bool updateShouldNotify(FitChrome old) => old.height != height;
}

/// A page of the window that gives the window its height: as tall as its
/// content and the chrome around it, scrolling past the screen's height.
class FittedPage extends StatefulWidget {
  final EdgeInsets padding;
  final List<Widget> children;

  const FittedPage({
    super.key,
    this.padding = const EdgeInsets.fromLTRB(36, 24, 36, 28),
    required this.children,
  });

  @override
  State<FittedPage> createState() => _FittedPageState();
}

class _FittedPageState extends State<FittedPage> {
  final GlobalKey _content = GlobalKey();
  double? _fitted;

  void _fit() {
    if (!mounted) return;
    final box = _content.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final height = box.size.height + FitChrome.of(context);
    if (_fitted != null && (height - _fitted!).abs() < 1) return;
    _fitted = height;
    const AppWindow().fitFull(height);
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) => _fit());
    return SingleChildScrollView(
      child: Padding(
        key: _content,
        padding: widget.padding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: widget.children,
        ),
      ),
    );
  }
}
