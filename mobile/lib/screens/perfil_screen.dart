import 'package:flutter/material.dart';

import '../services/session.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../widgets/common.dart';

/// 16 · Perfil — datos del usuario en sesión y cerrar sesión
/// (lo que muestra el menú lateral de la web).
class PerfilScreen extends StatelessWidget {
  const PerfilScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final user = Session.instance.user;
    if (user == null) return const SizedBox.shrink();

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: ListView(children: [
            const TopBar(),
            const SizedBox(height: 8),
            Center(child: Avatar(user.iniciales, size: 92, ring: true)),
            const SizedBox(height: 14),
            Text(user.nombreCompleto,
                textAlign: TextAlign.center, style: context.t.headlineSmall),
            const SizedBox(height: 2),
            Text(user.email,
                textAlign: TextAlign.center, style: context.t.bodyMedium),
            const SizedBox(height: 10),
            Center(
                child: Pill(user.rolLabel, fg: c.tintText, bg: c.tintSoft)),
            const SectionLabel('Cuenta'),
            GroupCard(children: [
              ListRow(
                leading: IconTile(Icons.mail_outline_rounded,
                    fg: c.text2, bg: c.neutralSoft, size: 36),
                title: 'Correo',
                subtitle: user.email,
              ),
              if (user.telefono != null && user.telefono!.isNotEmpty)
                ListRow(
                  leading: IconTile(Icons.phone_outlined,
                      fg: c.text2, bg: c.neutralSoft, size: 36),
                  title: 'Teléfono',
                  subtitle: user.telefono,
                ),
              if (user.createdAt != null)
                ListRow(
                  leading: IconTile(Icons.calendar_today_outlined,
                      fg: c.text2, bg: c.neutralSoft, size: 36),
                  title: 'Miembro desde',
                  subtitle: fDate(user.createdAt),
                ),
              ListRow(
                leading: IconTile(Icons.verified_user_outlined,
                    fg: c.success, bg: c.successSoft, size: 36),
                title: 'Verificación en dos pasos',
                trailing: Text('Activa', style: context.t.bodyMedium),
              ),
              InkWell(
                onTap: () async {
                  final ok = await confirmDialog(context,
                      title: 'Cerrar sesión',
                      message: '¿Quieres salir de BiomedicTrack?',
                      confirmLabel: 'Cerrar sesión');
                  if (ok) await Session.instance.logout();
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Center(
                    child: Text('Cerrar sesión',
                        style: context.t.titleMedium
                            ?.copyWith(color: c.urgent)),
                  ),
                ),
              ),
            ]),
            const SizedBox(height: 32),
          ]),
        ),
      ),
    );
  }
}
