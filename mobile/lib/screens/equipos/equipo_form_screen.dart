import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/models.dart';
import '../../services/api.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';

/// 09b · Nuevo / editar equipo (Stepper) — mismos campos que NuevoEquipo.tsx.
/// Devuelve `true` al guardar.
class EquipoFormScreen extends StatefulWidget {
  const EquipoFormScreen({super.key, this.equipoId});
  final String? equipoId;
  @override
  State<EquipoFormScreen> createState() => _EquipoFormScreenState();
}

class _EquipoFormScreenState extends State<EquipoFormScreen> {
  static const _titles = [
    'Identificación',
    'Adquisición',
    'Ubicación y criticidad',
    'Especificaciones',
  ];
  final _forms = List.generate(4, (_) => GlobalKey<FormState>());
  int _step = 0;
  bool _loading = false;
  bool _saving = false;

  final _f = {
    for (final k in [
      'nombre', 'marca', 'modelo', 'serie', 'fabricante', 'paisOrigen',
      'añoFabricacion', 'costoAdquisicion', 'proveedor', 'ubicacion', 'area',
      'responsable', 'voltaje', 'frecuencia', 'potencia', 'dimensiones',
      'peso', 'otros', 'observaciones',
    ])
      k: TextEditingController(),
  };
  DateTime? _fechaAdq;
  EstadoEquipo _estado = EstadoEquipo.activo;
  Criticidad _criticidad = Criticidad.media;

  bool get _isEdit => widget.equipoId != null;

  @override
  void initState() {
    super.initState();
    _f['añoFabricacion']!.text = '${DateTime.now().year}';
    if (_isEdit) _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final e = await Api.getEquipo(widget.equipoId!);
      final s = e.especificaciones;
      _f['nombre']!.text = e.nombre;
      _f['marca']!.text = e.marca;
      _f['modelo']!.text = e.modelo;
      _f['serie']!.text = e.serie;
      _f['fabricante']!.text = e.fabricante;
      _f['paisOrigen']!.text = e.paisOrigen;
      _f['añoFabricacion']!.text = '${e.anoFabricacion}';
      _f['costoAdquisicion']!.text = e.costoAdquisicion % 1 == 0
          ? e.costoAdquisicion.toInt().toString()
          : '${e.costoAdquisicion}';
      _f['proveedor']!.text = e.proveedor;
      _f['ubicacion']!.text = e.ubicacion;
      _f['area']!.text = e.area;
      _f['responsable']!.text = e.responsable;
      for (final k in ['voltaje', 'frecuencia', 'potencia', 'dimensiones', 'peso', 'otros']) {
        _f[k]!.text = s[k] ?? '';
      }
      _f['observaciones']!.text = e.observaciones ?? '';
      _fechaAdq = e.fechaAdquisicion;
      _estado = e.estado;
      _criticidad = e.criticidad;
    } on ApiException catch (e) {
      if (mounted) showToast(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    for (final c in _f.values) {
      c.dispose();
    }
    super.dispose();
  }

  bool _validateStep() {
    final ok = _forms[_step].currentState?.validate() ?? true;
    if (_step == 1 && _fechaAdq == null) {
      showToast(context, 'Selecciona la fecha de adquisición', error: true);
      return false;
    }
    return ok;
  }

  void _next() {
    if (!_validateStep()) return;
    HapticFeedback.lightImpact();
    if (_step < 3) {
      setState(() => _step++);
    } else {
      _save();
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final payload = <String, dynamic>{
      for (final e in _f.entries)
        if (e.key != 'añoFabricacion' && e.key != 'costoAdquisicion')
          e.key: e.value.text.trim(),
      'anoFabricacion': int.tryParse(_f['añoFabricacion']!.text),
      'costoAdquisicion': double.tryParse(_f['costoAdquisicion']!.text) ?? 0,
      'fechaAdquisicion': toApiDate(_fechaAdq!),
      'estado': _estado.name,
      'criticidad': _criticidad.name,
    };
    try {
      if (_isEdit) {
        await Api.updateEquipo(widget.equipoId!, payload);
        if (mounted) showToast(context, 'Equipo actualizado exitosamente');
      } else {
        await Api.createEquipo(payload);
        if (mounted) showToast(context, 'Equipo registrado exitosamente');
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
    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _step--);
      },
      child: Scaffold(
        body: AppBackground(
          child: SafeArea(
            bottom: false,
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Row(children: [
                  CircleIconButton(
                    icon: Icons.close_rounded,
                    tooltip: 'Cancelar',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Container(
                      height: 44,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                          color: c.card.withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(22)),
                      child: Row(children: [
                        for (var i = 0; i < 4; i++) ...[
                          if (i > 0) const SizedBox(width: 6),
                          Expanded(
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 250),
                              height: 6,
                              decoration: BoxDecoration(
                                color: i <= _step ? c.tint : c.field,
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(width: 12),
                        Text('${_step + 1} de 4', style: context.t.labelLarge),
                      ]),
                    ),
                  ),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_isEdit ? 'Editar equipo' : 'Registrar nuevo equipo',
                          style: context.t.bodyMedium),
                      Text(_titles[_step], style: context.t.headlineMedium),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: _loading
                    ? const SkeletonList(rows: 4)
                    : AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        child: KeyedSubtree(
                          key: ValueKey(_step),
                          child: Form(
                            key: _forms[_step],
                            child: ListView(
                              padding: const EdgeInsets.only(bottom: 24),
                              children: _stepFields(context),
                            ),
                          ),
                        ),
                      ),
              ),
              BottomAction(
                child: Row(children: [
                  if (_step > 0) ...[
                    SizedBox(
                      width: 96,
                      child: SoftButton(
                        label: 'Atrás',
                        tone: SoftTone.neutral,
                        height: 56,
                        onPressed: () => setState(() => _step--),
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: GradientButton(
                      label: _step < 3
                          ? 'Siguiente'
                          : _isEdit
                              ? 'Actualizar equipo'
                              : 'Registrar equipo',
                      loading: _saving,
                      onPressed: _loading ? null : _next,
                    ),
                  ),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  List<Widget> _stepFields(BuildContext context) {
    FieldRow f(String key, String label,
            {bool req = true,
            String? hint,
            TextInputType? kb,
            int lines = 1,
            String? Function(String?)? validator}) =>
        FieldRow(
          label: label,
          controller: _f[key]!,
          required: req,
          hint: hint,
          keyboardType: kb,
          maxLines: lines,
          validator: validator,
          inputFormatters: kb == TextInputType.number
              ? [FilteringTextInputFormatter.digitsOnly]
              : null,
        );

    switch (_step) {
      case 0:
        return [
          GroupCard(children: [
            f('nombre', 'Nombre del equipo'),
            f('marca', 'Marca'),
            f('modelo', 'Modelo'),
            f('serie', 'Número de serie'),
          ]),
          const SectionLabel('Fabricante'),
          GroupCard(children: [
            f('fabricante', 'Fabricante'),
            f('paisOrigen', 'País de origen'),
            f('añoFabricacion', 'Año de fabricación',
                kb: TextInputType.number, validator: (v) {
              final y = int.tryParse(v ?? '');
              final max = DateTime.now().year;
              if (y == null) return 'Este campo es obligatorio';
              if (y < 1990 || y > max) return 'Debe estar entre 1990 y $max';
              return null;
            }),
          ]),
        ];
      case 1:
        return [
          GroupCard(children: [
            PickerRow(
              label: 'Fecha de adquisición *',
              value: _fechaAdq == null ? 'Seleccionar' : fDate(_fechaAdq),
              onTap: () async {
                final d = await showDatePicker(
                  context: context,
                  initialDate: _fechaAdq ?? DateTime.now(),
                  firstDate: DateTime(1990),
                  lastDate: DateTime.now(),
                );
                if (d != null) setState(() => _fechaAdq = d);
              },
            ),
            FieldRow(
              label: 'Costo de adquisición (COP)',
              controller: _f['costoAdquisicion']!,
              required: true,
              prefix: '\$ ',
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            ),
            f('proveedor', 'Proveedor'),
          ]),
        ];
      case 2:
        return [
          GroupCard(children: [
            f('ubicacion', 'Ubicación', hint: 'Ej: UCI - Piso 3'),
            f('area', 'Área', hint: 'Ej: Unidad de Cuidados Intensivos'),
            f('responsable', 'Responsable', hint: 'Ej: Dr. Juan Pérez'),
            PickerRow(
              label: 'Estado',
              value: estadoLabel(_estado),
              onTap: () async {
                final v = await pickOption<EstadoEquipo>(context,
                    title: 'Estado',
                    selected: _estado,
                    options: const [
                      (EstadoEquipo.activo, 'Activo'),
                      (EstadoEquipo.mantenimiento, 'En Mantenimiento'),
                      (EstadoEquipo.inactivo, 'Inactivo'),
                    ]);
                if (v != null) setState(() => _estado = v);
              },
            ),
          ]),
          const SectionLabel('Nivel de criticidad'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(children: [
              for (final (k, title, sub, icon) in const [
                (Criticidad.alta, 'Alta', 'Esencial', Icons.warning_amber_rounded),
                (Criticidad.media, 'Media', 'Importante', Icons.error_outline_rounded),
                (Criticidad.baja, 'Baja', 'Auxiliar', Icons.expand_more_rounded),
              ]) ...[
                if (k != Criticidad.alta) const SizedBox(width: 10),
                Expanded(
                  child: _CritCard(
                    selected: _criticidad == k,
                    criticidad: k,
                    title: title,
                    subtitle: sub,
                    icon: icon,
                    onTap: () => setState(() => _criticidad = k),
                  ),
                ),
              ],
            ]),
          ),
        ];
      default:
        return [
          GroupCard(children: [
            f('voltaje', 'Voltaje', req: false, hint: 'Ej: 110-240V AC'),
            f('frecuencia', 'Frecuencia', req: false, hint: 'Ej: 50/60 Hz'),
            f('potencia', 'Potencia', req: false, hint: 'Ej: 150W'),
            f('dimensiones', 'Dimensiones',
                req: false, hint: 'Ej: 35 x 28 x 38 cm'),
            f('peso', 'Peso', req: false, hint: 'Ej: 12.5 kg'),
            f('otros', 'Otras especificaciones',
                req: false,
                lines: 3,
                hint: 'Ingresa especificaciones adicionales...'),
          ]),
          const SectionLabel('Observaciones'),
          GroupCard(children: [
            f('observaciones', 'Observaciones',
                req: false,
                lines: 4,
                hint: 'Ingresa observaciones adicionales sobre el equipo...'),
          ]),
        ];
    }
  }
}

class _CritCard extends StatelessWidget {
  const _CritCard({
    required this.selected,
    required this.criticidad,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });
  final bool selected;
  final Criticidad criticidad;
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final k = criticidadColors(context, criticidad);
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(12),
        height: 104,
        decoration: BoxDecoration(
          color: selected ? k.bg : c.card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
              color: selected ? k.fg : Colors.transparent, width: 1.6),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: k.fg, size: 20),
          const Spacer(),
          Text(title,
              style: context.t.titleMedium
                  ?.copyWith(color: selected ? k.fg : c.ink)),
          Text(subtitle, style: context.t.bodySmall),
        ]),
      ),
    );
  }
}
