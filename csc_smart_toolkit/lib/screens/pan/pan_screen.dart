import 'package:flutter/material.dart';
import '../../widgets/coming_soon_screen.dart';
import '../../utils/app_colors.dart';

class PanScreen extends StatelessWidget {
  const PanScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const ComingSoonScreen(
      title: 'PAN Tools',
      icon: Icons.payment,
      color: kCyan,
      releaseNote: 'Offline tools for PAN card document processing.',
      tools: [
        PlannedTool('PAN Print Layout', 'Format for standard PAN print',        Icons.print,                  kCyan),
        PlannedTool('PAN OCR',          'Extract text from PAN card image',     Icons.document_scanner,       kBlue),
        PlannedTool('PAN Photo Resize', 'Resize photo to PAN card dimensions',  Icons.photo_size_select_large, kGreen),
      ],
    );
  }
}
