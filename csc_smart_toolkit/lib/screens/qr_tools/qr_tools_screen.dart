import 'package:flutter/material.dart';
import '../../widgets/coming_soon_screen.dart';
import '../../utils/app_colors.dart';

class QrToolsScreen extends StatelessWidget {
  const QrToolsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const ComingSoonScreen(
      title: 'QR & Barcode',
      icon: Icons.qr_code_scanner,
      color: kPurple,
      releaseNote: 'Generate and scan QR codes & barcodes entirely offline.',
      tools: [
        PlannedTool('QR Generator',     'Create QR codes for URLs, text, contacts',  Icons.qr_code,        kPurple),
        PlannedTool('Barcode Generator','Generate Code128, Code39, EAN-13 barcodes', Icons.barcode_reader, kIndigoDk),
        PlannedTool('QR Scanner',       'Scan QR codes from camera or image',        Icons.qr_code_scanner, kBlue),
        PlannedTool('Batch QR',         'Generate multiple QR codes from a list',    Icons.photo_library,  kGreen),
      ],
    );
  }
}
