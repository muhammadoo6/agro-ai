import 'package:flutter/material.dart';

import '../../core/localization/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../services/dose_calculator.dart';

/// Калькулятор: сколько препарата (или удобрения) и воды нужно на участок и на бак.
class DoseCalculatorScreen extends StatefulWidget {
  const DoseCalculatorScreen({super.key});

  @override
  State<DoseCalculatorScreen> createState() => _DoseCalculatorScreenState();
}

class _DoseCalculatorScreenState extends State<DoseCalculatorScreen> {
  final _area = TextEditingController(text: '10');
  final _norm = TextEditingController();
  final _water = TextEditingController(text: '300');
  final _tank = TextEditingController(text: '16');
  AreaUnit _unit = AreaUnit.sotix;
  bool _liquid = true;

  @override
  void dispose() {
    for (final c in [_area, _norm, _water, _tank]) {
      c.dispose();
    }
    super.dispose();
  }

  String _fmt(double v) {
    final s = v >= 100 ? v.toStringAsFixed(0) : v.toStringAsFixed(v >= 10 ? 1 : 2);
    return s.contains('.') ? s.replaceFirst(RegExp(r'\.?0+$'), '').replaceAll('.', ',') : s;
  }

  Widget _field(TextEditingController c, String label, Key key) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
          key: key,
          controller: c,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
          onChanged: (_) => setState(() {}),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final big = l.t(_liquid ? 'u_l' : 'u_kg');
    final small = l.t(_liquid ? 'u_ml' : 'u_g');
    final r = computeDose(
      area: parseNum(_area.text) ?? 0,
      unit: _unit,
      normPerHa: parseNum(_norm.text) ?? 0,
      waterPerHa: parseNum(_water.text) ?? 0,
      tankLiters: parseNum(_tank.text) ?? 0,
    );
    String amount(double v) => v < 1 ? '${_fmt(v * 1000)} $small' : '${_fmt(v)} $big';

    return Scaffold(
      appBar: AppBar(title: Text(l.t('dose_title'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          Row(
            children: [
              Expanded(child: _field(_area, l.t('dose_area'), const Key('dose_area'))),
              const SizedBox(width: 12),
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: SegmentedButton<AreaUnit>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(value: AreaUnit.sotix, label: Text(l.t('unit_sotix'))),
                    ButtonSegment(value: AreaUnit.hectare, label: Text(l.t('unit_ha'))),
                  ],
                  selected: {_unit},
                  onSelectionChanged: (v) => setState(() => _unit = v.first),
                ),
              ),
            ],
          ),
          Row(
            children: [
              Expanded(child: _field(_norm, l.t('dose_norm'), const Key('dose_norm'))),
              const SizedBox(width: 12),
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: SegmentedButton<bool>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(value: true, label: Text('${l.t('u_l')}/${l.t('unit_ha')}')),
                    ButtonSegment(value: false, label: Text('${l.t('u_kg')}/${l.t('unit_ha')}')),
                  ],
                  selected: {_liquid},
                  onSelectionChanged: (v) => setState(() => _liquid = v.first),
                ),
              ),
            ],
          ),
          Row(
            children: [
              Expanded(child: _field(_water, l.t('dose_water'), const Key('dose_water'))),
              const SizedBox(width: 12),
              Expanded(child: _field(_tank, l.t('dose_tank'), const Key('dose_tank'))),
            ],
          ),
          if (r == null)
            Card(
              child: ListTile(
                leading: const Icon(Icons.edit_note),
                title: Text(l.t('dose_fill')),
              ),
            )
          else
            Card(
              key: const Key('dose_result'),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${l.t('dose_per_tank')} (${_fmt(parseNum(_tank.text)!)} ${l.t('u_l')})',
                        style: Theme.of(context).textTheme.labelLarge),
                    Text(amount(r.productPerTank),
                        key: const Key('dose_per_tank_value'),
                        style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            color: AppColors.primary, fontWeight: FontWeight.w800)),
                    const Divider(height: 24),
                    _row(l.t('dose_total'), amount(r.product)),
                    _row(l.t('dose_water_total'), '${_fmt(r.water)} ${l.t('u_l')}'),
                    _row(l.t('dose_tanks'), '${r.tanks}'),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.warning.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.health_and_safety_outlined, color: AppColors.warning),
                const SizedBox(width: 8),
                Expanded(child: Text(l.t('dose_safety'))),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(String a, String b) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Expanded(child: Text(a)),
            Text(b, style: const TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
      );
}
