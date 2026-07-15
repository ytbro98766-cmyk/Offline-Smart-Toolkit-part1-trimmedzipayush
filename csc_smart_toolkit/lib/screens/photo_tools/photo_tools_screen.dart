import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/theme_provider.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_constants.dart';

class _PhotoTool {
  final String id, name, description, route;
  final IconData icon;
  final Color color;
  const _PhotoTool(this.id, this.name, this.description, this.icon, this.color, this.route);
}

const _tools = [
  _PhotoTool('bg-remove',    'Background Remove', 'Remove photo background',         Icons.auto_fix_high,          kGreen,   AppConstants.routeBgRemove),
  _PhotoTool('passport',     'Passport Photo',    'Create passport size photos',      Icons.portrait,               kBlue,    AppConstants.routePassport),
  _PhotoTool('photo-resize', 'Photo Resize',      'Resize to any dimension',          Icons.photo_size_select_large,kCyan,    AppConstants.routeResize),
  _PhotoTool('photo-crop',   'Photo Crop',        'Crop freely or with ratio',        Icons.crop,                   kAmber,   AppConstants.routeCrop),
  _PhotoTool('compress',     'Photo Compress',    'Reduce photo file size',           Icons.compress,               kOrange,  AppConstants.routeCompress),
  _PhotoTool('enhance',      'Photo Enhance',     'Brightness, contrast, saturation', Icons.auto_awesome,           kPurple,  AppConstants.routeEnhance),
  _PhotoTool('rotate-flip',  'Rotate & Flip',     'Rotate 90°/180° or flip',          Icons.rotate_right,           kIndigo,  AppConstants.routeRotateFlip),
  _PhotoTool('mirror',       'Mirror Tool',       'Mirror horizontally/vertically',   Icons.flip,                   kSlate,   AppConstants.routeMirror),
  _PhotoTool('converter',    'Image Converter',   'Convert between formats',          Icons.transform,              kPink,    AppConstants.routeConverter),
  _PhotoTool('watermark',    'Watermark Tool',    'Add text watermarks',              Icons.branding_watermark,     kGreen,   AppConstants.routeWatermark),
  _PhotoTool('batch-resize', 'Batch Resize',      'Resize multiple images',           Icons.photo_library,          kBlue,    AppConstants.routeBatchResize),
  _PhotoTool('face-center',  'Face Center Tool',  'Auto-center face in photo',        Icons.face,                   kCyan,    AppConstants.routeFaceCenter),
  _PhotoTool('white-bg',     'White Background',  'Add white background',             Icons.crop_square,            kSlate,   AppConstants.routeWhiteBg),
  _PhotoTool('blue-bg',      'Blue Background',   'Add passport blue background',     Icons.rectangle,              kBlue,    AppConstants.routeBlueBg),
  _PhotoTool('red-bg',       'Red Background',    'Add red background',               Icons.rectangle,              kRed,     AppConstants.routeRedBg),
  _PhotoTool('transparent',  'Transparent PNG',   'Export as transparent PNG',        Icons.image_not_supported,    kPurple,  AppConstants.routeTransparent),
];

class PhotoToolsScreen extends StatefulWidget {
  const PhotoToolsScreen({super.key});
  @override
  State<PhotoToolsScreen> createState() => _PhotoToolsScreenState();
}

class _PhotoToolsScreenState extends State<PhotoToolsScreen> {
  String _query = '';

  List<_PhotoTool> get _filtered => _query.isEmpty
      ? _tools
      : _tools.where((t) =>
          t.name.toLowerCase().contains(_query.toLowerCase()) ||
          t.description.toLowerCase().contains(_query.toLowerCase())).toList();

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    final filtered = _filtered;

    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: Column(
          children: [
            // ── Header ──────────────────────────────────────────────────────
            Container(
              padding: const EdgeInsets.fromLTRB(4, 8, 16, 12),
              decoration: BoxDecoration(
                color: c.background,
                border: Border(bottom: BorderSide(color: c.border)),
              ),
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(Icons.arrow_back_ios_new_rounded, color: c.foreground, size: 20),
                    onPressed: () => Navigator.pop(context),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Photo Tools',
                            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: c.foreground)),
                        Text('Professional photo editing tools',
                            style: TextStyle(fontSize: 12, color: c.mutedFg)),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: kGreen.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text('${_tools.length} tools',
                        style: const TextStyle(fontSize: 12, color: kGreen, fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            ),

            // ── Search Bar ───────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: TextField(
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: 'Search photo tools…',
                  hintStyle: TextStyle(color: c.mutedFg, fontSize: 14),
                  prefixIcon: Icon(Icons.search_rounded, color: c.mutedFg),
                  filled: true,
                  fillColor: c.muted,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
                style: TextStyle(color: c.foreground),
              ),
            ),

            // ── Offline Badge ─────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: kGreen.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: kGreen.withOpacity(0.2)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.wifi_off_rounded, size: 16, color: kGreen),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '100% Offline • All processing done locally on your device',
                        style: TextStyle(fontSize: 12, color: kGreen.shade700 ?? kGreen),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ── Grid ─────────────────────────────────────────────────────────
            Expanded(
              child: filtered.isEmpty
                  ? _NoResults(query: _query, c: c)
                  : GridView.builder(
                      padding: const EdgeInsets.all(12),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        childAspectRatio: 1.1,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                      ),
                      itemCount: filtered.length,
                      itemBuilder: (_, i) => _ToolGridCard(tool: filtered[i]),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ToolGridCard extends StatelessWidget {
  final _PhotoTool tool;
  const _ToolGridCard({required this.tool});

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    return GestureDetector(
      onTap: () => Navigator.pushNamed(context, tool.route),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        decoration: BoxDecoration(
          color: c.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: c.border),
          boxShadow: [
            BoxShadow(
              color: tool.color.withOpacity(0.08),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46, height: 46,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [tool.color, tool.color.withOpacity(0.7)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(tool.icon, color: Colors.white, size: 24),
              ),
              const Spacer(),
              Text(tool.name,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: c.foreground,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis),
              const SizedBox(height: 3),
              Text(tool.description,
                  style: TextStyle(fontSize: 11, color: c.mutedFg),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
      ),
    );
  }
}

class _NoResults extends StatelessWidget {
  final String query;
  final dynamic c;
  const _NoResults({required this.query, required this.c});
  @override
  Widget build(BuildContext context) => Center(
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(Icons.search_off_rounded, size: 48, color: c.mutedFg as Color),
      const SizedBox(height: 12),
      Text('No tools found for "$query"', style: TextStyle(color: c.mutedFg as Color)),
    ]),
  );
}

extension on Color {
  Color? get shade700 => null; // Placeholder — Color doesn't have shade
}
