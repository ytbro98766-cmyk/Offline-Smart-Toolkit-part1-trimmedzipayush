import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/theme_provider.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_constants.dart';

class _PdfTool {
  final String name, description, route;
  final IconData icon;
  final Color color;
  const _PdfTool(this.name, this.description, this.icon, this.color, this.route);
}

const _pdfTools = [
  _PdfTool('PDF Merge',       'Combine multiple PDFs into one',        Icons.merge_type,            kRed,    AppConstants.routePdfMerge),
  _PdfTool('PDF Split',       'Split PDF by every N pages',            Icons.content_cut,           kAmber,  AppConstants.routePdfSplit),
  _PdfTool('PDF Compress',    'Reduce PDF file size offline',          Icons.compress,              kOrange, AppConstants.routePdfCompress),
  _PdfTool('PDF Rotate',      'Rotate all pages 90°/180°/270°',       Icons.rotate_right,          kBlue,   AppConstants.routePdfRotate),
  _PdfTool('Extract Pages',   'Export selected pages as new PDF',      Icons.file_copy_outlined,    kGreen,  AppConstants.routePdfExtract),
  _PdfTool('Delete Pages',    'Remove pages and save new PDF',         Icons.delete_outline,        kPink,   AppConstants.routePdfDeletePages),
  _PdfTool('Image to PDF',    'Convert images to PDF document',        Icons.image,                 kCyan,   AppConstants.routeImageToPdf),
  _PdfTool('PDF to Image',    'Export PDF pages as PNG or JPG',        Icons.photo_library,         kPurple, AppConstants.routePdfToImage),
  _PdfTool('PDF Information', 'View page count, size & dimensions',    Icons.info_outline_rounded,  kIndigo, AppConstants.routePdfInfo),
];

class PdfToolsScreen extends StatefulWidget {
  const PdfToolsScreen({super.key});
  @override
  State<PdfToolsScreen> createState() => _State();
}

class _State extends State<PdfToolsScreen> {
  String _query = '';

  List<_PdfTool> get _filtered => _query.isEmpty
      ? _pdfTools
      : _pdfTools.where((t) =>
          t.name.toLowerCase().contains(_query.toLowerCase()) ||
          t.description.toLowerCase().contains(_query.toLowerCase())).toList();

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    final filtered = _filtered;

    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(child: Column(children: [
        // ── Header ──────────────────────────────────────────────────────────
        Container(
          padding: const EdgeInsets.fromLTRB(4, 8, 16, 12),
          decoration: BoxDecoration(
            color: c.background,
            border: Border(bottom: BorderSide(color: c.border)),
          ),
          child: Row(children: [
            IconButton(
              icon: Icon(Icons.arrow_back_ios_new_rounded, color: c.foreground, size: 20),
              onPressed: () => Navigator.pop(context),
            ),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('PDF Tools', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: c.foreground)),
              Text('Merge, split, compress & convert PDFs — all offline',
                  style: TextStyle(fontSize: 12, color: c.mutedFg)),
            ])),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: kRed.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text('9 tools', style: TextStyle(fontSize: 12, color: kRed, fontWeight: FontWeight.w600)),
            ),
          ]),
        ),

        // ── Search ───────────────────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: TextField(
            onChanged: (v) => setState(() => _query = v),
            style: TextStyle(fontSize: 14, color: c.foreground),
            decoration: InputDecoration(
              hintText: 'Search PDF tools…',
              hintStyle: TextStyle(color: c.mutedFg, fontSize: 14),
              prefixIcon: Icon(Icons.search_rounded, color: c.mutedFg, size: 20),
              filled: true, fillColor: c.muted,
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            ),
          ),
        ),

        // ── Grid ─────────────────────────────────────────────────────────────
        Expanded(
          child: filtered.isEmpty
              ? Center(child: Text('No tools match "$_query"',
                  style: TextStyle(color: c.mutedFg, fontSize: 14)))
              : GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2, crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: 1.05,
                  ),
                  itemCount: filtered.length,
                  itemBuilder: (_, i) => _PdfToolCard(tool: filtered[i]),
                ),
        ),
      ])),
    );
  }
}

class _PdfToolCard extends StatelessWidget {
  final _PdfTool tool;
  const _PdfToolCard({required this.tool});

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    return GestureDetector(
      onTap: () => Navigator.pushNamed(context, tool.route),
      child: Container(
        decoration: BoxDecoration(
          color: c.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: c.border),
          boxShadow: [BoxShadow(color: tool.color.withValues(alpha: 0.08), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 46, height: 46,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [tool.color, tool.color.withValues(alpha: 0.7)],
                  begin: Alignment.topLeft, end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(tool.icon, color: Colors.white, size: 24),
            ),
            const Spacer(),
            Text(tool.name,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.foreground),
                maxLines: 2, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 3),
            Text(tool.description,
                style: TextStyle(fontSize: 11, color: c.mutedFg),
                maxLines: 1, overflow: TextOverflow.ellipsis),
          ]),
        ),
      ),
    );
  }
}
