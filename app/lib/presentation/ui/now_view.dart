import 'package:flutter/material.dart';

import 'check_in_card.dart';
import 'fitted_page.dart';
import 'level_view.dart';

/// The last hour, large: the same gauge and figures as the panel.
class NowView extends StatelessWidget {
  const NowView({super.key});

  @override
  Widget build(BuildContext context) =>
      const FittedPage(children: [CheckInCard(), LevelView(large: true)]);
}
