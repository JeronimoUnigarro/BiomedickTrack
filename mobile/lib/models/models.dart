// ignore_for_file: constant_identifier_names
// Modelos equivalentes a frontend/src/app/types/index.ts

DateTime? _date(dynamic v) =>
    v == null || v == '' ? null : DateTime.tryParse(v.toString())?.toLocal();

double? _num(dynamic v) {
  if (v == null || v == '') return null;
  if (v is num) return v.toDouble();
  return double.tryParse(v.toString());
}

String _dateOnly(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

String toApiDate(DateTime d) => _dateOnly(d);

/// Las fechas "date" (sin hora) del backend se parsean como fecha local,
/// para que 2026-11-04 no se convierta en 3 nov por la zona horaria.
DateTime? _localDate(dynamic v) {
  if (v == null || v == '') return null;
  final s = v.toString();
  if (s.length == 10) {
    final p = s.split('-');
    if (p.length == 3) {
      return DateTime(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
    }
  }
  return _date(s);
}

enum UserRole { gerencia, ingeniero }

class User {
  User({
    required this.id,
    required this.email,
    required this.nombre,
    required this.apellido,
    required this.role,
    this.telefono,
    this.createdAt,
  });

  final String id;
  final String email;
  final String nombre;
  final String apellido;
  final UserRole role;
  final String? telefono;
  final DateTime? createdAt;

  bool get isGerencia => role == UserRole.gerencia;
  bool get isIngeniero => role == UserRole.ingeniero;
  String get nombreCompleto => '$nombre $apellido'.trim();
  String get iniciales {
    final a = nombre.isNotEmpty ? nombre[0] : '';
    final b = apellido.isNotEmpty ? apellido[0] : '';
    return (a + b).toUpperCase();
  }

  String get rolLabel =>
      isGerencia ? 'Gerencia' : 'Ingeniero biomédico';

  factory User.fromJson(Map<String, dynamic> j) {
    final role = j['role'] ?? (j['rol'] == 'GERENCIA' ? 'gerencia' : 'ingeniero');
    return User(
      id: j['id'].toString(),
      email: j['email'] ?? '',
      nombre: j['nombre'] ?? '',
      apellido: j['apellido'] ?? '',
      role: role == 'gerencia' ? UserRole.gerencia : UserRole.ingeniero,
      telefono: j['telefono'],
      createdAt: _date(j['createdAt']),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'email': email,
        'nombre': nombre,
        'apellido': apellido,
        'role': role.name,
        'telefono': telefono,
        'createdAt': createdAt?.toIso8601String(),
      };
}

enum EstadoEquipo { activo, mantenimiento, inactivo }

enum Criticidad { alta, media, baja }

enum TipoMantenimiento { preventivo, correctivo }

T _enum<T extends Enum>(List<T> values, dynamic v, T fallback) =>
    values.firstWhere((e) => e.name == v, orElse: () => fallback);

class Equipo {
  Equipo({
    required this.id,
    required this.nombre,
    required this.marca,
    required this.modelo,
    required this.serie,
    required this.fabricante,
    required this.paisOrigen,
    required this.anoFabricacion,
    required this.fechaAdquisicion,
    required this.costoAdquisicion,
    required this.proveedor,
    required this.ubicacion,
    required this.area,
    required this.responsable,
    required this.estado,
    required this.criticidad,
    required this.especificaciones,
    required this.accesorios,
    this.observaciones,
    this.ultimoMantenimiento,
    this.proximoMantenimiento,
    this.createdAt,
  });

  final String id;
  final String nombre;
  final String marca;
  final String modelo;
  final String serie;
  final String fabricante;
  final String paisOrigen;
  final int anoFabricacion;
  final DateTime fechaAdquisicion;
  final double costoAdquisicion;
  final String proveedor;
  final String ubicacion;
  final String area;
  final String responsable;
  final EstadoEquipo estado;
  final Criticidad criticidad;
  final Map<String, String> especificaciones;
  final List<String> accesorios;
  final String? observaciones;
  final DateTime? ultimoMantenimiento;
  final DateTime? proximoMantenimiento;
  final DateTime? createdAt;

  factory Equipo.fromJson(Map<String, dynamic> j) {
    final specs = <String, String>{};
    (j['especificaciones'] as Map?)?.forEach((k, v) {
      if (v != null && v.toString().isNotEmpty) specs[k.toString()] = v.toString();
    });
    final year = j['anoFabricacion'] ?? j['añoFabricacion'];
    return Equipo(
      id: j['id'].toString(),
      nombre: j['nombre'] ?? '',
      marca: j['marca'] ?? '',
      modelo: j['modelo'] ?? '',
      serie: j['serie'] ?? '',
      fabricante: j['fabricante'] ?? '',
      paisOrigen: j['paisOrigen'] ?? '',
      anoFabricacion:
          year is int ? year : int.tryParse('$year') ?? DateTime.now().year,
      fechaAdquisicion: _localDate(j['fechaAdquisicion']) ?? DateTime.now(),
      costoAdquisicion: _num(j['costoAdquisicion']) ?? 0,
      proveedor: j['proveedor'] ?? '',
      ubicacion: j['ubicacion'] ?? '',
      area: j['area'] ?? '',
      responsable: j['responsable'] ?? '',
      estado: _enum(EstadoEquipo.values, j['estado'], EstadoEquipo.activo),
      criticidad: _enum(Criticidad.values, j['criticidad'], Criticidad.media),
      especificaciones: specs,
      accesorios: (j['accesorios'] as List?)?.map((e) => '$e').toList() ?? [],
      observaciones: j['observaciones'],
      ultimoMantenimiento: _localDate(j['ultimoMantenimiento']),
      proximoMantenimiento: _localDate(j['proximoMantenimiento']),
      createdAt: _date(j['createdAt']),
    );
  }
}

class Mantenimiento {
  Mantenimiento({
    required this.id,
    required this.equipoId,
    required this.tipo,
    required this.fecha,
    required this.tecnicoResponsable,
    required this.descripcion,
    this.observaciones,
    this.repuestos = const [],
    this.costo,
    this.duracion,
    this.createdBy = '',
    this.createdAt,
  });

  final String id;
  final String equipoId;
  final TipoMantenimiento tipo;
  final DateTime fecha;
  final String tecnicoResponsable;
  final String descripcion;
  final String? observaciones;
  final List<String> repuestos;
  final double? costo;
  final double? duracion;
  final String createdBy;
  final DateTime? createdAt;

  factory Mantenimiento.fromJson(Map<String, dynamic> j) => Mantenimiento(
        id: j['id'].toString(),
        equipoId: j['equipoId'].toString(),
        tipo: _enum(TipoMantenimiento.values, j['tipo'],
            TipoMantenimiento.preventivo),
        fecha: _localDate(j['fecha']) ?? DateTime.now(),
        tecnicoResponsable: j['tecnicoResponsable'] ?? '',
        descripcion: j['descripcion'] ?? '',
        observaciones: j['observaciones'],
        repuestos: (j['repuestos'] as List?)?.map((e) => '$e').toList() ?? [],
        costo: _num(j['costo']),
        duracion: _num(j['duracion']),
        createdBy: j['createdBy'] ?? '',
        createdAt: _date(j['createdAt']),
      );
}

enum TipoAlerta {
  mantenimiento_vencido,
  mantenimiento_proximo,
  equipo_critico,
  equipo_inactivo,
}

class Alerta {
  Alerta({
    required this.id,
    required this.equipoId,
    required this.equipoNombre,
    required this.tipo,
    required this.mensaje,
    required this.prioridad,
    required this.fecha,
    required this.leida,
  });

  final String id;
  final String equipoId;
  final String equipoNombre;
  final TipoAlerta tipo;
  final String mensaje;
  final Criticidad prioridad;
  final DateTime fecha;
  final bool leida;

  Alerta copyWith({bool? leida}) => Alerta(
        id: id,
        equipoId: equipoId,
        equipoNombre: equipoNombre,
        tipo: tipo,
        mensaje: mensaje,
        prioridad: prioridad,
        fecha: fecha,
        leida: leida ?? this.leida,
      );

  factory Alerta.fromJson(Map<String, dynamic> j) => Alerta(
        id: j['id'].toString(),
        equipoId: j['equipoId'].toString(),
        equipoNombre: j['equipoNombre'] ?? '',
        tipo: _enum(TipoAlerta.values, j['tipo'], TipoAlerta.equipo_critico),
        mensaje: j['mensaje'] ?? '',
        prioridad: _enum(Criticidad.values, j['prioridad'], Criticidad.media),
        fecha: _date(j['fecha']) ?? DateTime.now(),
        leida: j['leida'] == true,
      );
}

class Bitacora {
  Bitacora({
    required this.id,
    required this.equipoId,
    required this.fecha,
    required this.usuario,
    required this.accion,
    required this.detalles,
    this.firmaDigital,
  });

  final String id;
  final String equipoId;
  final DateTime fecha;
  final String usuario;
  final String accion;
  final String detalles;
  final String? firmaDigital;

  factory Bitacora.fromJson(Map<String, dynamic> j) => Bitacora(
        id: j['id'].toString(),
        equipoId: j['equipoId'].toString(),
        fecha: _date(j['fecha']) ?? DateTime.now(),
        usuario: j['usuario'] ?? '',
        accion: j['accion'] ?? '',
        detalles: j['detalles'] ?? '',
        firmaDigital: j['firmaDigital'],
      );
}
