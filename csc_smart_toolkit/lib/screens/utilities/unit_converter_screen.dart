import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/theme_provider.dart';
import '../../utils/app_colors.dart';

class UnitConverterScreen extends StatefulWidget {
  const UnitConverterScreen({super.key});
  @override
  State<UnitConverterScreen> createState() => _State();
}

class _State extends State<UnitConverterScreen> {
  int _catIdx = 0;
  int _fromIdx = 0;
  int _toIdx = 1;
  final _ctrl = TextEditingController();
  String _result = '';

  // ── Category definitions (base unit, name, units with to-base factor)
  static const _categories = [
    _Cat('Length', Icons.straighten_rounded, kBlue, [
      _Unit('Millimetre (mm)', 0.001), _Unit('Centimetre (cm)', 0.01),
      _Unit('Metre (m)', 1), _Unit('Kilometre (km)', 1000),
      _Unit('Inch (in)', 0.0254), _Unit('Foot (ft)', 0.3048),
      _Unit('Yard (yd)', 0.9144), _Unit('Mile (mi)', 1609.344),
    ]),
    _Cat('Weight', Icons.monitor_weight_rounded, kGreen, [
      _Unit('Milligram (mg)', 0.000001), _Unit('Gram (g)', 0.001),
      _Unit('Kilogram (kg)', 1), _Unit('Tonne (t)', 1000),
      _Unit('Ounce (oz)', 0.028349), _Unit('Pound (lb)', 0.453592),
    ]),
    _Cat('Area', Icons.crop_square_rounded, kAmber, [
      _Unit('Square mm (mm²)', 0.000001), _Unit('Square cm (cm²)', 0.0001),
      _Unit('Square metre (m²)', 1), _Unit('Square km (km²)', 1e6),
      _Unit('Hectare (ha)', 10000), _Unit('Acre', 4046.856),
      _Unit('Square foot (ft²)', 0.092903), _Unit('Square inch (in²)', 0.000645),
    ]),
    _Cat('Volume', Icons.water_drop_rounded, kCyan, [
      _Unit('Millilitre (ml)', 0.001), _Unit('Litre (L)', 1),
      _Unit('Cubic metre (m³)', 1000), _Unit('Gallon (US)', 3.78541),
      _Unit('Pint (US)', 0.473176), _Unit('Fluid oz (US)', 0.029574),
      _Unit('Tablespoon (tbsp)', 0.014787), _Unit('Teaspoon (tsp)', 0.004929),
    ]),
    _Cat('Temperature', Icons.thermostat_rounded, kOrange, [
      _Unit('Celsius (°C)', 1), _Unit('Fahrenheit (°F)', 1), _Unit('Kelvin (K)', 1),
    ]),
    _Cat('Speed', Icons.speed_rounded, kRed, [
      _Unit('m/s', 1), _Unit('km/h', 0.277778), _Unit('mph', 0.44704),
      _Unit('knot', 0.514444), _Unit('ft/s', 0.3048),
    ]),
    _Cat('Data', Icons.storage_rounded, kPurple, [
      _Unit('Bit (b)', 0.000000125), _Unit('Byte (B)', 0.000001),
      _Unit('Kilobyte (KB)', 0.001), _Unit('Megabyte (MB)', 1),
      _Unit('Gigabyte (GB)', 1024), _Unit('Terabyte (TB)', 1048576),
    ]),
  ];

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  _Cat get _cat => _categories[_catIdx];

  void _convert() {
    final v = double.tryParse(_ctrl.text);
    if (v == null) { setState(() => _result = ''); return; }
    final cat = _cat;
    double res;
    if (cat.name == 'Temperature') {
      // Special temperature handling
      double celsius;
      switch (_fromIdx) {
        case 0: celsius = v; break;
        case 1: celsius = (v - 32) * 5 / 9; break;
        default: celsius = v - 273.15;
      }
      res = switch (_toIdx) {
        0 => celsius,
        1 => celsius * 9 / 5 + 32,
        _ => celsius + 273.15,
      };
    } else {
      final baseValue = v * cat.units[_fromIdx].factor;
      res = baseValue / cat.units[_toIdx].factor;
    }
    final formatted = res == res.roundToDouble() && res.abs() < 1e12
        ? res.toInt().toString()
        : res.toStringAsPrecision(8).replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
    setState(() => _result = formatted);
  }

  void _swap() => setState(() { final t = _fromIdx; _fromIdx = _toIdx; _toIdx = t; _convert(); });

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ThemeProvider>().colors;
    final cat = _cat;
    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        backgroundColor: c.background, surfaceTintColor: Colors.transparent,
        leading: IconButton(icon: Icon(Icons.arrow_back_ios_new_rounded, color: c.foreground, size: 20),
            onPressed: () => Navigator.pop(context)),
        title: Text('Unit Converter', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: c.foreground)),
        bottom: PreferredSize(preferredSize: const Size.fromHeight(1), child: Divider(color: c.border, height: 1)),
      ),
      body: Column(children: [
        // Category selector
        Container(height: 56, color: c.card, padding: const EdgeInsets.symmetric(vertical: 8),
          child: ListView.builder(
            scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: _categories.length,
            itemBuilder: (_, i) {
              final sel = _catIdx == i;
              final ct = _categories[i];
              return GestureDetector(
                onTap: () => setState(() { _catIdx = i; _fromIdx = 0; _toIdx = 1; _result = ''; }),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: sel ? ct.color.withValues(alpha: 0.12) : c.background,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: sel ? ct.color : c.border, width: sel ? 2 : 1),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(ct.icon, size: 16, color: sel ? ct.color : c.mutedFg),
                    const SizedBox(width: 6),
                    Text(ct.name, style: TextStyle(fontSize: 12, fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
                        color: sel ? ct.color : c.mutedFg)),
                  ]),
                ),
              );
            },
          )),

        Expanded(child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            // From
            _UnitDropdown('From', _fromIdx, cat, c, cat.color,
                onChanged: (i) { setState(() { _fromIdx = i; _result = ''; _ctrl.clear(); }); }),
            const SizedBox(height: 12),

            // Input
            TextField(
              controller: _ctrl, onChanged: (_) => _convert(),
              keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
              style: TextStyle(color: c.foreground, fontSize: 18),
              decoration: InputDecoration(
                hintText: '0', hintStyle: TextStyle(color: c.mutedFg),
                filled: true, fillColor: c.card,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: c.border)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: c.border)),
              ),
            ),
            const SizedBox(height: 12),

            // Swap
            Center(child: GestureDetector(
              onTap: _swap,
              child: Container(
                width: 44, height: 44,
                decoration: BoxDecoration(
                  color: cat.color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: cat.color.withValues(alpha: 0.3)),
                ),
                child: Icon(Icons.swap_vert_rounded, color: cat.color),
              ),
            )),
            const SizedBox(height: 12),

            // To
            _UnitDropdown('To', _toIdx, cat, c, cat.color,
                onChanged: (i) { setState(() { _toIdx = i; _convert(); }); }),
            const SizedBox(height: 16),

            // Result
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [cat.color, cat.color.withValues(alpha: 0.7)],
                    begin: Alignment.topLeft, end: Alignment.bottomRight),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Result', style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.8))),
                const SizedBox(height: 4),
                Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Expanded(child: Text(
                    _result.isEmpty ? '–' : _result,
                    style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w700, color: Colors.white),
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                  )),
                  if (_result.isNotEmpty) Text(cat.units[_toIdx].name.split('(').last.replaceAll(')', '').trim(),
                      style: TextStyle(fontSize: 14, color: Colors.white.withValues(alpha: 0.8))),
                ]),
              ]),
            ),
          ]),
        )),
      ]),
    );
  }
}

class _UnitDropdown extends StatelessWidget {
  final String label;
  final int value;
  final _Cat cat;
  final dynamic c;
  final Color color;
  final ValueChanged<int> onChanged;
  const _UnitDropdown(this.label, this.value, this.cat, this.c, this.color, {required this.onChanged});

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(label, style: TextStyle(fontSize: 12, color: c.mutedFg)),
    const SizedBox(height: 4),
    Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(12),
          border: Border.all(color: c.border)),
      child: DropdownButtonHideUnderline(child: DropdownButton<int>(
        value: value, isExpanded: true,
        dropdownColor: c.card,
        style: TextStyle(color: c.foreground, fontSize: 14),
        items: cat.units.asMap().entries.map((e) => DropdownMenuItem(
          value: e.key, child: Text(e.value.name),
        )).toList(),
        onChanged: (v) { if (v != null) onChanged(v); },
      )),
    ),
  ]);
}

class _Cat {
  final String name; final IconData icon; final Color color; final List<_Unit> units;
  const _Cat(this.name, this.icon, this.color, this.units);
}

class _Unit {
  final String name; final double factor;
  const _Unit(this.name, this.factor);
}
