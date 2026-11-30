import { useEffect, useState } from 'react';
import { Plus, Phone, Shield, Edit, Trash2 } from 'lucide-react';
import { useAuth } from '../contexts/AuthContext';
import { toast } from 'sonner';
import { User } from '../types';
import { api } from '../services/api';
import {
  Avatar,
  Card,
  ConfirmDialog,
  Field,
  IconButton,
  Modal,
  PageHeader,
  Pill,
  PrimaryButton,
  SoftButton,
  Th,
  inputCls,
} from '../components/bt/ui';

export default function UsuariosPage() {
  const { user } = useAuth();
  const [usuarios, setUsuarios] = useState<User[]>([]);
  const [showNewUserModal, setShowNewUserModal] = useState(false);
  const [editingUser, setEditingUser] = useState<User | null>(null);
  const [userToDelete, setUserToDelete] = useState<User | null>(null);
  const [formData, setFormData] = useState({
    nombre: '',
    apellido: '',
    email: '',
    telefono: '',
    password: 'Temporal123',
    role: 'ingeniero' as User['role'],
  });

  useEffect(() => {
    if (user?.role === 'gerencia') {
      api.getUsuarios()
        .then(setUsuarios)
        .catch((error) => toast.error(error.message));
    }
  }, [user?.role]);

  const handleCreateUser = async (e: React.FormEvent) => {
    e.preventDefault();

    try {
      const nuevoUsuario = await api.createUsuario(formData);
      setUsuarios([nuevoUsuario, ...usuarios]);
      setShowNewUserModal(false);
      setFormData({
        nombre: '',
        apellido: '',
        email: '',
        telefono: '',
        password: 'Temporal123',
        role: 'ingeniero',
      });
      toast.success('Usuario creado exitosamente');
    } catch (error) {
      toast.error(error instanceof Error ? error.message : 'No se pudo crear el usuario');
    }
  };

  const openEditModal = (usuario: User) => {
    setEditingUser(usuario);
    setFormData({
      nombre: usuario.nombre,
      apellido: usuario.apellido,
      email: usuario.email,
      telefono: usuario.telefono ?? '',
      password: '',
      role: usuario.role,
    });
    setShowNewUserModal(true);
  };

  const closeModal = () => {
    setShowNewUserModal(false);
    setEditingUser(null);
    setFormData({
      nombre: '',
      apellido: '',
      email: '',
      telefono: '',
      password: 'Temporal123',
      role: 'ingeniero',
    });
  };

  const handleSubmitUser = async (e: React.FormEvent) => {
    e.preventDefault();

    if (!editingUser) {
      await handleCreateUser(e);
      return;
    }

    try {
      const updated = await api.updateUsuario(editingUser.id, {
        nombre: formData.nombre,
        apellido: formData.apellido,
        email: formData.email,
        telefono: formData.telefono,
        role: formData.role,
        password: formData.password || undefined,
      });
      setUsuarios(usuarios.map((usuario) => usuario.id === updated.id ? updated : usuario));
      closeModal();
      toast.success('Usuario actualizado exitosamente');
    } catch (error) {
      toast.error(error instanceof Error ? error.message : 'No se pudo actualizar el usuario');
    }
  };

  const handleDeleteUser = async () => {
    if (!userToDelete) return;

    try {
      await api.deleteUsuario(userToDelete.id);
      setUsuarios(usuarios.filter((usuario) => usuario.id !== userToDelete.id));
      setUserToDelete(null);
      toast.success('Usuario eliminado exitosamente');
    } catch (error) {
      toast.error(error instanceof Error ? error.message : 'No se pudo eliminar el usuario');
    }
  };

  // Solo Gerencia puede acceder
  if (user?.role !== 'gerencia') {
    return (
      <div className="py-16 text-center">
        <div className="mx-auto mb-4 flex h-16 w-16 items-center justify-center rounded-2xl bg-bt-info-soft text-bt-info">
          <Shield className="h-8 w-8" />
        </div>
        <h2 className="mb-2 text-2xl font-bold text-bt-ink">Acceso Restringido</h2>
        <p className="text-bt-text2">Solo el personal de Gerencia puede acceder a esta sección.</p>
      </div>
    );
  }

  const rolPill = (role: User['role']) =>
    role === 'gerencia' ? (
      <Pill className="bg-[#EFE9FD] text-[#6A46F0]">Gerencia</Pill>
    ) : (
      <Pill className="bg-bt-tint-soft text-bt-tint-text">Ingeniero</Pill>
    );

  return (
    <div>
      <PageHeader
        title="Usuarios"
        count={`${usuarios.length} usuarios`}
        subtitle="Administra los usuarios del sistema biomédico"
        actions={
          <PrimaryButton
            onClick={() => {
              setEditingUser(null);
              setShowNewUserModal(true);
            }}
            icon={<Plus className="h-[18px] w-[18px]" />}
          >
            Nuevo Usuario
          </PrimaryButton>
        }
      />

      <div className="grid grid-cols-1 gap-5 xl:grid-cols-[minmax(0,1fr)_320px]">
        {/* Users table */}
        <Card padded={false} className="overflow-hidden">
          {/* Celular: tarjetas */}
          <div className="divide-y divide-bt-line md:hidden">
            {usuarios.map((usuario) => (
              <div key={usuario.id} className="flex items-start gap-3 p-4">
                <Avatar text={`${usuario.nombre.charAt(0)}${usuario.apellido.charAt(0)}`} size={40} />
                <div className="min-w-0 flex-1">
                  <p className="font-semibold text-bt-ink">
                    {usuario.nombre} {usuario.apellido}
                    {usuario.id === user?.id && <span className="ml-1 text-[13px] font-normal text-bt-text3">(tú)</span>}
                  </p>
                  <p className="truncate text-[13px] text-bt-text2">{usuario.email}</p>
                  {usuario.telefono && <p className="text-[13px] text-bt-text2">{usuario.telefono}</p>}
                  <div className="mt-1.5 flex flex-wrap items-center gap-2">
                    {rolPill(usuario.role)}
                    <span className="text-xs text-bt-text3 tabular">Desde {usuario.createdAt.toLocaleDateString('es-CO')}</span>
                  </div>
                </div>
                <div className="flex shrink-0 flex-col gap-1">
                  <IconButton title="Editar Perfil" tone="tint" onClick={() => openEditModal(usuario)}>
                    <Edit className="h-[18px] w-[18px]" />
                  </IconButton>
                  <IconButton
                    title={usuario.id === user?.id ? 'No puedes eliminar tu propio perfil' : 'Eliminar Perfil'}
                    tone="danger"
                    disabled={usuario.id === user?.id}
                    onClick={() => setUserToDelete(usuario)}
                  >
                    <Trash2 className="h-[18px] w-[18px]" />
                  </IconButton>
                </div>
              </div>
            ))}
          </div>

          <div className="hidden overflow-x-auto md:block">
            <table className="w-full">
              <thead>
                <tr className="border-b border-bt-line">
                  <Th className="pl-5">Usuario</Th>
                  <Th>Rol</Th>
                  <Th className="hidden lg:table-cell">Teléfono</Th>
                  <Th>Desde</Th>
                  <Th className="pr-5 text-right">Acciones</Th>
                </tr>
              </thead>
              <tbody>
                {usuarios.map((usuario) => (
                  <tr key={usuario.id} className="border-b border-bt-line last:border-0 hover:bg-bt-bg/60">
                    <td className="py-3 pl-5 pr-4">
                      <div className="flex items-center gap-3">
                        <Avatar text={`${usuario.nombre.charAt(0)}${usuario.apellido.charAt(0)}`} size={38} />
                        <div className="min-w-0">
                          <p className="font-semibold text-bt-ink">
                            {usuario.nombre} {usuario.apellido}
                            {usuario.id === user?.id && <span className="ml-1 text-[13px] font-normal text-bt-text3">(tú)</span>}
                          </p>
                          <p className="truncate text-[13px] text-bt-text2">{usuario.email}</p>
                        </div>
                      </div>
                    </td>
                    <td className="px-4 py-3">{rolPill(usuario.role)}</td>
                    <td className="hidden px-4 py-3 text-sm text-bt-ink lg:table-cell">
                      {usuario.telefono ? (
                        <span className="inline-flex items-center gap-1.5">
                          <Phone className="h-3.5 w-3.5 text-bt-text2" />
                          {usuario.telefono}
                        </span>
                      ) : (
                        <span className="text-bt-text3">—</span>
                      )}
                    </td>
                    <td className="px-4 py-3 text-sm text-bt-ink tabular">
                      {usuario.createdAt.toLocaleDateString('es-CO')}
                    </td>
                    <td className="py-3 pl-4 pr-5">
                      <div className="flex items-center justify-end gap-1">
                        <IconButton title="Editar Perfil" tone="tint" onClick={() => openEditModal(usuario)}>
                          <Edit className="h-[18px] w-[18px]" />
                        </IconButton>
                        <IconButton
                          title={usuario.id === user?.id ? 'No puedes eliminar tu propio perfil' : 'Eliminar Perfil'}
                          tone="danger"
                          disabled={usuario.id === user?.id}
                          onClick={() => setUserToDelete(usuario)}
                        >
                          <Trash2 className="h-[18px] w-[18px]" />
                        </IconButton>
                      </div>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </Card>

        {/* Roles */}
        <Card className="self-start">
          <h3 className="mb-4 text-[17px] font-bold text-bt-ink">Roles</h3>
          <div className="space-y-3">
            <div className="flex items-center gap-3">
              <Pill className="bg-[#EFE9FD] text-[#6A46F0]">Gerencia</Pill>
              <span className="flex-1 text-[13px] text-bt-text2">Consulta y administra usuarios</span>
              <span className="font-bold text-bt-ink tabular">{usuarios.filter(u => u.role === 'gerencia').length}</span>
            </div>
            <div className="flex items-center gap-3">
              <Pill className="bg-bt-tint-soft text-bt-tint-text">Ingeniero</Pill>
              <span className="flex-1 text-[13px] text-bt-text2">Equipos y mantenimientos</span>
              <span className="font-bold text-bt-ink tabular">{usuarios.filter(u => u.role === 'ingeniero').length}</span>
            </div>
            <div className="flex items-center justify-between border-t border-bt-line pt-3">
              <span className="text-[13px] font-semibold text-bt-text2">Total Usuarios</span>
              <span className="font-bold text-bt-ink tabular">{usuarios.length}</span>
            </div>
          </div>
        </Card>
      </div>

      {/* New User Modal */}
      {showNewUserModal && (
        <Modal title={editingUser ? 'Editar Perfil' : 'Nuevo Usuario'} onClose={closeModal}>
          <form onSubmit={handleSubmitUser} className="space-y-4">
            <div className="grid grid-cols-2 gap-3">
              <Field label="Nombre">
                <input
                  type="text"
                  name="nombre"
                  value={formData.nombre}
                  onChange={(e) => setFormData({ ...formData, nombre: e.target.value })}
                  className={inputCls}
                  required
                />
              </Field>
              <Field label="Apellido">
                <input
                  type="text"
                  name="apellido"
                  value={formData.apellido}
                  onChange={(e) => setFormData({ ...formData, apellido: e.target.value })}
                  className={inputCls}
                  required
                />
              </Field>
            </div>

            <Field label="Email">
              <input
                type="email"
                name="email"
                value={formData.email}
                onChange={(e) => setFormData({ ...formData, email: e.target.value })}
                className={inputCls}
                required
              />
            </Field>

            <Field label="Teléfono">
              <input
                type="tel"
                name="telefono"
                value={formData.telefono}
                onChange={(e) => setFormData({ ...formData, telefono: e.target.value })}
                className={inputCls}
              />
            </Field>

            <Field label="Rol">
              <select
                value={formData.role}
                onChange={(e) => setFormData({ ...formData, role: e.target.value as User['role'] })}
                className={inputCls}
              >
                <option value="ingeniero">Ingeniero Biomédico</option>
                <option value="gerencia">Gerencia</option>
              </select>
            </Field>

            <Field label="Contraseña temporal">
              <input
                type="password"
                value={formData.password}
                onChange={(e) => setFormData({ ...formData, password: e.target.value })}
                className={inputCls}
                required={!editingUser}
                minLength={6}
                placeholder={editingUser ? 'Dejar vacia para conservar' : undefined}
              />
            </Field>

            <div className="flex gap-3 pt-2">
              <SoftButton tone="neutral" onClick={closeModal} className="h-11 flex-1">
                Cancelar
              </SoftButton>
              <PrimaryButton type="submit" className="flex-1">
                {editingUser ? 'Guardar Cambios' : 'Crear Usuario'}
              </PrimaryButton>
            </div>
          </form>
        </Modal>
      )}

      {userToDelete && (
        <ConfirmDialog title="Eliminar Perfil" onCancel={() => setUserToDelete(null)} onConfirm={handleDeleteUser}>
          Esta accion eliminara de la base de datos a{' '}
          <strong className="text-bt-ink">
            {userToDelete.nombre} {userToDelete.apellido}
          </strong>
          . No se puede deshacer.
        </ConfirmDialog>
      )}
    </div>
  );
}
