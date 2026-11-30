import 'package:flutter/material.dart';

import '../../services/api.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import 'auth_scaffold.dart';

/// Registro para Gerencia (existe en la web: /registro).
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _apellido = TextEditingController();
  final _email = TextEditingController();
  final _telefono = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_nombre, _apellido, _email, _telefono, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _error = null);
    if (!_form.currentState!.validate()) return;
    if (_password.text != _confirm.text) {
      setState(() => _error = 'Las contraseñas no coinciden');
      return;
    }
    if (_password.text.length < 6) {
      setState(() => _error = 'La contraseña debe tener al menos 6 caracteres');
      return;
    }
    setState(() => _loading = true);
    try {
      await Api.registerGerencia(
        nombre: _nombre.text.trim(),
        apellido: _apellido.text.trim(),
        email: _email.text.trim(),
        telefono: _telefono.text.trim(),
        password: _password.text,
      );
      if (!mounted) return;
      showToast(context, 'Cuenta creada exitosamente');
      Navigator.of(context).pop();
    } on ApiException catch (e) {
      setState(() => _error = e.statusCode == null
          ? e.message
          : 'Error al crear la cuenta. Intenta nuevamente.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return AuthScaffold(
      badge: Pill('Registro para Gerencia', fg: c.warning, bg: c.warningSoft),
      bottom: GradientButton(
        label: 'Crear cuenta',
        icon: Icons.person_add_alt_1_rounded,
        loading: _loading,
        onPressed: _submit,
      ),
      children: [
        Text('Crear cuenta', style: context.t.headlineMedium),
        const SizedBox(height: 20),
        if (_error != null) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
                color: c.urgentSoft, borderRadius: BorderRadius.circular(14)),
            child: Text(_error!,
                style: context.t.bodyMedium?.copyWith(color: c.urgent)),
          ),
          const SizedBox(height: 12),
        ],
        Form(
          key: _form,
          child: GroupCard(margin: EdgeInsets.zero, children: [
            FieldRow(
                label: 'Nombre',
                controller: _nombre,
                hint: 'Juan',
                required: true),
            FieldRow(
                label: 'Apellido',
                controller: _apellido,
                hint: 'Pérez',
                required: true),
            FieldRow(
                label: 'Correo electrónico',
                controller: _email,
                hint: 'tu@hospital.com',
                required: true,
                keyboardType: TextInputType.emailAddress),
            FieldRow(
                label: 'Teléfono',
                controller: _telefono,
                hint: '+57 310 123 4567',
                keyboardType: TextInputType.phone),
            FieldRow(
                label: 'Contraseña',
                controller: _password,
                hint: '••••••••',
                required: true,
                obscure: true),
            FieldRow(
                label: 'Confirmar contraseña',
                controller: _confirm,
                hint: '••••••••',
                required: true,
                obscure: true),
          ]),
        ),
      ],
    );
  }
}
