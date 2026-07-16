import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/theme_provider.dart';
import '../../utils/app_constants.dart';

class AdvancedPhotoToolsScreen extends StatefulWidget {
  const AdvancedPhotoToolsScreen({super.key});

  @override
  State<AdvancedPhotoToolsScreen> createState() => _AdvancedPhotoToolsScreenState();
}

class _AdvancedPhotoToolsScreenState extends State<AdvancedPhotoToolsScreen>
    with TickerProviderStateMixin {
  final _searchCtrl = TextEditingController();
  String _query = '';
  late AnimationController _fadeCtrl;
  late Animation<double> _fadeAnim;

  static const _tools = [
    _Tool('adv-enhance',    'Advanced Enhance',     'Auto AI-ready enhancement with 15 controls',   Icons.auto_awesome,            Color(0xFF8B5CF6), AppConstants.routeAdvancedEnhance),
    _Tool('batch-proc',     'Batch Processing',     'Process multiple images in a queue',            Icons.photo_library,           Color(0xFF3B82F6), AppConstants.routeBatchProcessing),
    _Tool('smart-face',     'Smart Face Center',    'Auto-detect & align for passport/visa',         Icons.face_retouching_natural, Color(0xFF10B981), AppConstants.routeSmartFaceCenter),
    _Tool('smart-bg',       'Smart Background',     'Solid, gradient, blur & custom backgrounds',    Icons.layers,                  Color(0xFF06B6D4), AppConstants.routeSmartBackground),
    _Tool('metadata',       'Metadata Tool',        'View, remove & export EXIF metadata',           Icons.info_outline,            Color(0xFFF59E0B), AppConstants.routeMetadata),
    _Tool('dpi-tool',       'DPI Converter',        'Convert for print: 72–600 DPI',                 Icons.print,                   Color(0xFFEF4444), AppConstants.routeDpiTool),
    _Tool('bulk-wm',        'Bulk Watermark',       'Apply text/logo watermark to many images',      Icons.branding_watermark,      Color(0xFFF97316), AppConstants.routeBulkWatermark),
    _Tool('img-compare',    'Image Comparison',     'Side-by-side slider comparison tool',           Icons.compare,                 Color(0xFF6366F1), AppConstants.routeImageComparison),
    _Tool('dup-finder',     'Duplicate Finder',     'Detect & remove duplicate images',              Icons.content_copy,            Color(0xFFEC4899), AppConstants.routeDuplicateFinder),
    _Tool('img-info',       'Image Information',    'Full technical details of any image',           Icons.image_search,            Color(0xFF64748B), AppConstants.routeImageInfo),
  ];

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 400));
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
    _fadeCtrl.forward();
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  List<_Tool> get _filtered => _query.isEmpty
      ? _tools
      : _tools.where((t) =>
          t.name.toLowerCase().contains(_query.toLowerCase()) ||
          t.desc.toLowerCase().contains(_query.toLowerCase())).toList();

  @override
  Widget build(BuildContext context) {
    final c   = context.watch<ThemeProvider>().colors;
    final isDark = context.watch<ThemeProvider>().isDark;

    return Scaffold(
      backgroundColor: c.background,
      body: FadeTransition(
        opacity: _fadeAnim,
        child: CustomScrollView(
          slivers: [
            // ── Hero App Bar ───────────────────────────────────────────────
            SliverAppBar(
              expandedHeight: 160,
              pinned: true,
              backgroundColor: c.background,
              surfaceTintColor: Colors.transparent,
              leading: IconButton(
                icon: Icon(Icons.arrow_back_ios_new_rounded, color: c.foreground, size: 20),
                onPressed: () => Navigator.pop(context),
              ),
              flexibleSpace: FlexibleSpaceBar(
                collapseMode: CollapseMode.parallax,
                background: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: isDark
                          ? [const Color(0xFF1E1B4B), const Color(0xFF0F172A)]
                          : [const Color(0xFF4F46E5), const Color(0xFF7C3AED)],
                    ),
                  ),
                  child: SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 48, 20, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Row(children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(Icons.auto_awesome, color: Colors.white, size: 24),
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Advanced Photo Tools',
                                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white)),
                                  Text('Professional-grade · AI-Ready · 100% Offline',
                                      style: TextStyle(fontSize: 11, color: Colors.white70)),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.18),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text('10 tools',
                                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white)),
                            ),
                          ]),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // ── Search ─────────────────────────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                child: Container(
                  decoration: BoxDecoration(
                    color: c.muted,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: c.border),
                  ),
                  child: Row(children: [
                    const SizedBox(width: 12),
                    Icon(Icons.search, color: c.mutedFg, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _searchCtrl,
                        onChanged: (v) => setState(() => _query = v),
                        style: TextStyle(color: c.foreground, fontSize: 14),
                        decoration: InputDecoration(
                          hintText: 'Search advanced tools…',
                          hintStyle: TextStyle(color: c.mutedFg, fontSize: 14),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(vertical: 13),
                        ),
                      ),
                    ),
                    if (_query.isNotEmpty)
                      IconButton(
                        icon: Icon(Icons.close, size: 18, color: c.mutedFg),
                        onPressed: () { _searchCtrl.clear(); setState(() => _query = ''); },
                      ),
                  ]),
                ),
              ),
            ),

            // ── Offline badge ──────────────────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981).withOpacity(0.08),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFF10B981).withOpacity(0.25)),
                  ),
                  child: const Row(children: [
                    Icon(Icons.wifi_off, size: 14, color: Color(0xFF10B981)),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text('100% Offline • No internet required • All processing done locally',
                          style: TextStyle(fontSize: 11, color: Color(0xFF10B981))),
                    ),
                  ]),
                ),
              ),
            ),

            // ── Grid ───────────────────────────────────────────────────────
            _filtered.isEmpty
                ? SliverFillRemaining(
                    child: Center(
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Icon(Icons.search_off, size: 56, color: c.mutedFg),
                        const SizedBox(height: 12),
                        Text('No tools found for "$_query"',
                            style: TextStyle(color: c.mutedFg, fontSize: 14)),
                      ]),
                    ),
                  )
                : SliverPadding(
                    padding: const EdgeInsets.fromLTRB(10, 0, 10, 32),
                    sliver: SliverGrid(
                      delegate: SliverChildBuilderDelegate(
                        (ctx, i) => _ToolCard(tool: _filtered[i], c: c),
                        childCount: _filtered.length,
                      ),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        childAspectRatio: 0.82,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                      ),
                    ),
                  ),
          ],
        ),
      ),
    );
  }
}

// ── Tool Data ──────────────────────────────────────────────────────────────────
class _Tool {
  final String id, name, desc, route;
  final IconData icon;
  final Color color;
  const _Tool(this.id, this.name, this.desc, this.icon, this.color, this.route);
}

// ── Tool Card ──────────────────────────────────────────────────────────────────
class _ToolCard extends StatelessWidget {
  final _Tool tool;
  final dynamic c;
  const _ToolCard({required this.tool, required this.c});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: c.card,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.pushNamed(context, tool.route),
        borderRadius: BorderRadius.circular(24),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: c.border),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [tool.color.withOpacity(0.12), tool.color.withOpacity(0.03)],
            ),
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 52, height: 52,
                decoration: BoxDecoration(
                  color: tool.color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(tool.icon, color: tool.color, size: 26),
              ),
              const Spacer(),
              Text(tool.name,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: c.foreground),
                  maxLines: 2),
              const SizedBox(height: 4),
              Text(tool.desc,
                  style: TextStyle(fontSize: 10.5, color: c.mutedFg, height: 1.4),
                  maxLines: 3),
              const SizedBox(height: 10),
              Row(children: [
                const Spacer(),
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: tool.color.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(Icons.arrow_forward_ios_rounded, size: 12, color: tool.color),
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}
