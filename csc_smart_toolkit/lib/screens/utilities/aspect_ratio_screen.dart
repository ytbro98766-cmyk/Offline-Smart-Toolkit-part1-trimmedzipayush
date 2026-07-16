import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../providers/theme_provider.dart';
import '../../utils/app_colors.dart';

class AspectRatioScreen extends StatefulWidget {
  const AspectRatioScreen({super.key});
  @override
  State<AspectRatioScreen> createState() => _State();
}

class _State extends State<AspectRatioScreen> {
  final _wCtrl = TextEditingController();
  final _hCtrl = TextEditingController();
  final _newWCtrl = TextEditingController();
  final _newHCtrl = TextEditingController();
  String _ratio = '';
  String _newH = '';
  String _newW = '';
  String _mode = 'find'; // find | calculate

  static const _presets = [
    ('1:1', 1.0), ('4:3', 4/3), ('3:2', 3/2), ('16:9', 16/9),
    ('9:16', 9/16), ('4:5', 4/5), ('21:9', 21/9), ('A4', 1/1.41421),
  ];

  @override
  void dispose() {
    _wCtrl.dispose(); _hCtrl.dispose(); _newWCtrl.dispose(); _newHCtrl.dispose();
    super.dispose();
  }

  int _gcd(int a, int b) => b == 0 ? a : _gcd(b, a % b);

  void _findRatio() {
    final w = int.tryParse(_wCtrl.text) ?? 0;
    final h = int.tryParse(_hCtrl.text) ?? 0;
    if (w <= 0 || h <= 0) { setState(() => _ratio = ''); return; }
    final g = _gcd(w, h);
    setState(() => _ratio = '${w ~/ g}:${h ~/ g}');
  }

  void _calcFromW() {
    final rat = double.tryParse(_newWCtrl.text) ?? 0;
    final w = int.tryParse(_wCtrl.text) ?? 0;
    final h = int.tryParse(_hCtrl.text) ?? 0;
    if (w <= 0 || h <= 0 || rat <= 0) return;
    final newH = (rat * h / w).round();
    setState(() { _newH = newH.toString(); _newHCtrl.text = _newH; });
  }

  void _calcFromH() {
    final rat = double.tryParse(_newHCtrl.text) ?? 0;
    final w = int.tryParse(_wCtrl.text) ?? 0;
    final h = int.tryParse(_hCtrl.text) ?? 0;
    if (w <= 0 || h <= 0 || rat <= 0) return;
    final newW = (rat * w / h).round();
    setState(() { _newW = newW.toString(); _newWCtrl.text = _newW; });
  }

  void _applyPreset(double r) {
    // Set ratio as 1000:xxx for display
    final h = (1000 / r).round();
    _wCtrl.text = '1000'; _hCtrl.text = '$h';
    _findRatio();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    final wv = int.tryParse(_wCtrl.text) ?? 0;
    final hv = int.tryParse(_hCtrl.text) ?? 0;

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        backgroundColor: c.background, surfaceTintColor: Colors.transparent,
        leading: IconButton(icon: Icon(Icons.arrow_back_ios_new_rounded, color: c.foreground, size: 20),
            onPressed: () => Navigator.pop(context)),
        title: Text('Aspect Ratio', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: c.foreground)),
        bottom: PreferredSize(preferredSize: const Size.fromHeight(1), child: Divider(color: c.border, height: 1)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          // Preset chips
          Wrap(spacing: 8, runSpacing: 8, children: _presets.map((p) => GestureDetector(
            onTap: () => _applyPreset(p.$2),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: kCyan.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(8),
                border: Border.all(color: kCyan.withValues(alpha: 0.3)),
              ),
              child: Text(p.$1, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: kCyan)),
            ),
          )).toList()),
          const SizedBox(height: 16),

          // W × H input
          Text('Original Dimensions', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: c.mutedFg)),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: _DimField('Width (px)', _wCtrl, c, onChanged: (_) { _findRatio(); _calcFromH(); })),
            Padding(padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text('×', style: TextStyle(fontSize: 20, color: c.mutedFg))),
            Expanded(child: _DimField('Height (px)', _hCtrl, c, onChanged: (_) { _findRatio(); _calcFromW(); })),
          ]),

          // Ratio display
          if (_ratio.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [kCyan, kCyan.withValues(alpha: 0.7)],
                    begin: Alignment.topLeft, end: Alignment.bottomRight),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(children: [
                Text('Aspect Ratio', style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.8))),
                const SizedBox(height: 4),
                Text(_ratio, style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w800, color: Colors.white)),
                if (wv > 0 && hv > 0) ...[
                  const SizedBox(height: 6),
                  // Preview rectangle
                  Center(child: Container(
                    width: 120, height: 120 * hv / wv > 80 ? 80 : 120 * hv / wv,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.25), borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.6)),
                    ),
                  )),
                ],
              ]),
            ),
            const SizedBox(height: 16),

            // Calculate new dimensions
            Text('Scale to New Size', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: c.mutedFg)),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: _DimField('New Width', _newWCtrl, c, onChanged: (_) => _calcFromW())),
              Padding(padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text('×', style: TextStyle(fontSize: 20, color: c.mutedFg))),
              Expanded(child: _DimField('New Height', _newHCtrl, c, onChanged: (_) => _calcFromH())),
            ]),
            const SizedBox(height: 8),
            Container(padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(10), border: Border.all(color: c.border)),
              child: Text(
                'Enter either New Width or New Height — the other value will be calculated automatically to preserve the $_ratio ratio.',
                style: TextStyle(fontSize: 11, color: c.mutedFg),
              )),
          ],
          const SizedBox(height: 32),
        ]),
      ),
    );
  }
}

class _DimField extends StatelessWidget {
  final String hint; final TextEditingController ctrl; final dynamic c;
  final ValueChanged<String> onChanged;
  const _DimField(this.hint, this.ctrl, this.c, {required this.onChanged});
  @override
  Widget build(BuildContext context) => TextField(
    controller: ctrl, onChanged: onChanged,
    keyboardType: TextInputType.number,
    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
    style: TextStyle(color: c.foreground),
    decoration: InputDecoration(
      hintText: hint, hintStyle: TextStyle(color: c.mutedFg, fontSize: 12),
      filled: true, fillColor: c.card,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: c.border)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: c.border)),
    ),
  );
}
