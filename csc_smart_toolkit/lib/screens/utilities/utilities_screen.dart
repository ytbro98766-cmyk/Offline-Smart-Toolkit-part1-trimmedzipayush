import 'package:flutter/material.dart';
import '../../widgets/coming_soon_screen.dart';
import '../../utils/app_colors.dart';

class UtilitiesScreen extends StatelessWidget {
  const UtilitiesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const ComingSoonScreen(
      title: 'Utilities',
      icon: Icons.build,
      color: kSlate,
      releaseNote: 'Everyday tools for the CSC operator.',
      tools: [
        PlannedTool('Calculator',     'Scientific & basic calculator',       Icons.calculate,              kSlate),
        PlannedTool('Unit Converter', 'Length, weight, area, temperature',   Icons.swap_horiz,             kSlateDk),
        PlannedTool('Currency Rates', 'Offline cached exchange rates',       Icons.currency_rupee,         kGreen),
        PlannedTool('File Size Calc', 'Estimate print file sizes & DPI',    Icons.storage,                kBlue),
        PlannedTool('Aspect Ratio',   'Calculate aspect ratios for crops',  Icons.aspect_ratio,           kCyan),
        PlannedTool('Colour Picker',  'Pick colours from any image',        Icons.colorize,               kPurple),
        PlannedTool('Text Tools',     'Case convert, count words/chars',    Icons.text_fields,            kAmber),
      ],
    );
  }
}
