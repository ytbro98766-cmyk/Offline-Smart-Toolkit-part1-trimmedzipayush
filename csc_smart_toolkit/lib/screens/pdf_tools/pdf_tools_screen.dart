import 'package:flutter/material.dart';
import '../../widgets/coming_soon_screen.dart';
import '../../utils/app_colors.dart';

class PdfToolsScreen extends StatelessWidget {
  const PdfToolsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const ComingSoonScreen(
      title: 'PDF Tools',
      icon: Icons.picture_as_pdf,
      color: kRed,
      releaseNote: 'Merge, compress, split and convert PDF files — all offline.',
      tools: [
        PlannedTool('PDF Merge',    'Combine multiple PDFs into one',         Icons.merge_type,    kRed),
        PlannedTool('PDF Compress', 'Reduce PDF file size',                   Icons.compress,      kAmber),
        PlannedTool('PDF Split',    'Split PDF by page range',                Icons.content_cut,   kOrange),
        PlannedTool('PDF to Image', 'Convert PDF pages to PNG/JPG',           Icons.image,         kBlue),
        PlannedTool('Image to PDF', 'Bundle images into a PDF document',      Icons.picture_as_pdf, kGreen),
        PlannedTool('PDF Protect',  'Add password protection to a PDF',       Icons.lock_outline,  kPurple),
      ],
    );
  }
}
