import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../providers/theme_provider.dart';
import '../../utils/app_colors.dart';

class TextToolsScreen extends StatefulWidget {
  const TextToolsScreen({super.key});
  @override
  State<TextToolsScreen> createState() => _State();
}

class _State extends State<TextToolsScreen> {
  final _inCtrl  = TextEditingController();
  final _outCtrl = TextEditingController();
  String _input = '';
  String _output = '';

  @override
  void dispose() { _inCtrl.dispose(); _outCtrl.dispose(); super.dispose(); }

  void _apply(String Function(String) fn) {
    final result = fn(_input);
    setState(() { _output = result; _outCtrl.text = result; });
  }

  void _copy() {
    Clipboard.setData(ClipboardData(text: _output));
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Copied to clipboard!'), duration: Duration(seconds: 1)));
  }

  String _toTitleCase(String s) => s.split(' ').map((w) =>
      w.isEmpty ? '' : w[0].toUpperCase() + w.substring(1).toLowerCase()).join(' ');

  String _toSentenceCase(String s) => s.split('. ').map((sentence) {
    final t = sentence.trim();
    return t.isEmpty ? '' : t[0].toUpperCase() + t.substring(1);
  }).join('. ');

  String _removeExtraSpaces(String s) => s.replaceAll(RegExp(r' {2,}'), ' ').trim();
  String _removeAllSpaces(String s) => s.replaceAll(' ', '');
  String _reverseText(String s) => s.split('').reversed.join();
  String _reverseWords(String s) => s.split(' ').reversed.join(' ');
  String _removeDuplicateLines(String s) {
    final lines = s.split('\n');
    final seen = <String>{};
    return lines.where((l) => seen.add(l.trim())).join('\n');
  }
  String _sortLines(String s) => (s.split('\n')..sort()).join('\n');
  String _lineCount(String s) => '${s.split('\n').length} lines';
  String _wordCount(String s) => '${s.trim().isEmpty ? 0 : s.trim().split(RegExp(r'\s+')).length} words';
  String _charCount(String s) => '${s.length} characters (${s.replaceAll(' ', '').length} without spaces)';

  int get _wc => _input.trim().isEmpty ? 0 : _input.trim().split(RegExp(r'\s+')).length;
  int get _cc => _input.length;
  int get _lc => _input.isEmpty ? 0 : _input.split('\n').length;

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        backgroundColor: c.background, surfaceTintColor: Colors.transparent,
        leading: IconButton(icon: Icon(Icons.arrow_back_ios_new_rounded, color: c.foreground, size: 20),
            onPressed: () => Navigator.pop(context)),
        title: Text('Text Tools', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: c.foreground)),
        bottom: PreferredSize(preferredSize: const Size.fromHeight(1), child: Divider(color: c.border, height: 1)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          // Stats row
          if (_input.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(10), border: Border.all(color: c.border)),
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                _Stat('$_wc', 'Words', kBlue),
                _Stat('$_cc', 'Chars', kPurple),
                _Stat('$_lc', 'Lines', kGreen),
              ]),
            ),

          // Input
          TextField(
            controller: _inCtrl,
            onChanged: (v) => setState(() => _input = v),
            style: TextStyle(color: c.foreground, fontSize: 13),
            maxLines: 5, minLines: 3,
            decoration: InputDecoration(
              hintText: 'Type or paste text here…',
              hintStyle: TextStyle(color: c.mutedFg),
              filled: true, fillColor: c.card,
              contentPadding: const EdgeInsets.all(14),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: c.border)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: c.border)),
              suffixIcon: _inCtrl.text.isNotEmpty
                  ? IconButton(icon: Icon(Icons.clear_rounded, size: 18, color: c.mutedFg),
                      onPressed: () => setState(() { _inCtrl.clear(); _input = ''; _output = ''; _outCtrl.clear(); }))
                  : null,
            ),
          ),
          const SizedBox(height: 12),

          // Operations
          _SectionTitle('Case Conversion'),
          const SizedBox(height: 6),
          Wrap(spacing: 8, runSpacing: 8, children: [
            _OpChip('UPPERCASE',     kBlue,   () => _apply((s) => s.toUpperCase())),
            _OpChip('lowercase',     kCyan,   () => _apply((s) => s.toLowerCase())),
            _OpChip('Title Case',    kGreen,  () => _apply(_toTitleCase)),
            _OpChip('Sentence case', kAmber,  () => _apply(_toSentenceCase)),
          ]),
          const SizedBox(height: 12),

          _SectionTitle('Rearrange'),
          const SizedBox(height: 6),
          Wrap(spacing: 8, runSpacing: 8, children: [
            _OpChip('Reverse Text',  kOrange, () => _apply(_reverseText)),
            _OpChip('Reverse Words', kRed,    () => _apply(_reverseWords)),
            _OpChip('Sort Lines',    kPurple, () => _apply(_sortLines)),
            _OpChip('Remove Dup Lines', kPink,() => _apply(_removeDuplicateLines)),
          ]),
          const SizedBox(height: 12),

          _SectionTitle('Clean Up'),
          const SizedBox(height: 6),
          Wrap(spacing: 8, runSpacing: 8, children: [
            _OpChip('Trim',             kSlate,   () => _apply((s) => s.trim())),
            _OpChip('Remove Extra Spaces', kSlateDk, () => _apply(_removeExtraSpaces)),
            _OpChip('Remove All Spaces', kGreen,  () => _apply(_removeAllSpaces)),
            _OpChip('Remove Line Breaks', kBlue,  () => _apply((s) => s.replaceAll('\n', ' '))),
          ]),
          const SizedBox(height: 12),

          _SectionTitle('Count'),
          const SizedBox(height: 6),
          Wrap(spacing: 8, runSpacing: 8, children: [
            _OpChip('Word Count',   kIndigo,  () => _apply(_wordCount)),
            _OpChip('Char Count',   kPurple,  () => _apply(_charCount)),
            _OpChip('Line Count',   kCyan,    () => _apply(_lineCount)),
          ]),

          if (_output.isNotEmpty) ...[
            const SizedBox(height: 16),
            _SectionTitle('Result'),
            const SizedBox(height: 6),
            Container(
              decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(12), border: Border.all(color: c.border)),
              child: Column(children: [
                TextField(
                  controller: _outCtrl,
                  style: TextStyle(color: c.foreground, fontSize: 13),
                  maxLines: null, readOnly: true,
                  decoration: InputDecoration(
                    contentPadding: const EdgeInsets.all(14),
                    border: InputBorder.none,
                  ),
                ),
                Divider(color: c.border, height: 1),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                    TextButton.icon(
                      onPressed: _copy,
                      icon: const Icon(Icons.copy_rounded, size: 16),
                      label: const Text('Copy Result'),
                      style: TextButton.styleFrom(foregroundColor: kBlue),
                    ),
                    TextButton.icon(
                      onPressed: () {
                        _inCtrl.text = _output; _input = _output;
                        _outCtrl.clear(); _output = '';
                        setState(() {});
                      },
                      icon: const Icon(Icons.arrow_upward_rounded, size: 16),
                      label: const Text('Use as Input'),
                      style: TextButton.styleFrom(foregroundColor: kGreen),
                    ),
                  ]),
                ),
              ]),
            ),
          ],
          const SizedBox(height: 32),
        ]),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);
  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    return Text(text, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: c.mutedFg));
  }
}

class _OpChip extends StatelessWidget {
  final String label; final Color color; final VoidCallback onTap;
  const _OpChip(this.label, this.color, this.onTap);
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color)),
    ),
  );
}

class _Stat extends StatelessWidget {
  final String value, label; final Color color;
  const _Stat(this.value, this.label, this.color);
  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [
    Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: color)),
    Text(label, style: TextStyle(fontSize: 10, color: context.watch<ThemeProvider>().colors.mutedFg)),
  ]);
}
