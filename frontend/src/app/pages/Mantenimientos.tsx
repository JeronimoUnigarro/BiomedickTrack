import { useEffect, useState } from 'react';
import { Wrench, Calendar, Clock, Plus, Edit, Trash2, Check } from 'lucide-react';
import { Equipo, Mantenimiento } from '../types';
import { api } from '../services/api';
import { toInputDate } from '../services/api-client';
import { toast } from 'sonner';
import { useAuth } from '../contexts/AuthContext';
import { VerMasButton, useVerMas } from '../components/bt/VerMas';
import {
  Card,
  ConfirmDialog,
  EmptyState,
  EquipoArt,
  Field,
  IconButton,
  PageHeader,
  PrimaryButton,
  Segmented,
  SlideOver,
  SoftButton,
  StatTile,
  TipoPill,
  cx,
  inputCls,
  textareaCls,
} from '../components/bt/ui';
import { MantenimientosCalendario } from '../components/bt/MantenimientosCalendario';

export default function Mantenimientos() {
  const { user } = useAuth();
  const canManageMantenimientos = user?.role === 'ingeniero';
  const [filter, setFilter] = useState<'todos' | 'preventivo' | 'correctivo'>('todos');
  const [vista, setVista] = useState<'mes' | 'semana' | 'lista'>('mes');
  const [mantenimientos, setMantenimientos] = useState<Mantenimiento[]>([]);
  const [equipos, setEquipos] = useState<Equipo[]>([]);
  const [showModal, setShowModal] = useState(false);
  const [editingMantenimiento, setEditingMantenimiento] = useState<Mantenimiento | null>(null);
  const [mantenimientoToDelete, setMantenimientoToDelete] = useState<Mantenimiento | null>(null);
  const [formData, setFormData] = useState({
    equipoId: '',
    tipo: 'preventivo' as 'preventivo' | 'correctivo',
    fecha: toInputDate(),
    tecnicoResponsable: '',
    descripcion: '',
    observaciones: '',
    costo: '',
    duracion: '',
    repuestos: '',
  });

  useEffect(() => {
    Promise.all([api.getMantenimientos(), api.getEquipos()])
      .then(([mantenimientosData, equiposData]) => {
        setMantenimientos(mantenimientosData);
        setEquipos(equiposData);
      })
      .catch((error) => toast.error(error.message));
  }, []);

  const filteredMantenimientos = mantenimientos.filter(m =>
    filter === 'todos' || m.tipo === filter
  );

  const verMasMantenimientos = useVerMas(filteredMantenimientos, `${filter}|${vista}`);

  const getEquipoNombre = (equipoId: string) => {
    return equipos.find(e => e.id === equipoId)?.nombre || 'Equipo no encontrado';
  };

  const resetForm = () => {
    setFormData({
      equipoId: '',
      tipo: 'preventivo',
      fecha: toInputDate(),
      tecnicoResponsable: '',
      descripcion: '',
      observaciones: '',
      costo: '',
      duracion: '',
      repuestos: '',
    });
    setEditingMantenimiento(null);
  };

  const openCreateModal = () => {
    resetForm();
    setShowModal(true);
  };

  const openEditModal = (mantenimiento: Mantenimiento) => {
    setEditingMantenimiento(mantenimiento);
    setFormData({
      equipoId: mantenimiento.equipoId,
      tipo: mantenimiento.tipo,
      fecha: toInputDate(mantenimiento.fecha),
      tecnicoResponsable: mantenimiento.tecnicoResponsable,
      descripcion: mantenimiento.descripcion,
      observaciones: mantenimiento.observaciones ?? '',
      costo: mantenimiento.costo ? String(mantenimiento.costo) : '',
      duracion: mantenimiento.duracion ? String(mantenimiento.duracion) : '',
      repuestos: mantenimiento.repuestos?.join(', ') ?? '',
    });
    setShowModal(true);
  };

  const closeModal = () => {
    setShowModal(false);
    resetForm();
  };

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();

    try {
      const payload = {
        ...formData,
        costo: formData.costo ? Number(formData.costo) : undefined,
        duracion: formData.duracion ? Number(formData.duracion) : undefined,
        repuestos: formData.repuestos,
      };

      if (editingMantenimiento) {
        const updated = await api.updateMantenimiento(editingMantenimiento.id, payload);
        setMantenimientos(mantenimientos.map((mant) => mant.id === updated.id ? updated : mant));
        toast.success('Mantenimiento actualizado exitosamente');
      } else {
        const mantenimiento = await api.createMantenimiento(payload);
        setMantenimientos([mantenimiento, ...mantenimientos]);
        toast.success('Mantenimiento registrado exitosamente');
      }

      closeModal();
    } catch (error) {
      toast.error(error instanceof Error ? error.message : 'No se pudo guardar el mantenimiento');
    }
  };

  const handleDelete = async () => {
    if (!mantenimientoToDelete) return;

    try {
      await api.deleteMantenimiento(mantenimientoToDelete.id);
      setMantenimientos(mantenimientos.filter((mant) => mant.id !== mantenimientoToDelete.id));
      setMantenimientoToDelete(null);
      toast.success('Mantenimiento eliminado exitosamente');
    } catch (error) {
      toast.error(error instanceof Error ? error.message : 'No se pudo eliminar el mantenimiento');
    }
  };

  return (
    <div>
      <PageHeader
        title="Mantenimientos"
        subtitle="Registro y seguimiento de mantenimientos preventivos y correctivos"
        actions={
          <>
            <Segmented<'mes' | 'semana' | 'lista'>
              value={vista}
              onChange={setVista}
              options={[
                { value: 'semana', label: 'Semana' },
                { value: 'mes', label: 'Mes' },
                { value: 'lista', label: 'Lista' },
              ]}
            />
            {canManageMantenimientos && (
              <PrimaryButton onClick={openCreateModal} icon={<Plus className="h-[18px] w-[18px]" />}>
                Registrar Mantenimiento
              </PrimaryButton>
            )}
          </>
        }
      />

      {/* Stats */}
      <div className="mb-5 grid grid-cols-2 gap-4 md:grid-cols-4">
        <StatTile label="Total Mantenimientos" value={mantenimientos.length} />
        <StatTile label="Preventivos" tone="#2F6FED" value={mantenimientos.filter(m => m.tipo === 'preventivo').length} />
        <StatTile label="Correctivos" tone="#D18A00" value={mantenimientos.filter(m => m.tipo === 'correctivo').length} />
        <StatTile label="Este Mes" value={mantenimientos.filter(m => m.fecha.getMonth() === new Date().getMonth()).length} />
      </div>

      <div className="mb-5">
        <Segmented<'todos' | 'preventivo' | 'correctivo'>
          value={filter}
          onChange={setFilter}
          options={[
            { value: 'todos', label: 'Todos' },
            { value: 'preventivo', label: 'Preventivo' },
            { value: 'correctivo', label: 'Correctivo' },
          ]}
        />
      </div>

      {vista !== 'lista' && (
        <MantenimientosCalendario
          mantenimientos={filteredMantenimientos}
          vista={vista}
          getEquipoNombre={getEquipoNombre}
          canManage={canManageMantenimientos}
          onEdit={openEditModal}
          onDelete={setMantenimientoToDelete}
        />
      )}

      {/* Mantenimientos List */}
      {vista === 'lista' && (
      <Card padded={false} className="overflow-hidden">
        <div className="divide-y divide-bt-line">
          {verMasMantenimientos.visibles.map((mant) => (
            <div key={mant.id} className="flex flex-wrap items-start gap-4 px-5 py-4 hover:bg-bt-bg/60">
              <EquipoArt nombre={getEquipoNombre(mant.equipoId)} size={48} />
              <div className="min-w-[220px] flex-1">
                <div className="flex flex-wrap items-center gap-2">
                  <h3 className="text-[15px] font-semibold text-bt-ink">{getEquipoNombre(mant.equipoId)}</h3>
                  <TipoPill tipo={mant.tipo} />
                </div>
                <p className="mt-0.5 text-sm text-bt-ink">{mant.descripcion}</p>
                {mant.observaciones && <p className="mt-0.5 text-[13px] text-bt-text2">{mant.observaciones}</p>}
                <div className="mt-2 flex flex-wrap items-center gap-x-4 gap-y-1 text-[13px] text-bt-text2">
                  <span className="flex items-center gap-1.5 tabular">
                    <Calendar className="h-3.5 w-3.5" />
                    {mant.fecha.toLocaleDateString('es-CO')}
                  </span>
                  {mant.duracion && (
                    <span className="flex items-center gap-1.5 tabular">
                      <Clock className="h-3.5 w-3.5" />
                      {mant.duracion}h
                    </span>
                  )}
                  <span className="flex items-center gap-1.5">
                    <Wrench className="h-3.5 w-3.5" />
                    Técnico: {mant.tecnicoResponsable}
                  </span>
                </div>
                {mant.repuestos && mant.repuestos.length > 0 && (
                  <div className="mt-2 flex flex-wrap items-center gap-1.5">
                    <span className="text-[13px] text-bt-text2">Repuestos utilizados:</span>
                    {mant.repuestos.map((rep, idx) => (
                      <span key={idx} className="rounded-lg bg-bt-neutral-soft px-2 py-0.5 text-[12.5px] font-medium text-bt-ink">
                        {rep}
                      </span>
                    ))}
                  </div>
                )}
              </div>
              <div className="flex items-center gap-2">
                {mant.costo && (
                  <span className="text-[15px] font-bold text-bt-ink tabular">${mant.costo.toLocaleString('es-CO')}</span>
                )}
                {canManageMantenimientos && (
                  <>
                    <IconButton title="Editar mantenimiento" tone="tint" onClick={() => openEditModal(mant)}>
                      <Edit className="h-[18px] w-[18px]" />
                    </IconButton>
                    <IconButton title="Eliminar mantenimiento" tone="danger" onClick={() => setMantenimientoToDelete(mant)}>
                      <Trash2 className="h-[18px] w-[18px]" />
                    </IconButton>
                  </>
                )}
              </div>
            </div>
          ))}
        </div>
        <VerMasButton
          mostrados={verMasMantenimientos.mostrados}
          total={verMasMantenimientos.total}
          onClick={verMasMantenimientos.verMas}
        />
        {filteredMantenimientos.length === 0 && (
          <EmptyState icon={<Wrench className="h-7 w-7" />} title="No hay mantenimientos registrados" />
        )}
      </Card>
      )}

      {showModal && (
        <SlideOver
          title={editingMantenimiento ? 'Editar Mantenimiento' : 'Registrar Mantenimiento'}
          onClose={closeModal}
          footer={
            <div className="flex gap-3">
              <SoftButton tone="neutral" onClick={closeModal} className="h-12 px-5">
                Cancelar
              </SoftButton>
              <PrimaryButton type="submit" form="mant-form" className="h-12 flex-1">
                {editingMantenimiento ? 'Actualizar' : 'Guardar'}
              </PrimaryButton>
            </div>
          }
        >
          <form id="mant-form" onSubmit={handleSubmit} className="space-y-4">
            <div className="flex items-center gap-3 rounded-[18px] bg-bt-card p-3 bt-shadow">
              <EquipoArt nombre={getEquipoNombre(formData.equipoId)} size={48} />
              <select
                value={formData.equipoId}
                onChange={(e) => setFormData({ ...formData, equipoId: e.target.value })}
                className="h-11 min-w-0 flex-1 rounded-xl bg-transparent text-[15px] font-semibold text-bt-ink outline-none"
                required
                aria-label="Equipo"
              >
                <option value="">Selecciona un equipo</option>
                {equipos.map((equipo) => (
                  <option key={equipo.id} value={equipo.id}>{equipo.nombre}</option>
                ))}
              </select>
            </div>

            <div className="grid grid-cols-2 gap-1 rounded-[14px] bg-[#E3E8ED] p-1" role="radiogroup" aria-label="Tipo">
              {(['preventivo', 'correctivo'] as const).map((tipo) => (
                <button
                  key={tipo}
                  type="button"
                  role="radio"
                  aria-checked={formData.tipo === tipo}
                  onClick={() => setFormData({ ...formData, tipo })}
                  className={cx(
                    'flex h-10 items-center justify-center gap-2 rounded-[10px] text-sm transition',
                    formData.tipo === tipo ? 'bg-white font-bold text-bt-ink shadow-sm' : 'font-semibold text-bt-ink/80',
                  )}
                >
                  {formData.tipo === tipo && <Check className="h-4 w-4 text-bt-tint-text" />}
                  {tipo === 'preventivo' ? 'Preventivo' : 'Correctivo'}
                </button>
              ))}
            </div>

            <div className="grid grid-cols-2 gap-3">
              <Field label="Fecha">
                <input
                  type="date"
                  value={formData.fecha}
                  onChange={(e) => setFormData({ ...formData, fecha: e.target.value })}
                  className={inputCls}
                  required
                />
              </Field>
              <Field label="Duracion (h)">
                <input
                  type="number"
                  value={formData.duracion}
                  onChange={(e) => setFormData({ ...formData, duracion: e.target.value })}
                  className={inputCls}
                />
              </Field>
              <Field label="Costo">
                <div className="relative">
                  <span className="pointer-events-none absolute left-3.5 top-1/2 -translate-y-1/2 font-semibold text-bt-ink">$</span>
                  <input
                    type="number"
                    value={formData.costo}
                    onChange={(e) => setFormData({ ...formData, costo: e.target.value })}
                    className={`${inputCls} pl-7 pr-12`}
                  />
                  <span className="pointer-events-none absolute right-3.5 top-1/2 -translate-y-1/2 text-xs font-semibold text-bt-text3">
                    COP
                  </span>
                </div>
              </Field>
              <Field label="Tecnico Responsable">
                <input
                  type="text"
                  value={formData.tecnicoResponsable}
                  onChange={(e) => setFormData({ ...formData, tecnicoResponsable: e.target.value })}
                  className={inputCls}
                  required
                />
              </Field>
            </div>

            <Field label="Descripcion">
              <textarea
                value={formData.descripcion}
                onChange={(e) => setFormData({ ...formData, descripcion: e.target.value })}
                rows={3}
                className={textareaCls}
                required
              />
            </Field>

            <Field label="Observaciones">
              <textarea
                value={formData.observaciones}
                onChange={(e) => setFormData({ ...formData, observaciones: e.target.value })}
                rows={2}
                className={textareaCls}
              />
            </Field>

            <Field label="Repuestos">
              <input
                type="text"
                value={formData.repuestos}
                onChange={(e) => setFormData({ ...formData, repuestos: e.target.value })}
                placeholder="Filtro, sensor"
                className={inputCls}
              />
            </Field>
          </form>
        </SlideOver>
      )}

      {mantenimientoToDelete && (
        <ConfirmDialog title="Eliminar Mantenimiento" onCancel={() => setMantenimientoToDelete(null)} onConfirm={handleDelete}>
          Esta accion eliminara el mantenimiento de{' '}
          <strong className="text-bt-ink">{getEquipoNombre(mantenimientoToDelete.equipoId)}</strong>. No se puede deshacer.
        </ConfirmDialog>
      )}
    </div>
  );
}
