import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';
import 'api.dart';

/// Equivalente a AuthContext.tsx: guarda token y usuario tras el 2FA.
class Session extends ChangeNotifier {
  Session._();
  static final instance = Session._();

  static const _kToken = 'biomedic_token';
  static const _kUser = 'biomedic_user';

  User? user;
  bool get isAuthenticated => user != null && ApiClient.instance.token != null;

  Future<void> restore() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_kToken);
    final rawUser = prefs.getString(_kUser);
    if (token != null && rawUser != null) {
      try {
        user = User.fromJson(jsonDecode(rawUser));
        ApiClient.instance.token = token;
      } catch (_) {
        await logout();
      }
    }
    ApiClient.instance.onUnauthorized = () => logout();
  }

  Future<void> verifyTwoFactor(String email, String code) async {
    final (token, u) = await Api.verifyTwoFactor(email, code);
    user = u;
    ApiClient.instance.token = token;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kToken, token);
    await prefs.setString(_kUser, jsonEncode(u.toJson()));
    notifyListeners();
  }

  Future<void> logout() async {
    final wasLogged = user != null;
    user = null;
    ApiClient.instance.token = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kToken);
    await prefs.remove(_kUser);
    if (wasLogged) notifyListeners();
  }
}
