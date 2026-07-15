import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/theme_provider.dart';
import '../providers/app_provider.dart';
import '../models/tool_model.dart';

class SearchModal extends StatefulWidget {
  const SearchModal({super.key});

  static Future<void> show(BuildContext context) => showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const SearchModal(),
  );

  @override
  State<SearchModal> createState() => _SearchModalState();
}

class _SearchModalState extends State<SearchModal> {
  final _ctrl = TextEditingController();
  List<ToolModel> _results = [];

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _search(String q) {
    final app = context.read<AppProvider>();
    setState(() => _results = app.search(q));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      maxChildSize: 0.95,
      minChildSize: 0.5,
      builder: (_, scrollCtrl) => Container(
        decoration: BoxDecoration(
          color: c.background,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 8),
            Container(width: 40, height: 4, decoration: BoxDecoration(
              color: c.border, borderRadius: BorderRadius.circular(2))),
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                controller: _ctrl,
                autofocus: true,
                onChanged: _search,
                decoration: InputDecoration(
                  hintText: 'Search tools…',
                  hintStyle: TextStyle(color: c.mutedFg),
                  prefixIcon: Icon(Icons.search, color: c.mutedFg),
                  filled: true,
                  fillColor: c.muted,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
                style: TextStyle(color: c.foreground),
              ),
            ),
            if (_ctrl.text.isNotEmpty && _results.isEmpty)
              Padding(
                padding: const EdgeInsets.all(32),
                child: Column(children: [
                  Icon(Icons.search_off, size: 48, color: c.mutedFg),
                  const SizedBox(height: 12),
                  Text('No tools found for "${_ctrl.text}"',
                      style: TextStyle(color: c.mutedFg)),
                ]),
              ),
            Expanded(
              child: ListView.builder(
                controller: scrollCtrl,
                itemCount: _results.length,
                itemBuilder: (_, i) {
                  final t = _results[i];
                  return ListTile(
                    leading: Container(
                      width: 40, height: 40,
                      decoration: BoxDecoration(
                        color: t.color.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(t.icon, color: t.color, size: 22),
                    ),
                    title: Text(t.name, style: TextStyle(color: c.foreground, fontWeight: FontWeight.w500)),
                    subtitle: Text(t.category, style: TextStyle(color: c.mutedFg, fontSize: 12)),
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.pushNamed(context, t.route);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
