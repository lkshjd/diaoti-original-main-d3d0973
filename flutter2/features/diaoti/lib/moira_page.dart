/// Moira 天星择日 page - wrapper for embedding moira chart into diaoti
library moira_page;

import 'package:flutter/material.dart';
import 'package:diaoti_flutter/moira/main.dart';

class MoiraPage extends StatelessWidget {
  const MoiraPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const ChartPage();
  }
}
