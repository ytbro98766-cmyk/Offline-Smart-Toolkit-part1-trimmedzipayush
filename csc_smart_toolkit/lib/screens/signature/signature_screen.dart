import 'package:flutter/material.dart';
import '../../widgets/coming_soon_screen.dart';
import '../../utils/app_colors.dart';

class SignatureScreen extends StatelessWidget {
  const SignatureScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const ComingSoonScreen(
      title: 'Signature Tools',
      icon: Icons.draw,
      color: kPink,
      releaseNote: 'Create and manage digital signatures offline.',
      tools: [
        PlannedTool('Draw Signature',   'Sign with finger or stylus',           Icons.draw,          kPink),
        PlannedTool('Signature to PNG', 'Export signature as transparent PNG',  Icons.image,         kPurple),
      ],
    );
  }
}
