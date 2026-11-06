import 'package:flutter/material.dart';

import 'check_in_card.dart';
import 'level_view.dart';

/// The last hour, large: the same gauge and figures as the panel.
class NowView extends StatelessWidget {
  const NowView({super.key});

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(36, 24, 36, 24),
    children: const [CheckInCard(), LevelView(large: true)],
  );
}
