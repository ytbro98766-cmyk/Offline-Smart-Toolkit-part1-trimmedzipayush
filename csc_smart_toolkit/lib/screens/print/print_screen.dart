import 'package:flutter/material.dart';
import '../../widgets/coming_soon_screen.dart';
import '../../utils/app_colors.dart';

class PrintScreen extends StatelessWidget {
  const PrintScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const ComingSoonScreen(
      title: 'Print Tools',
      icon: Icons.print,
      color: kIndigo,
      releaseNote: 'Printing utilities for photos and documents.',
      tools: [
        PlannedTool('Photo Print Layout', '4R, A4, passport sheet layouts',     Icons.photo,         kIndigo),
        PlannedTool('Collage Maker',      'Arrange multiple photos on a sheet', Icons.grid_view,     kBlue),
        PlannedTool('Print Preview',      'Preview before sending to printer',  Icons.preview,       kGreen),
      ],
    );
  }
}
