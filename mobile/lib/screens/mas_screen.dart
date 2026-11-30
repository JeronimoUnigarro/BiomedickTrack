import 'package:flutter/material.dart';

import '../services/session.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'bitacora_screen.dart';
import 'criticidad_screen.dart';
import 'mantenimientos/mantenimientos_screen.dart';
import 'perfil_screen.dart';
import 'reportes_screen.dart';
import 'shell.dart';
import 'usuarios_screen.dart';

/// Más (menú) — resto de secciones del menú lateral de la web.
class MasScreen extends StatelessWidget {
  const MasScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final user = Session.instance.user!;
    void go(Widget page) =>
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

    return AppBackground(
      child: ListView(
        padding: EdgeInsets.only(
            top: MediaQuery.of(context).padding.top + 56, bottom: navBarSpace),
        children: [
          const LargeTitle('Más'),
          CardBox(
            padding: const EdgeInsets.all(14),
            onTap: () => go(const PerfilScreen()),
            child: Row(children: [
              Avatar(user.iniciales, size: 52, ring: true),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(user.nombreCompleto,
                        style: context.t.titleLarge?.copyWith(fontSize: 18)),
                    Text('${user.rolLabel} · Perfil',
                        style: context.t.bodyMedium),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: c.text2),
            ]),
          ),
          const SectionLabel('Gestión'),
          GroupCard(children: [
            ListRow(
              leading: IconTile(Icons.calendar_month_outlined,
                  fg: c.tintText, bg: c.tintSoft),
              title: 'Mantenimientos',
              subtitle: 'Preventivos y correctivos',
              chevron: true,
              onTap: () => go(const MantenimientosScreen()),
            ),
            ListRow(
              leading: IconTile(Icons.grid_view_rounded,
                  fg: c.urgent, bg: c.urgentSoft),
              title: 'Criticidad',
              subtitle: 'Clasificación por nivel de criticidad',
              chevron: true,
              onTap: () => go(const CriticidadScreen()),
            ),
            ListRow(
              leading:
                  IconTile(Icons.history_rounded, fg: c.info, bg: c.infoSoft),
              title: 'Bitácora',
              subtitle: 'Quién cambió qué y cuándo',
              chevron: true,
              onTap: () => go(const BitacoraScreen()),
            ),
            ListRow(
              leading: IconTile(Icons.description_outlined,
                  fg: c.success, bg: c.successSoft),
              title: 'Reportes',
              subtitle: 'Exportar PDF y Excel',
              chevron: true,
              onTap: () => go(const ReportesScreen()),
            ),
          ]),
          if (user.isGerencia) ...[
            const SectionLabel('Administración'),
            GroupCard(children: [
              ListRow(
                leading: IconTile(Icons.group_outlined,
                    fg: c.warning, bg: c.warningSoft),
                title: 'Usuarios',
                subtitle: 'Visible solo para Gerencia',
                trailing:
                    Pill('Gerencia', fg: c.warning, bg: c.warningSoft),
                chevron: true,
                onTap: () => go(const UsuariosScreen()),
              ),
            ]),
          ],
        ],
      ),
    );
  }
}
