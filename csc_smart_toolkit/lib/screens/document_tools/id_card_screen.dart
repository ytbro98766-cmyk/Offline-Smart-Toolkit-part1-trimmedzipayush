import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:provider/provider.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:image_picker/image_picker.dart';
import '../../providers/theme_provider.dart';
import '../../providers/app_provider.dart';
import '../../models/recent_file_model.dart';
import '../../utils/app_colors.dart';

class IdCardScreen extends StatefulWidget {
  const IdCardScreen({super.key});
  @override
  State<IdCardScreen> createState() => _State();
}

class _State extends State<IdCardScreen> {
  final _previewKey   = GlobalKey();
  final _nameCtrl     = TextEditingController(text: 'Full Name');
  final _idCtrl       = TextEditingController(text: 'ID: CSC-2024-001');
  final _deptCtrl     = TextEditingController(text: 'Department');
  final _validCtrl    = TextEditingController(text: 'Valid: 31-12-2025');

  String  _template   = 'employee';  // student | employee | visitor
  File?   _photo;
  bool    _showQr     = true;
  bool    _processing = false;
  String? _result;

  static const _templates = {
    'student':  ('Student ID',  kBlue,   kBlueDk),
    'employee': ('Employee ID', kGreen,  kGreenDk),
    'visitor':  ('Visitor ID',  kOrange, kOrangeDk),
  };

  Future<void> _pickPhoto() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked != null) setState(() { _photo = File(picked.path); });
  }

  Future<void> _export() async {
    setState(() { _processing = true; _result = null; });
    try {
      await Future.delayed(const Duration(milliseconds: 80));
      final boundary = _previewKey.currentContext!.findRenderObject()
          as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 4.0);
      final bd    = await image.toByteData(format: ui.ImageByteFormat.png);
      final bytes = bd!.buffer.asUint8List();
      final dir   = await getTemporaryDirectory();
      final path  = p.join(dir.path, 'idcard_${DateTime.now().millisecondsSinceEpoch}.png');
      await File(path).writeAsBytes(bytes);
      setState(() => _result = path);
      if (mounted) {
        await Provider.of<AppProvider>(context, listen: false).addRecentFile(
          RecentFileModel(
            fileName: p.basename(path),
            toolUsed: 'ID Card Generator',
            date: DateTime.now().toIso8601String().split('T')[0],
            status: 'Completed', filePath: path,
          ),
        );
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: $e')));
    } finally {
      setState(() => _processing = false);
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose(); _idCtrl.dispose();
    _deptCtrl.dispose(); _validCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    final tpl = _templates[_template]!;

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        backgroundColor: c.background,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: c.foreground, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('ID Card Generator',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: c.foreground)),
        bottom: PreferredSize(preferredSize: const Size.fromHeight(1),
            child: Divider(color: c.border, height: 1)),
      ),
      body: Column(children: [
        Expanded(child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [

            // ── Template ─────────────────────────────────────────────────
            Text('Template', style: TextStyle(
                fontSize: 13, fontWeight: FontWeight.w700, color: c.foreground)),
            const SizedBox(height: 8),
            Row(children: [
              for (final e in _templates.entries)
                Expanded(child: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () => setState(() => _template = e.key),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: _template == e.key
                            ? e.value.$2.withValues(alpha: 0.12)
                            : c.card,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: _template == e.key ? e.value.$2 : c.border,
                          width: _template == e.key ? 2 : 1,
                        ),
                      ),
                      child: Text(e.value.$1,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: _template == e.key ? FontWeight.w700 : FontWeight.w500,
                            color: _template == e.key ? e.value.$2 : c.mutedFg,
                          )),
                    ),
                  ),
                )),
            ]),
            const SizedBox(height: 20),

            // ── Photo ────────────────────────────────────────────────────
            Text('Photo', style: TextStyle(
                fontSize: 13, fontWeight: FontWeight.w700, color: c.foreground)),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: _pickPhoto,
              child: Container(
                height: 80,
                decoration: BoxDecoration(
                  color: c.card, borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: c.border, style: BorderStyle.solid),
                ),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  if (_photo != null) ...[
                    ClipRRect(borderRadius: BorderRadius.circular(6),
                        child: Image.file(_photo!, width: 54, height: 54, fit: BoxFit.cover)),
                    const SizedBox(width: 12),
                    Text('Photo selected — tap to change',
                        style: TextStyle(fontSize: 12, color: c.mutedFg)),
                  ] else ...[
                    Icon(Icons.add_a_photo_outlined, color: c.mutedFg, size: 28),
                    const SizedBox(width: 10),
                    Text('Upload photo', style: TextStyle(fontSize: 13, color: c.mutedFg)),
                  ],
                ]),
              ),
            ),
            const SizedBox(height: 20),

            // ── Form fields ───────────────────────────────────────────────
            Text('Card Information', style: TextStyle(
                fontSize: 13, fontWeight: FontWeight.w700, color: c.foreground)),
            const SizedBox(height: 8),
            for (final e in [
              ('Full Name', _nameCtrl, Icons.person_outlined),
              ('ID Number', _idCtrl, Icons.badge_outlined),
              ('Department / Organisation', _deptCtrl, Icons.business_outlined),
              ('Valid Until', _validCtrl, Icons.calendar_today_outlined),
            ]) ...[
              _IdField(hint: e.$1, ctrl: e.$2, icon: e.$3, c: c,
                  onChanged: () => setState(() {})),
              const SizedBox(height: 8),
            ],

            // ── QR toggle ─────────────────────────────────────────────────
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: c.border)),
              child: Row(children: [
                Icon(Icons.qr_code_rounded, size: 20, color: _showQr ? tpl.$2 : c.mutedFg),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Show QR Code placeholder', style: TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w600, color: c.foreground)),
                  Text('QR placeholder on ID card design', style: TextStyle(
                      fontSize: 11, color: c.mutedFg)),
                ])),
                Switch(value: _showQr, activeColor: tpl.$2,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    onChanged: (v) => setState(() => _showQr = v)),
              ]),
            ),
            const SizedBox(height: 20),

            // ── Live Preview ──────────────────────────────────────────────
            Text('Card Preview', style: TextStyle(
                fontSize: 13, fontWeight: FontWeight.w700, color: c.foreground)),
            const SizedBox(height: 10),
            Center(
              child: RepaintBoundary(
                key: _previewKey,
                child: _IdCardWidget(
                  template: _template,
                  name: _nameCtrl.text,
                  idNum: _idCtrl.text,
                  dept: _deptCtrl.text,
                  valid: _validCtrl.text,
                  photo: _photo,
                  showQr: _showQr,
                  primaryColor: tpl.$2,
                  darkColor: tpl.$3,
                  templateLabel: tpl.$1,
                ),
              ),
            ),

            if (_result != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: kGreen.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: kGreen.withValues(alpha: 0.3)),
                ),
                child: Row(children: [
                  const Icon(Icons.check_circle_outline_rounded, color: kGreen, size: 18),
                  const SizedBox(width: 8),
                  const Expanded(child: Text('ID Card exported!',
                      style: TextStyle(color: kGreen, fontSize: 13))),
                  TextButton(
                    onPressed: () => OpenFilex.open(_result!),
                    child: const Text('Open', style: TextStyle(color: kGreen)),
                  ),
                ]),
              ),
            ],
            const SizedBox(height: 80),
          ]),
        )),

        // ── Bottom actions ────────────────────────────────────────────────
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          decoration: BoxDecoration(color: c.card,
              border: Border(top: BorderSide(color: c.border))),
          child: ElevatedButton.icon(
            onPressed: _processing ? null : _export,
            icon: _processing
                ? const SizedBox(width: 18, height: 18,
                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : const Icon(Icons.download_rounded, size: 18),
            label: Text(_processing ? 'Exporting…' : 'Export ID Card PNG'),
            style: ElevatedButton.styleFrom(
              backgroundColor: _templates[_template]!.$2,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ),
      ]),
    );
  }
}

// ── ID Card widget (the actual rendered card) ──────────────────────────────

class _IdCardWidget extends StatelessWidget {
  final String template, name, idNum, dept, valid, templateLabel;
  final File?  photo;
  final bool   showQr;
  final Color  primaryColor, darkColor;
  const _IdCardWidget({
    required this.template, required this.name, required this.idNum,
    required this.dept, required this.valid, required this.photo,
    required this.showQr, required this.primaryColor, required this.darkColor,
    required this.templateLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 300, height: 178,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: LinearGradient(
          colors: [primaryColor, darkColor],
          begin: Alignment.topLeft, end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(color: primaryColor.withValues(alpha: 0.4),
              blurRadius: 16, offset: const Offset(0, 6)),
        ],
      ),
      child: Stack(children: [
        // Background decoration
        Positioned(top: -30, right: -30, child: Container(
          width: 120, height: 120,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: 0.08),
          ),
        )),
        Positioned(bottom: -20, left: -20, child: Container(
          width: 90, height: 90,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: 0.06),
          ),
        )),

        // Card content
        Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // Header
            Row(children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(templateLabel.toUpperCase(),
                    style: const TextStyle(fontSize: 9, color: Colors.white,
                        fontWeight: FontWeight.w800, letterSpacing: 1.2)),
              ),
              const Spacer(),
              const Text('CSC', style: TextStyle(fontSize: 10, color: Colors.white,
                  fontWeight: FontWeight.w800, letterSpacing: 1)),
            ]),
            const SizedBox(height: 10),

            // Main row
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              // Photo
              Container(
                width: 56, height: 68,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  color: Colors.white.withValues(alpha: 0.15),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.4)),
                ),
                child: photo != null
                    ? ClipRRect(borderRadius: BorderRadius.circular(7),
                        child: Image.file(photo!, fit: BoxFit.cover))
                    : const Icon(Icons.person_outline_rounded, color: Colors.white54, size: 30),
              ),
              const SizedBox(width: 12),

              // Info
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(name, style: const TextStyle(fontSize: 14, color: Colors.white,
                    fontWeight: FontWeight.w700), maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Text(idNum, style: TextStyle(fontSize: 10, color: Colors.white.withValues(alpha: 0.85)),
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(dept, style: TextStyle(fontSize: 10, color: Colors.white.withValues(alpha: 0.85)),
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 6),
                Text(valid, style: TextStyle(fontSize: 9, color: Colors.white.withValues(alpha: 0.7))),
              ])),

              // QR placeholder
              if (showQr) ...[
                const SizedBox(width: 8),
                Container(
                  width: 46, height: 46,
                  decoration: BoxDecoration(
                    color: Colors.white, borderRadius: BorderRadius.circular(6),
                  ),
                  padding: const EdgeInsets.all(4),
                  child: Icon(Icons.qr_code_rounded, color: primaryColor, size: 36),
                ),
              ],
            ]),
          ]),
        ),
      ]),
    );
  }
}

// ── ID Card text field ─────────────────────────────────────────────────────

class _IdField extends StatelessWidget {
  final String hint;
  final TextEditingController ctrl;
  final IconData icon;
  final dynamic c;
  final VoidCallback onChanged;
  const _IdField({required this.hint, required this.ctrl, required this.icon,
      required this.c, required this.onChanged});
  @override
  Widget build(BuildContext context) => TextField(
    controller: ctrl,
    onChanged: (_) => onChanged(),
    style: TextStyle(color: c.foreground as Color, fontSize: 13),
    decoration: InputDecoration(
      hintText: hint, hintStyle: TextStyle(color: c.mutedFg as Color),
      prefixIcon: Icon(icon, size: 18, color: c.mutedFg as Color),
      filled: true, fillColor: c.card as Color,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: c.border as Color)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: c.border as Color)),
    ),
  );
}
