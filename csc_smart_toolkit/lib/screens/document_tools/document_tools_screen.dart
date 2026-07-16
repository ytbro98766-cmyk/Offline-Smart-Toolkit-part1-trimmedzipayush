import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/theme_provider.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_constants.dart';

class _DocTool {
  final String name, description, route;
  final IconData icon;
  final Color color;
  const _DocTool(this.name, this.description, this.icon, this.color, this.route);
}

const _docTools = [
  _DocTool('Aadhaar Tools',       'Crop, layout & print Aadhaar cards',   Icons.credit_card,        kOrange,  AppConstants.routeDocAadhaar),
  _DocTool('PAN Card Tools',      'Crop, print-layout PAN card copies',   Icons.payment,             kCyan,    AppConstants.routeDocPan),
  _DocTool('Voter ID Tools',      'Front/Back crop & print ready',        Icons.how_to_vote,         kGreen,   AppConstants.routeDocVoterId),
  _DocTool('Driving License',     'Front/Back detection & print',         Icons.drive_eta,           kBlue,    AppConstants.routeDocDrivingLicense),
  _DocTool('Passport Tools',      'Passport crop, sizes & PDF export',    Icons.book_outlined,       kIndigo,  AppConstants.routeDocPassport),
  _DocTool('Signature Tools',     'Remove bg, transparent PNG export',    Icons.draw,                kPink,    AppConstants.routeDocSignature),
  _DocTool('Stamp Maker',         'Round & square official stamps',       Icons.verified,            kRed,     AppConstants.routeDocStampMaker),
  _DocTool('ID Card Generator',   'Student, Employee & Visitor ID cards', Icons.badge_outlined,      kPurple,  AppConstants.routeDocIdCard),
];

class DocumentToolsScreen extends StatefulWidget {
  const DocumentToolsScreen({super.key});
  @override
  State<DocumentToolsScreen> createState() => _State();
}

class _State extends State<DocumentToolsScreen> {
  String _query = '';

  List<_DocTool> get _filtered => _query.isEmpty
      ? _docTools
      : _docTools.where((t) =>
          t.name.toLowerCase().contains(_query.toLowerCase()) ||
          t.description.toLowerCase().contains(_query.toLowerCase())).toList();

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    final filtered = _filtered;

    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: Column(children: [
          // ── Header ────────────────────────────────────────────────────────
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
                Text('Document Tools',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: c.foreground)),
                Text('Print-ready documents & ID cards',
                    style: TextStyle(fontSize: 12, color: c.mutedFg)),
              ])),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: kOrange.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text('8 tools',
                    style: TextStyle(fontSize: 12, color: kOrange, fontWeight: FontWeight.w600)),
              ),
            ]),
          ),

          // ── Search bar ────────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'Search document tools…',
                hintStyle: TextStyle(color: c.mutedFg, fontSize: 14),
                prefixIcon: Icon(Icons.search_rounded, color: c.mutedFg),
                filled: true, fillColor: c.muted,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none),
              ),
              style: TextStyle(color: c.foreground),
            ),
          ),

          // ── Offline badge ─────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: kOrange.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: kOrange.withValues(alpha: 0.2)),
              ),
              child: Row(children: [
                const Icon(Icons.wifi_off_rounded, size: 16, color: kOrange),
                const SizedBox(width: 8),
                Expanded(child: Text(
                  '100% Offline • All processing done locally — no uploads, no cloud',
                  style: const TextStyle(fontSize: 12, color: kOrange),
                )),
              ]),
            ),
          ),

          // ── Grid ─────────────────────────────────────────────────────────
          Expanded(
            child: filtered.isEmpty
                ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(Icons.search_off_rounded, size: 48, color: c.mutedFg),
                    const SizedBox(height: 12),
                    Text('No tools found for "$_query"',
                        style: TextStyle(color: c.mutedFg)),
                  ]))
                : GridView.builder(
                    padding: const EdgeInsets.all(12),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2, childAspectRatio: 1.08,
                      crossAxisSpacing: 10, mainAxisSpacing: 10,
                    ),
                    itemCount: filtered.length,
                    itemBuilder: (_, i) => _DocToolCard(tool: filtered[i]),
                  ),
          ),
        ]),
      ),
    );
  }
}

class _DocToolCard extends StatelessWidget {
  final _DocTool tool;
  const _DocToolCard({required this.tool});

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
          boxShadow: [BoxShadow(
            color: tool.color.withValues(alpha: 0.08),
            blurRadius: 8, offset: const Offset(0, 2),
          )],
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
