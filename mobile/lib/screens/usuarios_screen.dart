import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/api.dart';
import '../services/session.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../widgets/common.dart';

/// 17 · Usuarios (solo Gerencia) — mismas funciones que Usuarios.tsx.
class UsuariosScreen extends StatefulWidget {
  const UsuariosScreen({super.key});
  @override
  State<UsuariosScreen> createState() => _UsuariosScreenState();
}

class _UsuariosScreenState extends State<UsuariosScreen> {
  List<User>? _usuarios;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (Session.instance.user!.isGerencia) _load();
  }

  Future<void> _load() async {
    try {
      final data = await Api.getUsuarios();
      if (!mounted) return;
      setState(() {
        _usuarios = data;
        _error = null;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _openForm([User? editing]) async {
    final result = await showModalBottomSheet<Object>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _UsuarioForm(editing: editing),
    );
    if (!mounted || result == null) return;
    if (result == 'delete' && editing != null) {
      final ok = await confirmDialog(
        context,
        title: 'Eliminar Perfil',
        message:
            'Esta accion eliminara de la base de datos a ${editing.nombreCompleto}. No se puede deshacer.',
      );
      if (!ok) return;
      try {
        await Api.deleteUsuario(editing.id);
        setState(() => _usuarios!.removeWhere((u) => u.id == editing.id));
        if (mounted) showToast(context, 'Usuario eliminado exitosamente');
      } on ApiException catch (e) {
        if (mounted) showToast(context, e.message, error: true);
      }
      return;
    }
    if (result is User) {
      setState(() {
        final i = _usuarios!.indexWhere((u) => u.id == result.id);
        if (i >= 0) {
          _usuarios![i] = result;
        } else {
          _usuarios!.insert(0, result);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final me = Session.instance.user!;

    if (!me.isGerencia) {
      return Scaffold(
        body: AppBackground(
          child: SafeArea(
            child: Column(children: [
              const TopBar(),
              const Spacer(),
              const EmptyState(
                icon: Icons.shield_outlined,
                title: 'Acceso Restringido',
                message:
                    'Solo el personal de Gerencia puede acceder a esta sección.',
              ),
              const Spacer(),
            ]),
          ),
        ),
      );
    }

    final all = _usuarios ?? [];
    return Scaffold(
      body: AppBackground(
        child: Stack(children: [
          RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              padding: EdgeInsets.only(
                  top: MediaQuery.of(context).padding.top, bottom: 120),
              children: [
                TopBar(actions: [
                  Pill('Gerencia', fg: c.warning, bg: c.warningSoft),
                ]),
                const LargeTitle('Usuarios',
                    subtitle: 'Administra los usuarios del sistema biomédico'),
                if (_error != null && _usuarios == null)
                  ErrorState(message: _error!, onRetry: _load)
                else if (_usuarios == null)
                  const SkeletonList(rows: 4)
                else ...[
                  StatRow([
                    StatTile(label: 'Total usuarios', value: '${all.length}'),
                    StatTile(
                        label: 'Gerencia',
                        value: '${all.where((u) => u.isGerencia).length}',
                        color: c.warning),
                    StatTile(
                        label: 'Ingenieros',
                        value: '${all.where((u) => u.isIngeniero).length}',
                        color: c.info),
                  ]),
                  const SizedBox(height: 14),
                  GroupCard(children: [
                    for (final u in all)
                      ListRow(
                        leading: Avatar(u.iniciales, size: 44),
                        title: u.id == me.id
                            ? '${u.nombreCompleto} (tú)'
                            : u.nombreCompleto,
                        subtitle: [
                          u.email,
                          if (u.telefono != null && u.telefono!.isNotEmpty)
                            u.telefono!,
                          if (u.createdAt != null) 'Desde ${fDate(u.createdAt)}',
                        ].join('\n'),
                        trailing: u.isGerencia
                            ? Pill('Gerencia', fg: c.warning, bg: c.warningSoft)
                            : Pill('Ingeniero', fg: c.info, bg: c.infoSoft),
                        onTap: () => _openForm(u),
                      ),
                  ]),
                ],
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: BottomAction(
              child: GradientButton(
                label: 'Nuevo usuario',
                icon: Icons.add_rounded,
                onPressed: _usuarios == null ? null : () => _openForm(),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

class _UsuarioForm extends StatefulWidget {
  const _UsuarioForm({this.editing});
  final User? editing;
  @override
  State<_UsuarioForm> createState() => _UsuarioFormState();
}

class _UsuarioFormState extends State<_UsuarioForm> {
  final _form = GlobalKey<FormState>();
  late final _nombre = TextEditingController(text: widget.editing?.nombre);
  late final _apellido = TextEditingController(text: widget.editing?.apellido);
  late final _email = TextEditingController(text: widget.editing?.email);
  late final _telefono = TextEditingController(text: widget.editing?.telefono);
  late final _password =
      TextEditingController(text: widget.editing == null ? 'Temporal123' : '');
  late UserRole _role = widget.editing?.role ?? UserRole.ingeniero;
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_nombre, _apellido, _email, _telefono, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    final data = <String, dynamic>{
      'nombre': _nombre.text.trim(),
      'apellido': _apellido.text.trim(),
      'email': _email.text.trim(),
      'telefono': _telefono.text.trim(),
      'role': _role.name,
      if (_password.text.isNotEmpty) 'password': _password.text,
    };
    try {
      final User u;
      if (widget.editing == null) {
        u = await Api.createUsuario(data);
        if (mounted) showToast(context, 'Usuario creado exitosamente');
      } else {
        u = await Api.updateUsuario(widget.editing!.id, data);
        if (mounted) showToast(context, 'Usuario actualizado exitosamente');
      }
      if (mounted) Navigator.of(context).pop(u);
    } on ApiException catch (e) {
      if (mounted) showToast(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final isEdit = widget.editing != null;
    final isMe = widget.editing?.id == Session.instance.user!.id;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 12),
          child: Form(
            key: _form,
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
                    child: Text(isEdit ? 'Editar perfil' : 'Nuevo usuario',
                        style: context.t.titleLarge),
                  ),
                  GroupCard(color: c.background, children: [
                    FieldRow(label: 'Nombre', controller: _nombre, required: true),
                    FieldRow(
                        label: 'Apellido', controller: _apellido, required: true),
                    FieldRow(
                        label: 'Email',
                        controller: _email,
                        required: true,
                        keyboardType: TextInputType.emailAddress),
                    FieldRow(
                        label: 'Teléfono',
                        controller: _telefono,
                        keyboardType: TextInputType.phone),
                    PickerRow(
                      label: 'Rol',
                      value: _role == UserRole.gerencia
                          ? 'Gerencia'
                          : 'Ingeniero Biomédico',
                      onTap: () async {
                        final v = await pickOption<UserRole>(context,
                            title: 'Rol',
                            selected: _role,
                            options: const [
                              (UserRole.ingeniero, 'Ingeniero Biomédico'),
                              (UserRole.gerencia, 'Gerencia'),
                            ]);
                        if (v != null) setState(() => _role = v);
                      },
                    ),
                    FieldRow(
                      label: 'Contraseña temporal',
                      controller: _password,
                      obscure: true,
                      required: !isEdit,
                      hint: isEdit ? 'Dejar vacia para conservar' : null,
                      validator: (v) {
                        final s = v ?? '';
                        if (!isEdit && s.isEmpty) {
                          return 'Este campo es obligatorio';
                        }
                        if (s.isNotEmpty && s.length < 6) {
                          return 'Mínimo 6 caracteres';
                        }
                        return null;
                      },
                    ),
                  ]),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                    child: GradientButton(
                      label: isEdit ? 'Guardar cambios' : 'Crear usuario',
                      loading: _saving,
                      onPressed: _save,
                    ),
                  ),
                  if (isEdit)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                      child: Tooltip(
                        message:
                            isMe ? 'No puedes eliminar tu propio perfil' : '',
                        child: SoftButton(
                          label: 'Eliminar perfil',
                          icon: Icons.delete_outline_rounded,
                          tone: SoftTone.danger,
                          onPressed: isMe
                              ? null
                              : () => Navigator.of(context).pop('delete'),
                        ),
                      ),
                    ),
                ]),
          ),
        ),
      ),
    );
  }
}
