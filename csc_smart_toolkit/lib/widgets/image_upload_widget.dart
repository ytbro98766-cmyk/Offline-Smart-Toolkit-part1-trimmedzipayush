import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../providers/theme_provider.dart';

class ImageUploadWidget extends StatefulWidget {
  final void Function(File file) onImageSelected;
  final File? currentImage;
  final String? label;

  const ImageUploadWidget({
    super.key,
    required this.onImageSelected,
    this.currentImage,
    this.label,
  });

  @override
  State<ImageUploadWidget> createState() => _ImageUploadWidgetState();
}

class _ImageUploadWidgetState extends State<ImageUploadWidget> {
  final _picker = ImagePicker();

  Future<void> _pick(ImageSource source) async {
    final xFile = await _picker.pickImage(
      source: source,
      imageQuality: 95,
    );
    if (xFile != null) {
      widget.onImageSelected(File(xFile.path));
    }
  }

  void _showOptions() {
    showModalBottomSheet(
      context: context,
      builder: (ctx) {
        final c = Provider.of<ThemeProvider>(ctx, listen: false).colors;
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Gallery'),
                onTap: () { Navigator.pop(ctx); _pick(ImageSource.gallery); },
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined),
                title: const Text('Camera'),
                onTap: () { Navigator.pop(ctx); _pick(ImageSource.camera); },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    final hasImage = widget.currentImage != null;

    return GestureDetector(
      onTap: _showOptions,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 180),
        decoration: BoxDecoration(
          color: c.muted,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: hasImage ? c.primary.withOpacity(0.4) : c.border,
            width: hasImage ? 2 : 1,
            style: BorderStyle.solid,
          ),
        ),
        child: hasImage
            ? Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(15),
                    child: Image.file(
                      widget.currentImage!,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                  Positioned(
                    top: 8, right: 8,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: IconButton(
                        icon: const Icon(Icons.edit, color: Colors.white, size: 18),
                        onPressed: _showOptions,
                        tooltip: 'Change image',
                      ),
                    ),
                  ),
                ],
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(height: 32),
                  Container(
                    width: 60, height: 60,
                    decoration: BoxDecoration(
                      color: c.primary.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.add_photo_alternate_outlined,
                        size: 30, color: c.primary),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    widget.label ?? 'Tap to select image',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: c.foreground),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'JPG, JPEG, PNG, WEBP, BMP supported',
                    style: TextStyle(fontSize: 12, color: c.mutedFg),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _FormatChip(label: 'Gallery'),
                      const SizedBox(width: 8),
                      _FormatChip(label: 'Camera'),
                    ],
                  ),
                  const SizedBox(height: 32),
                ],
              ),
      ),
    );
  }
}

class _FormatChip extends StatelessWidget {
  final String label;
  const _FormatChip({required this.label});
  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: c.border,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(label, style: TextStyle(fontSize: 11, color: c.mutedFg)),
    );
  }
}
