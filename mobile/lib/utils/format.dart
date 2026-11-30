import 'package:intl/intl.dart';

import '../models/models.dart';

const _locale = 'es_CO';

String fDate(DateTime? d) =>
    d == null ? 'N/A' : DateFormat('d MMM y', _locale).format(d).replaceAll('.', '');

String fDateShort(DateTime d) =>
    DateFormat('d MMM', _locale).format(d).replaceAll('.', '');

String fDateTime(DateTime d) =>
    DateFormat("d MMM y · h:mm a", _locale).format(d).replaceAll('.', '');

String fTime(DateTime d) => DateFormat('h:mm a', _locale).format(d);

String fLongToday(DateTime d) {
  final s = DateFormat("EEEE, d 'de' MMMM", _locale).format(d);
  return s[0].toUpperCase() + s.substring(1);
}

String fMoney(num? v) =>
    '\$ ${NumberFormat.decimalPattern(_locale).format(v ?? 0)}';

/// Igual que la web: "$1.2M"
String fMillions(num v) => '\$${(v / 1000000).toStringAsFixed(1)}M';

String fHours(num v) =>
    '${v % 1 == 0 ? v.toInt() : v.toStringAsFixed(1)} h';

String capitalize(String s) =>
    s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

String estadoLabel(EstadoEquipo e) => switch (e) {
      EstadoEquipo.activo => 'Activo',
      EstadoEquipo.mantenimiento => 'En mantenimiento',
      EstadoEquipo.inactivo => 'Inactivo',
    };

String criticidadLabel(Criticidad c) => 'Criticidad ${c.name}';

String tipoLabel(TipoMantenimiento t) => capitalize(t.name);

DateTime dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Días hasta el próximo mantenimiento (negativo = vencido).
int? diasParaMantenimiento(Equipo e) {
  final p = e.proximoMantenimiento;
  if (p == null) return null;
  return dayOnly(p).difference(dayOnly(DateTime.now())).inDays;
}

String dayGroupLabel(DateTime d) {
  final today = dayOnly(DateTime.now());
  final day = dayOnly(d);
  final diff = today.difference(day).inDays;
  final base = DateFormat("EEEE d MMM", _locale).format(d).replaceAll('.', '');
  if (diff == 0) return 'Hoy · $base';
  if (diff == 1) return 'Ayer · $base';
  return capitalize(base);
}

String initials(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
  return parts.take(2).map((p) => p[0].toUpperCase()).join();
}
