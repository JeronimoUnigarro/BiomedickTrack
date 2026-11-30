import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../services/api.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import 'recover_screen.dart';
import 'register_screen.dart';
import 'verify_screen.dart';

/// 03 · Login
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _email.text.trim();
    if (email.isEmpty || _password.text.isEmpty) {
      setState(() => _error = 'Ingresa tu correo y contraseña.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _error = null;
      _loading = true;
    });
    try {
      await Api.login(email, _password.text);
      if (!mounted) return;
      showToast(context, 'Codigo de verificacion enviado a tu correo');
      await Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => VerifyScreen(email: email)));
    } on ApiException catch (e) {
      setState(() => _error = e.statusCode == null
          ? e.message
          : 'Credenciales incorrectas. Por favor, verifica tu email y contraseña.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final size = MediaQuery.of(context).size;
    final heroH = (size.height * 0.44).clamp(300.0, 420.0);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        resizeToAvoidBottomInset: true,
        body: Stack(fit: StackFit.expand, children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: heroH + 40,
            child: Container(
              decoration:
                  const BoxDecoration(gradient: AppColors.splashGradient),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: SizedBox(
                height: heroH,
                width: double.infinity,
                child: const _Hero(),
              ),
            ),
          ),
          Positioned.fill(
            child: SingleChildScrollView(
              padding: EdgeInsets.only(top: heroH),
              child: Container(
                constraints: BoxConstraints(
                    minHeight: (size.height - heroH).clamp(0.0, double.infinity)),
                decoration: BoxDecoration(
                  color: c.background,
                  borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(AppRadius.sheet)),
                ),
                padding: EdgeInsets.fromLTRB(
                    20, 28, 20, MediaQuery.of(context).padding.bottom + 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Inicia sesión', style: context.t.headlineMedium),
                    const SizedBox(height: 6),
                    Text('Con tu correo institucional del hospital.',
                        style: context.t.bodyMedium),
                    const SizedBox(height: 18),
                    if (_error != null) ...[
                      _ErrorBox(_error!),
                      const SizedBox(height: 12),
                    ],
                    GroupCard(margin: EdgeInsets.zero, children: [
                      _InlineField(
                        label: 'Correo',
                        controller: _email,
                        hint: 'tu@email.com',
                        keyboardType: TextInputType.emailAddress,
                        autofill: const [AutofillHints.email],
                      ),
                      _InlineField(
                        label: 'Contraseña',
                        controller: _password,
                        hint: '••••••••',
                        obscure: _obscure,
                        autofill: const [AutofillHints.password],
                        onSubmitted: (_) => _submit(),
                        trailing: IconButton(
                          tooltip: _obscure
                              ? 'Mostrar contraseña'
                              : 'Ocultar contraseña',
                          icon: Icon(
                              _obscure
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              color: c.text2),
                          onPressed: () => setState(() => _obscure = !_obscure),
                        ),
                      ),
                    ]),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                                builder: (_) => const RecoverScreen())),
                        child: const Text('¿Olvidaste tu contraseña?'),
                      ),
                    ),
                    const SizedBox(height: 8),
                    GradientButton(
                        label: 'Continuar',
                        loading: _loading,
                        onPressed: _submit),
                    const SizedBox(height: 18),
                    Center(
                      child: Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text('¿Eres administrador?',
                              style: context.t.bodyMedium),
                          TextButton(
                            onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                    builder: (_) => const RegisterScreen())),
                            child: const Text('Registra tu cuenta'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

class _ErrorBox extends StatelessWidget {
  const _ErrorBox(this.message);
  final String message;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: c.urgentSoft, borderRadius: BorderRadius.circular(14)),
      child: Row(children: [
        Icon(Icons.error_outline_rounded, color: c.urgent),
        const SizedBox(width: 10),
        Expanded(
            child: Text(message,
                style: context.t.bodyMedium?.copyWith(color: c.urgent))),
      ]),
    );
  }
}

class _InlineField extends StatelessWidget {
  const _InlineField({
    required this.label,
    required this.controller,
    this.hint,
    this.keyboardType,
    this.obscure = false,
    this.trailing,
    this.autofill,
    this.onSubmitted,
  });
  final String label;
  final TextEditingController controller;
  final String? hint;
  final TextInputType? keyboardType;
  final bool obscure;
  final Widget? trailing;
  final Iterable<String>? autofill;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(left: 16, right: 4),
        child: SizedBox(
          height: 58,
          child: Row(children: [
            SizedBox(
                width: 104,
                child: Text(label, style: context.t.titleMedium)),
            Expanded(
              child: TextField(
                controller: controller,
                keyboardType: keyboardType,
                obscureText: obscure,
                autofillHints: autofill,
                autocorrect: false,
                onSubmitted: onSubmitted,
                style: context.t.bodyLarge,
                decoration: InputDecoration(
                  hintText: hint,
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                ),
              ),
            ),
            ?trailing,
          ]),
        ),
      );
}

/// Ilustraciones flotando en "vidrio" sobre el degradado.
class _Hero extends StatelessWidget {
  const _Hero();
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final w = box.maxWidth, h = box.maxHeight;
      Widget tile(String art, double size, double x, double y, double rot) =>
          Positioned(
            left: x * w - size / 2,
            top: y * h - size / 2,
            child: Transform.rotate(angle: rot, child: _GlassTile(art, size)),
          );
      return Stack(children: [
        Positioned(
          top: 12,
          left: 0,
          right: 0,
          child: Text('BiomedicTrack',
              textAlign: TextAlign.center,
              style: context.t.titleLarge?.copyWith(color: Colors.white)),
        ),
        tile('monitor', 96, 0.20, 0.34, -0.12),
        tile('desfibrilador', 108, 0.52, 0.30, 0.0),
        tile('bomba', 92, 0.82, 0.44, 0.08),
        tile('ventilador', 84, 0.35, 0.68, 0.0),
        tile('electrocardiografo', 82, 0.64, 0.76, 0.0),
      ]);
    });
  }
}

class _GlassTile extends StatelessWidget {
  const _GlassTile(this.art, this.size);
  final String art;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(size * 0.26),
          border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
        ),
        alignment: Alignment.center,
        child: EquipoArt(art, size: size * 0.78, plain: true),
      );
}
