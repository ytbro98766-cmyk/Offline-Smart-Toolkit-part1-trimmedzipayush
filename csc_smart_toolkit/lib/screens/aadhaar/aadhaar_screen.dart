import 'package:flutter/material.dart';
import '../../widgets/coming_soon_screen.dart';
import '../../utils/app_colors.dart';

class AadhaarScreen extends StatelessWidget {
  const AadhaarScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const ComingSoonScreen(
      title: 'Aadhaar Tools',
      icon: Icons.credit_card,
      color: kOrange,
      releaseNote: 'Offline tools for Aadhaar document processing.',
      tools: [
        PlannedTool('Aadhaar Print Layout', 'Format for standard Aadhaar print',      Icons.print,           kOrange),
        PlannedTool('Aadhaar OCR',          'Extract text from Aadhaar card image',   Icons.document_scanner, kBlue),
        PlannedTool('Aadhaar Photo Crop',   'Crop & resize Aadhaar card photo',       Icons.crop,            kGreen),
      ],
    );
  }
}
