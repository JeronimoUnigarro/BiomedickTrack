import '../config.dart';
import '../models/models.dart';
import '../services/api.dart';

/// Misma lógica que EscanearQR.tsx / EquipoDetalle.tsx.
String friendlyQrCode(String id) {
  final hash = id.codeUnits.fold<int>(0, (s, c) => s + c);
  return 'QR-${((hash % 999) + 1).toString().padLeft(3, '0')}';
}

String qrValueFor(Equipo e) {
  if (AppConfig.webUrl.isEmpty) return e.id;
  return '${AppConfig.webUrl}/equipos/${e.id}?qr=${friendlyQrCode(e.id)}';
}

final _uuid = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
    caseSensitive: false);

String? extractEquipoId(String value) {
  final trimmed = value.trim();
  if (_uuid.hasMatch(trimmed)) return trimmed;
  final uri = Uri.tryParse(trimmed);
  if (uri != null && uri.hasScheme) {
    final m = RegExp(r'/equipos/([^/?#]+)').firstMatch(uri.path);
    return m?.group(1);
  }
  final m = RegExp(r'(?:^|/)equipos/([^/?#]+)').firstMatch(trimmed);
  if (m != null) return m.group(1);
  final eq = RegExp(r'^eq-[\w-]+$', caseSensitive: false).firstMatch(trimmed);
  return eq?.group(0);
}

/// Resuelve el texto leído (URL, UUID o QR-001) al equipo correspondiente.
/// Devuelve null si no corresponde a ningún equipo.
Future<Equipo?> resolveEquipo(String raw) async {
  final id = extractEquipoId(raw);
  if (id != null) {
    try {
      return await Api.getEquipo(id);
    } on ApiException catch (e) {
      if (e.statusCode == 404) return null;
      rethrow;
    }
  }
  final friendly = raw.trim().toUpperCase();
  if (RegExp(r'^QR-\d{3}$').hasMatch(friendly)) {
    final equipos = await Api.getEquipos();
    for (final e in equipos) {
      if (friendlyQrCode(e.id) == friendly) return e;
    }
  }
  return null;
}
