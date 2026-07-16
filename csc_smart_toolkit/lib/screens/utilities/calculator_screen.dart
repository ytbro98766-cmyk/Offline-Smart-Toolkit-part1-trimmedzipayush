import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../providers/theme_provider.dart';
import '../../utils/app_colors.dart';

class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({super.key});
  @override
  State<CalculatorScreen> createState() => _State();
}

class _State extends State<CalculatorScreen> {
  String _display = '0';
  String _expression = '';
  double _a = 0;
  String _op = '';
  bool _newNumber = true;

  final List<String> _history = [];

  void _onDigit(String d) {
    setState(() {
      if (_newNumber) { _display = d == '.' ? '0.' : d; _newNumber = false; }
      else {
        if (d == '.' && _display.contains('.')) return;
        if (_display == '0' && d != '.') _display = d;
        else _display += d;
      }
    });
  }

  void _onOp(String op) {
    setState(() {
      _a = double.tryParse(_display) ?? 0;
      _op = op;
      _expression = '$_display $op';
      _newNumber = true;
    });
  }

  void _onEquals() {
    if (_op.isEmpty) return;
    final b = double.tryParse(_display) ?? 0;
    double result = 0;
    switch (_op) {
      case '+': result = _a + b; break;
      case '−': result = _a - b; break;
      case '×': result = _a * b; break;
      case '÷': result = b != 0 ? _a / b : double.nan; break;
      case '%': result = _a % b; break;
    }
    final expr = '$_expression $_display = ${_fmt(result)}';
    setState(() {
      _history.insert(0, expr);
      if (_history.length > 20) _history.removeLast();
      _display = _fmt(result);
      _expression = '';
      _op = '';
      _newNumber = true;
    });
  }

  void _clear() => setState(() { _display = '0'; _expression = ''; _op = ''; _a = 0; _newNumber = true; });
  void _backspace() {
    setState(() {
      if (_display.length <= 1 || (_display.length == 2 && _display.startsWith('-'))) {
        _display = '0'; _newNumber = true;
      } else {
        _display = _display.substring(0, _display.length - 1);
      }
    });
  }

  void _special(String fn) {
    final v = double.tryParse(_display) ?? 0;
    double result = switch (fn) {
      'sqrt' => math.sqrt(v),
      'sq'   => v * v,
      '1/x'  => v != 0 ? 1 / v : double.nan,
      '+/-'  => -v,
      _      => v,
    };
    setState(() { _display = _fmt(result); _newNumber = true; });
  }

  static String _fmt(double v) {
    if (v.isNaN) return 'Error';
    if (v.isInfinite) return 'Infinity';
    if (v == v.roundToDouble() && v.abs() < 1e12) return v.toInt().toString();
    return v.toStringAsPrecision(10).replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        backgroundColor: c.background, surfaceTintColor: Colors.transparent,
        leading: IconButton(icon: Icon(Icons.arrow_back_ios_new_rounded, color: c.foreground, size: 20),
            onPressed: () => Navigator.pop(context)),
        title: Text('Calculator', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: c.foreground)),
        actions: [
          if (_history.isNotEmpty)
            IconButton(icon: Icon(Icons.history_rounded, color: c.mutedFg, size: 22),
              onPressed: () => _showHistory(context)),
        ],
        bottom: PreferredSize(preferredSize: const Size.fromHeight(1), child: Divider(color: c.border, height: 1)),
      ),
      body: Column(children: [
        // Display
        Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
          width: double.infinity, color: c.card,
          child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(_expression, style: TextStyle(fontSize: 14, color: c.mutedFg), maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 4),
            GestureDetector(
              onLongPress: () {
                Clipboard.setData(ClipboardData(text: _display));
                ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Copied!'), duration: Duration(seconds: 1)));
              },
              child: Text(_display, style: TextStyle(fontSize: 40, fontWeight: FontWeight.w300, color: c.foreground),
                  maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ]),
        ),

        // Buttons
        Expanded(child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(children: [
            // Special functions row
            Row(children: [
              _Btn('√', c, color: kSlate, onTap: () => _special('sqrt')),
              _Btn('x²', c, color: kSlate, onTap: () => _special('sq')),
              _Btn('1/x', c, color: kSlate, onTap: () => _special('1/x')),
              _Btn('%', c, color: kSlate, onTap: () => _onOp('%')),
            ]),
            const SizedBox(height: 6),
            Row(children: [
              _Btn('AC', c, color: kRed, onTap: _clear),
              _Btn('+/−', c, color: kSlate, onTap: () => _special('+/-')),
              _Btn('⌫', c, color: kAmber, onTap: _backspace),
              _Btn('÷', c, color: kOrange, onTap: () => _onOp('÷'), isOp: true, activeOp: _op),
            ]),
            const SizedBox(height: 4),
            _numRow(['7', '8', '9'], '×', c),
            const SizedBox(height: 4),
            _numRow(['4', '5', '6'], '−', c),
            const SizedBox(height: 4),
            _numRow(['1', '2', '3'], '+', c),
            const SizedBox(height: 4),
            Row(children: [
              _Btn('0', c, flex: 2, onTap: () => _onDigit('0')),
              _Btn('.', c, onTap: () => _onDigit('.')),
              _Btn('=', c, color: kGreen, onTap: _onEquals),
            ]),
          ]),
        )),
      ]),
    );
  }

  Widget _numRow(List<String> nums, String op, dynamic c) => Row(children: [
    ...nums.map((n) => _Btn(n, c, onTap: () => _onDigit(n))),
    _Btn(op, c, color: kOrange, onTap: () => _onOp(op), isOp: true, activeOp: _op),
  ]);

  void _showHistory(BuildContext context) {
    final c = context.read<ThemeProvider>().colors;
    showModalBottomSheet(context: context, backgroundColor: c.card, shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => Column(children: [
        Padding(padding: const EdgeInsets.all(16), child: Row(children: [
          Text('History', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: c.foreground)),
          const Spacer(),
          TextButton(onPressed: () { setState(() => _history.clear()); Navigator.pop(context); },
              child: const Text('Clear', style: TextStyle(color: kRed))),
        ])),
        Expanded(child: ListView.separated(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: _history.length,
          separatorBuilder: (_, __) => Divider(color: c.border, height: 1),
          itemBuilder: (_, i) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Text(_history[i], style: TextStyle(fontSize: 13, color: c.foreground, fontFamily: 'monospace')),
          ),
        )),
      ]),
    );
  }
}

class _Btn extends StatelessWidget {
  final String label;
  final dynamic c;
  final Color? color;
  final int flex;
  final VoidCallback? onTap;
  final bool isOp;
  final String activeOp;
  const _Btn(this.label, this.c, {this.color, this.flex = 1, this.onTap, this.isOp = false, this.activeOp = ''});

  @override
  Widget build(BuildContext context) {
    final isActive = isOp && activeOp == label;
    final bg = isActive ? (color ?? kSlate).withValues(alpha: 0.2) : c.card;
    final fg = color ?? c.foreground;
    return Expanded(flex: flex, child: Padding(
      padding: const EdgeInsets.all(3),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 60,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: isActive ? (color ?? kSlate) : c.border),
          ),
          child: Center(child: Text(label, style: TextStyle(
            fontSize: 20, fontWeight: FontWeight.w500,
            color: fg,
          ))),
        ),
      ),
    ));
  }
}
