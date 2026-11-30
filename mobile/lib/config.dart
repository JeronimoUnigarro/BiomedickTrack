/// Configuración de entorno.
///
/// La app NO se conecta directo a la base de datos: consume la misma API
/// FastAPI que usa el frontend web (que a su vez usa MySQL).
///
/// Para apuntar a otra API (por ejemplo tu backend local):
///   flutter run --dart-define=API_URL=http://10.0.2.2:8000/api
/// (10.0.2.2 es "localhost" del computador visto desde el emulador Android).
class AppConfig {
  static const apiUrl = String.fromEnvironment(
    'API_URL',
    defaultValue:
        'https://biomedictrack-hwedf8cag6dbc2db.eastus-01.azurewebsites.net/api',
  );

  /// URL pública del frontend web. Si se define, los QR generados en la app
  /// usan el mismo formato que la web: {WEB_URL}/equipos/{id}?qr=QR-001.
  /// Si se deja vacía, el QR contiene solo el ID del equipo (ambos lectores,
  /// web y móvil, lo reconocen).
  static const webUrl = String.fromEnvironment('WEB_URL', defaultValue: '');
}
