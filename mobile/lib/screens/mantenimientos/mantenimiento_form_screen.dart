import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/models.dart';
import '../../services/api.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';

/// 11 · Registrar / editar mantenimiento — mismos campos que el modal de
/// Mantenimientos.tsx. Devuelve `true` al guardar.
class MantenimientoFormScreen extends StatefulWidget {
  const MantenimientoFormScreen({
    super.key,
    required this.equipos,
    this.equipo,
    this.editing,
  });

  final List<Equipo> equipos;
  final Equipo? equipo; // equipo preseleccionado
  final Mantenimiento? editing;

  static Future<bool?> open(
    BuildContext context, {
    required List<Equipo> equipos,
    Equipo? equipo,
    Mantenimiento? editing,
  }) =>
      Navigator.of(context).push<bool>(MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => MantenimientoFormScreen(
            equipos: equipos, equipo: equipo, editing: editing),
      ));

  @override
  State<MantenimientoFormScreen> createState() =>
      _MantenimientoFormScreenState();
}

class _MantenimientoFormScreenState extends State<MantenimientoFormScreen> {
  final _form = GlobalKey<FormState>();
  late String? _equipoId;
  late TipoMantenimiento _tipo;
  late DateTime _fecha;
  late final _tecnico = TextEditingController();
  late final _descripcion = TextEditingController();
  late final _observaciones = TextEditingController();
  late final _costo = TextEditingController();
  late final _duracion = TextEditingController();
  late final _repuestos = TextEditingController();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final m = widget.editing;
    _equipoId = m?.equipoId ?? widget.equipo?.id;
    _tipo = m?.tipo ?? TipoMantenimiento.preventivo;
    _fecha = m?.fecha ?? DateTime.now();
    if (m != null) {
      _tecnico.text = m.tecnicoResponsable;
      _descripcion.text = m.descripcion;
      _observaciones.text = m.observaciones ?? '';
      _costo.text = m.costo != null && m.costo! > 0 ? _num(m.costo!) : '';
      _duracion.text =
          m.duracion != null && m.duracion! > 0 ? _num(m.duracion!) : '';
      _repuestos.text = m.repuestos.join(', ');
    }
  }

  String _num(double v) => v % 1 == 0 ? v.toInt().toString() : v.toString();

  @override
  void dispose() {
    for (final c in [
      _tecnico, _descripcion, _observaciones, _costo, _duracion, _repuestos
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Equipo? get _equipo =>
      widget.equipos.where((e) => e.id == _equipoId).firstOrNull ??
      (widget.equipo?.id == _equipoId ? widget.equipo : null);

  Future<void> _pickEquipo() async {
    final v = await pickOption<String>(
      context,
      title: 'Selecciona un equipo',
      selected: _equipoId,
      options: [for (final e in widget.equipos) (e.id, e.nombre)],
    );
    if (v != null) setState(() => _equipoId = v);
  }

  Future<void> _pickFecha() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _fecha,
      firstDate: DateTime(2000),
      lastDate: DateTime(DateTime.now().year + 5),
    );
    if (d != null) setState(() => _fecha = d);
  }

  Future<void> _save() async {
    if (_equipoId == null) {
      showToast(context, 'Selecciona un equipo', error: true);
      return;
    }
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    final payload = <String, dynamic>{
      'equipoId': _equipoId,
      'tipo': _tipo.name,
      'fecha': toApiDate(_fecha),
      'tecnicoResponsable': _tecnico.text.trim(),
      'descripcion': _descripcion.text.trim(),
      'observaciones': _observaciones.text.trim(),
      'costo': _costo.text.isEmpty ? null : double.tryParse(_costo.text),
      'duracion': _duracion.text.isEmpty
          ? null
          : double.tryParse(_duracion.text.replaceAll(',', '.')),
      'repuestos': _repuestos.text,
    };
    try {
      if (widget.editing != null) {
        await Api.updateMantenimiento(widget.editing!.id, payload);
        if (mounted) showToast(context, 'Mantenimiento actualizado exitosamente');
      } else {
        await Api.createMantenimiento(payload);
        if (mounted) showToast(context, 'Mantenimiento registrado exitosamente');
      }
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (mounted) showToast(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final eq = _equipo;
    final isEdit = widget.editing != null;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Form(
          key: _form,
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 16, 4),
              child: Row(children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancelar'),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                      isEdit ? 'Editar mantenimiento' : 'Nuevo mantenimiento',
                      style: context.t.titleMedium?.copyWith(fontSize: 17)),
                ),
              ]),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(top: 8, bottom: 24),
                children: [
                  CardBox(
                    padding: const EdgeInsets.all(12),
                    onTap: widget.equipo == null || isEdit ? _pickEquipo : null,
                    child: Row(children: [
                      eq == null
                          ? IconTile(Icons.add_rounded,
                              fg: c.tint, bg: c.tintSoft, size: 52)
                          : EquipoArt(eq.nombre, size: 52),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(eq?.nombre ?? 'Selecciona un equipo',
                                style: context.t.titleMedium),
                            if (eq != null)
                              Text(
                                  '${eq.serie} · ${eq.area} · criticidad ${eq.criticidad.name}',
                                  style: context.t.bodyMedium),
                          ],
                        ),
                      ),
                      if (widget.equipo == null || isEdit)
                        Icon(Icons.unfold_more_rounded, color: c.text2),
                    ]),
                  ),
                  const SizedBox(height: 14),
                  _TipoToggle(
                      value: _tipo, onChanged: (t) => setState(() => _tipo = t)),
                  const SizedBox(height: 14),
                  GroupCard(children: [
                    PickerRow(
                      label: 'Fecha',
                      value: fDate(_fecha),
                      icon: Icons.calendar_today_rounded,
                      iconBg: const Color(0xFFEF5350),
                      onTap: _pickFecha,
                    ),
                    _NumberRow(
                      label: 'Duración',
                      suffix: 'h',
                      controller: _duracion,
                      icon: Icons.schedule_rounded,
                      iconBg: const Color(0xFF3B82F6),
                      decimal: true,
                    ),
                    _NumberRow(
                      label: 'Costo',
                      prefix: '\$ ',
                      suffix: 'COP',
                      controller: _costo,
                      icon: Icons.attach_money_rounded,
                      iconBg: const Color(0xFF22B07D),
                    ),
                  ]),
                  const SectionLabel('Detalle'),
                  GroupCard(children: [
                    FieldRow(
                        label: 'Técnico responsable',
                        controller: _tecnico,
                        required: true),
                    FieldRow(
                        label: 'Descripción',
                        controller: _descripcion,
                        required: true,
                        maxLines: 3),
                    FieldRow(
                        label: 'Observaciones',
                        controller: _observaciones,
                        maxLines: 2),
                    FieldRow(
                        label: 'Repuestos',
                        controller: _repuestos,
                        hint: 'Filtro, sensor'),
                  ]),
                ],
              ),
            ),
            BottomAction(
              child: GradientButton(
                label: isEdit ? 'Actualizar mantenimiento' : 'Guardar mantenimiento',
                loading: _saving,
                onPressed: _save,
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _TipoToggle extends StatelessWidget {
  const _TipoToggle({required this.value, required this.onChanged});
  final TipoMantenimiento value;
  final ValueChanged<TipoMantenimiento> onChanged;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    Widget opt(TipoMantenimiento t, String label) {
      final sel = t == value;
      return Expanded(
        child: GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            onChanged(t);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: sel ? c.card : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (sel) ...[
                Icon(Icons.check_rounded, size: 18, color: c.tintText),
                const SizedBox(width: 6),
              ],
              Text(label,
                  style: context.t.labelLarge?.copyWith(
                      fontWeight: sel ? FontWeight.w700 : FontWeight.w500)),
            ]),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
            color: c.field, borderRadius: BorderRadius.circular(13)),
        child: Row(children: [
          opt(TipoMantenimiento.preventivo, 'Preventivo'),
          opt(TipoMantenimiento.correctivo, 'Correctivo'),
        ]),
      ),
    );
  }
}

class _NumberRow extends StatelessWidget {
  const _NumberRow({
    required this.label,
    required this.controller,
    required this.icon,
    required this.iconBg,
    this.prefix,
    this.suffix,
    this.decimal = false,
  });
  final String label;
  final TextEditingController controller;
  final IconData icon;
  final Color iconBg;
  final String? prefix;
  final String? suffix;
  final bool decimal;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
              color: iconBg, borderRadius: BorderRadius.circular(9)),
          child: Icon(icon, color: Colors.white, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(child: Text(label, style: context.t.bodyLarge)),
        SizedBox(
          width: 150,
          child: TextField(
            controller: controller,
            textAlign: TextAlign.right,
            keyboardType: TextInputType.numberWithOptions(decimal: decimal),
            inputFormatters: [
              FilteringTextInputFormatter.allow(
                  decimal ? RegExp(r'[0-9.,]') : RegExp(r'[0-9]')),
            ],
            style: context.t.titleMedium?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()]),
            decoration: InputDecoration(
              isDense: true,
              hintText: '0',
              prefixText: prefix,
              suffixText: suffix,
              suffixStyle: context.t.bodySmall,
              fillColor: c.field,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none),
              focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: c.tint, width: 1.5)),
            ),
          ),
        ),
      ]),
    );
  }
}
