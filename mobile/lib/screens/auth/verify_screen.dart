import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../services/api.dart';
import '../../services/session.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import 'auth_scaffold.dart';

/// 04 · Verificación en dos pasos
class VerifyScreen extends StatefulWidget {
  const VerifyScreen({super.key, required this.email});
  final String email;
  @override
  State<VerifyScreen> createState() => _VerifyScreenState();
}

class _VerifyScreenState extends State<VerifyScreen> {
  final _code = TextEditingController();
  final _focus = FocusNode();
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _code.addListener(() => setState(() {}));
    WidgetsBinding.instance.addPostFrameCallback((_) => _focus.requestFocus());
  }

  @override
  void dispose() {
    _code.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    if (_code.text.length != 6) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await Session.instance.verifyTwoFactor(widget.email, _code.text);
      if (!mounted) return;
      showToast(context, 'Bienvenido a BiomedicTrack');
    } on ApiException catch (e) {
      setState(() => _error = e.statusCode == null
          ? e.message
          : 'Codigo incorrecto o expirado.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return AuthScaffold(
      bottom: Column(mainAxisSize: MainAxisSize.min, children: [
        GradientButton(
          label: 'Verificar',
          loading: _loading,
          onPressed: _code.text.length == 6 ? _verify : null,
        ),
        const SizedBox(height: 6),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          style: TextButton.styleFrom(foregroundColor: c.text2),
          child: const Text('Cambiar correo o contraseña'),
        ),
      ]),
      children: [
        const GradientIconTile(Icons.verified_user_outlined),
        const SizedBox(height: 24),
        Text('Revisa tu correo', style: context.t.headlineMedium),
        const SizedBox(height: 8),
        Text.rich(
          TextSpan(style: context.t.bodyLarge?.copyWith(color: c.text2), children: [
            const TextSpan(text: 'Te enviamos un código de 6 dígitos a '),
            TextSpan(
                text: widget.email,
                style: TextStyle(color: c.ink, fontWeight: FontWeight.w700)),
          ]),
        ),
        const SizedBox(height: 28),
        _OtpBoxes(controller: _code, focusNode: _focus, onCompleted: _verify),
        if (_error != null) ...[
          const SizedBox(height: 16),
          Row(children: [
            Icon(Icons.error_outline_rounded, color: c.urgent, size: 18),
            const SizedBox(width: 6),
            Expanded(
              child: Text(_error!,
                  style: context.t.bodyMedium?.copyWith(color: c.urgent)),
            ),
          ]),
        ],
      ],
    );
  }
}

class _OtpBoxes extends StatelessWidget {
  const _OtpBoxes(
      {required this.controller,
      required this.focusNode,
      required this.onCompleted});
  final TextEditingController controller;
  final FocusNode focusNode;
  final VoidCallback onCompleted;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final code = controller.text;
    return Stack(children: [
      Row(children: [
        for (var i = 0; i < 6; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: AspectRatio(
              aspectRatio: 0.9,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: c.card,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: i == code.length && focusNode.hasFocus
                        ? c.tint
                        : Colors.transparent,
                    width: 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 8,
                        offset: const Offset(0, 2)),
                  ],
                ),
                child: Text(i < code.length ? code[i] : '',
                    style: context.t.headlineSmall),
              ),
            ),
          ),
        ],
      ]),
      // Campo real invisible que recibe el teclado / autocompletado SMS.
      Positioned.fill(
        child: Opacity(
          opacity: 0,
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            keyboardType: TextInputType.number,
            autofillHints: const [AutofillHints.oneTimeCode],
            maxLength: 6,
            showCursor: false,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: (v) {
              if (v.length == 6) onCompleted();
            },
            decoration: const InputDecoration(counterText: ''),
          ),
        ),
      ),
    ]);
  }
}
