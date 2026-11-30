import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config.dart';
import '../models/models.dart';

class ApiException implements Exception {
  ApiException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;
  bool get isUnauthorized => statusCode == 401;
  @override
  String toString() => message;
}

/// Cliente HTTP equivalente a frontend/src/app/services/api-client.ts.
/// Todas las respuestas tienen la forma {success, data?, error?, message?}.
class ApiClient {
  ApiClient._();
  static final instance = ApiClient._();

  String? token;

  /// Se invoca cuando la API responde 401 (sesión vencida).
  void Function()? onUnauthorized;

  Future<dynamic> request(String path,
      {String method = 'GET', Object? body}) async {
    final uri = Uri.parse('${AppConfig.apiUrl}$path');
    final headers = <String, String>{
      if (body != null) 'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
    http.Response res;
    try {
      final encoded = body == null ? null : jsonEncode(body);
      final Future<http.Response> future = switch (method) {
        'POST' => http.post(uri, headers: headers, body: encoded),
        'PUT' => http.put(uri, headers: headers, body: encoded),
        'DELETE' => http.delete(uri, headers: headers),
        _ => http.get(uri, headers: headers),
      };
      res = await future.timeout(const Duration(seconds: 30));
    } catch (_) {
      throw ApiException('Sin conexión con el servidor. Revisa tu internet.');
    }

    Map<String, dynamic>? payload;
    try {
      payload = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {}

    if (res.statusCode < 200 || res.statusCode >= 300 ||
        payload?['success'] != true) {
      if (res.statusCode == 401 && token != null) onUnauthorized?.call();
      throw ApiException(
        payload?['error']?.toString() ?? 'Error de comunicacion con el servidor',
        statusCode: res.statusCode,
      );
    }
    return payload?['data'];
  }
}

final _c = ApiClient.instance;

List<T> _list<T>(dynamic data, T Function(Map<String, dynamic>) f) =>
    (data as List? ?? []).map((e) => f(e as Map<String, dynamic>)).toList();

/// Servicios equivalentes a frontend/src/app/services/*.service.ts
class Api {
  // ---- Auth
  static Future<void> login(String email, String password) =>
      _c.request('/auth/login',
          method: 'POST', body: {'email': email, 'password': password});

  static Future<(String, User)> verifyTwoFactor(
      String email, String code) async {
    final d = await _c.request('/auth/verify-2fa',
        method: 'POST', body: {'email': email, 'code': code});
    return (d['token'] as String, User.fromJson(d['user']));
  }

  static Future<void> recover(String email) =>
      _c.request('/auth/recover', method: 'POST', body: {'email': email});

  static Future<void> registerGerencia({
    required String nombre,
    required String apellido,
    required String email,
    required String password,
    String? telefono,
  }) =>
      _c.request('/auth/register', method: 'POST', body: {
        'nombre': nombre,
        'apellido': apellido,
        'email': email,
        'password': password,
        'telefono': telefono,
        'role': 'gerencia',
      });

  // ---- Usuarios (solo Gerencia)
  static Future<List<User>> getUsuarios() async =>
      _list(await _c.request('/usuarios'), User.fromJson);

  static Future<User> createUsuario(Map<String, dynamic> data) async =>
      User.fromJson(await _c.request('/usuarios', method: 'POST', body: data));

  static Future<User> updateUsuario(String id, Map<String, dynamic> data) async =>
      User.fromJson(
          await _c.request('/usuarios/$id', method: 'PUT', body: data));

  static Future<void> deleteUsuario(String id) =>
      _c.request('/usuarios/$id', method: 'DELETE');

  // ---- Equipos
  static Future<List<Equipo>> getEquipos() async =>
      _list(await _c.request('/equipos'), Equipo.fromJson);

  static Future<Equipo> getEquipo(String id) async =>
      Equipo.fromJson(await _c.request('/equipos/$id'));

  static Future<Equipo> createEquipo(Map<String, dynamic> data) async =>
      Equipo.fromJson(await _c.request('/equipos', method: 'POST', body: data));

  static Future<Equipo> updateEquipo(String id, Map<String, dynamic> data) async =>
      Equipo.fromJson(
          await _c.request('/equipos/$id', method: 'PUT', body: data));

  static Future<void> deleteEquipo(String id) =>
      _c.request('/equipos/$id', method: 'DELETE');

  // ---- Mantenimientos
  static Future<List<Mantenimiento>> getMantenimientos() async =>
      _list(await _c.request('/mantenimientos'), Mantenimiento.fromJson);

  static Future<Mantenimiento> createMantenimiento(
          Map<String, dynamic> data) async =>
      Mantenimiento.fromJson(
          await _c.request('/mantenimientos', method: 'POST', body: data));

  static Future<Mantenimiento> updateMantenimiento(
          String id, Map<String, dynamic> data) async =>
      Mantenimiento.fromJson(
          await _c.request('/mantenimientos/$id', method: 'PUT', body: data));

  static Future<void> deleteMantenimiento(String id) =>
      _c.request('/mantenimientos/$id', method: 'DELETE');

  // ---- Bitácora
  static Future<List<Bitacora>> getBitacoras() async =>
      _list(await _c.request('/bitacora'), Bitacora.fromJson);

  // ---- Alertas
  static Future<List<Alerta>> getAlertas() async {
    final list = _list(await _c.request('/alertas'), Alerta.fromJson);
    unreadAlerts.value = list.where((a) => !a.leida).length;
    return list;
  }

  static Future<Alerta> markAlertaRead(String id) async =>
      Alerta.fromJson(await _c.request('/alertas/$id', method: 'PUT'));

  static Future<void> markAllAlertasRead() =>
      _c.request('/alertas', method: 'PUT');
}

/// Contador global para el badge de la pestaña Alertas.
final unreadAlerts = ValueNotifier<int>(0);
