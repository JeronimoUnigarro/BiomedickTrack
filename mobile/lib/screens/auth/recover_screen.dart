import 'package:flutter/material.dart';

import '../../services/api.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import 'auth_scaffold.dart';

/// 05 · Restablecer contraseña
///
/// El backend envía al correo un enlace con token (POST /auth/recover). La
/// nueva contraseña se define desde ese enlace, igual que en la web.
class RecoverScreen extends StatefulWidget {
  const RecoverScreen({super.key});
  @override
  State<RecoverScreen> createState() => _RecoverScreenState();
}

class _RecoverScreenState extends State<RecoverScreen> {
  final _email = TextEditingController();
  bool _loading = false;
  bool _sent = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _email.text.trim();
    if (email.isEmpty) return;
    setState(() => _loading = true);
    try {
      await Api.recover(email);
      setState(() => _sent = true);
      if (mounted) showToast(context, 'Solicitud de recuperacion enviada');
    } on ApiException catch (e) {
      if (mounted) showToast(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    if (_sent) {
      return AuthScaffold(
        bottom: GradientButton(
          label: 'Volver al inicio de sesion',
          onPressed: () => Navigator.of(context).pop(),
        ),
        children: [
          SuccessBlock(
            title: 'Solicitud enviada',
            message: Text.rich(
              textAlign: TextAlign.center,
              TextSpan(style: context.t.bodyLarge?.copyWith(color: c.text2), children: [
                const TextSpan(
                    text: 'Si el correo existe, se genero una solicitud para '),
                TextSpan(
                    text: _email.text.trim(),
                    style: TextStyle(color: c.ink, fontWeight: FontWeight.w700)),
                const TextSpan(text: '.'),
              ]),
            ),
          ),
        ],
      );
    }
    return AuthScaffold(
      bottom: GradientButton(
        label: 'Enviar instrucciones',
        loading: _loading,
        onPressed: _submit,
      ),
      children: [
        Text('Recuperar contraseña', style: context.t.headlineMedium),
        const SizedBox(height: 8),
        Text(
            'Ingresa tu correo electronico y procesaremos tu solicitud de recuperacion.',
            style: context.t.bodyLarge?.copyWith(color: c.text2)),
        const SizedBox(height: 24),
        GroupCard(margin: EdgeInsets.zero, children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              onSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                hintText: 'tu@email.com',
                prefixIcon: Icon(Icons.mail_outline_rounded, color: c.tint),
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
              ),
            ),
          ),
        ]),
      ],
    );
  }
}
