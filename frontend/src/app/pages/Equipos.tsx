import { useEffect, useState } from 'react';
import { Link } from 'react-router';
import { Plus, Eye, Edit, Trash2, Download, Package } from 'lucide-react';
import { Equipo, EstadoEquipo } from '../types';
import { toast } from 'sonner';
import { api } from '../services/api';
import { useAuth } from '../contexts/AuthContext';
import { VerMasButton, useVerMas } from '../components/bt/VerMas';
import {
  Card,
  ConfirmDialog,
  CriticidadPill,
  EmptyState,
  EquipoArt,
  EstadoPill,
  IconButton,
  PageHeader,
  ProximoMantenimiento,
  SearchInput,
  SecondaryButton,
  Segmented,
  Th,
} from '../components/bt/ui';

function escapeHtml(value: string | number) {
  return String(value)
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#039;');
}

function formatDate(value?: Date) {
  return value ? value.toLocaleDateString('es-CO') : 'N/A';
}

export default function Equipos() {
  const { user } = useAuth();
  const canManageEquipos = user?.role === 'ingeniero';
  const [equipos, setEquipos] = useState<Equipo[]>([]);
  const [loading, setLoading] = useState(true);
  const [searchTerm, setSearchTerm] = useState('');
  const [filterEstado, setFilterEstado] = useState<EstadoEquipo | 'todos'>('todos');
  const [showDeleteModal, setShowDeleteModal] = useState(false);
  const [equipoToDelete, setEquipoToDelete] = useState<string | null>(null);

  useEffect(() => {
    api.getEquipos()
      .then(setEquipos)
      .catch((error) => toast.error(error.message))
      .finally(() => setLoading(false));
  }, []);

  // Filtrar equipos
  const filteredEquipos = equipos.filter(equipo => {
    const matchesSearch = 
      equipo.nombre.toLowerCase().includes(searchTerm.toLowerCase()) ||
      equipo.marca.toLowerCase().includes(searchTerm.toLowerCase()) ||
      equipo.serie.toLowerCase().includes(searchTerm.toLowerCase());
    
    const matchesEstado = filterEstado === 'todos' || equipo.estado === filterEstado;
    
    return matchesSearch && matchesEstado;
  });

  const verMasEquipos = useVerMas(filteredEquipos, `${searchTerm}|${filterEstado}`);

  const handleDelete = (id: string) => {
    setEquipoToDelete(id);
    setShowDeleteModal(true);
  };

  const handleExportPdf = () => {
    const rows = filteredEquipos.length ? filteredEquipos : equipos;
    const html = `
      <!doctype html>
      <html>
        <head>
          <meta charset="utf-8" />
          <title>Reporte de Equipos</title>
          <style>
            body { font-family: Arial, sans-serif; color: #111827; margin: 32px; }
            h1 { font-size: 22px; margin-bottom: 4px; }
            p { color: #4b5563; margin-top: 0; }
            table { width: 100%; border-collapse: collapse; margin-top: 20px; font-size: 11px; }
            th { background: #f3f4f6; text-align: left; }
            th, td { border: 1px solid #d1d5db; padding: 7px; vertical-align: top; }
          </style>
        </head>
        <body>
          <h1>Reporte de Equipos</h1>
          <p>Generado desde BiomedicTrack - ${new Date().toLocaleDateString('es-CO')}</p>
          <table>
            <thead>
              <tr>
                <th>Equipo</th>
                <th>Marca</th>
                <th>Modelo</th>
                <th>Serie</th>
                <th>Area</th>
                <th>Ubicacion</th>
                <th>Estado</th>
                <th>Criticidad</th>
                <th>Ultimo Mant.</th>
                <th>Proximo Mant.</th>
              </tr>
            </thead>
            <tbody>
              ${rows.map((equipo) => `
                <tr>
                  <td>${escapeHtml(equipo.nombre)}</td>
                  <td>${escapeHtml(equipo.marca)}</td>
                  <td>${escapeHtml(equipo.modelo)}</td>
                  <td>${escapeHtml(equipo.serie)}</td>
                  <td>${escapeHtml(equipo.area)}</td>
                  <td>${escapeHtml(equipo.ubicacion)}</td>
                  <td>${escapeHtml(equipo.estado)}</td>
                  <td>${escapeHtml(equipo.criticidad)}</td>
                  <td>${escapeHtml(formatDate(equipo.ultimoMantenimiento))}</td>
                  <td>${escapeHtml(formatDate(equipo.proximoMantenimiento))}</td>
                </tr>
              `).join('')}
            </tbody>
          </table>
        </body>
      </html>
    `;

    const printWindow = window.open('', '_blank', 'width=1000,height=800');
    if (!printWindow) {
      toast.error('Permite ventanas emergentes para exportar PDF');
      return;
    }

    printWindow.document.open();
    printWindow.document.write(html);
    printWindow.document.close();
    printWindow.focus();
    printWindow.print();
    toast.success('Reporte PDF listo para guardar');
  };

  const confirmDelete = async () => {
    if (!equipoToDelete) return;

    try {
      await api.deleteEquipo(equipoToDelete);
      setEquipos(equipos.filter(e => e.id !== equipoToDelete));
      toast.success('Equipo eliminado exitosamente');
    } catch (error) {
      toast.error(error instanceof Error ? error.message : 'No se pudo eliminar el equipo');
    } finally {
      setShowDeleteModal(false);
      setEquipoToDelete(null);
    }
  };

  return (
    <div>
      <PageHeader
        title="Equipos"
        count={equipos.length}
        actions={
          <>
            <SecondaryButton onClick={handleExportPdf} icon={<Download className="h-[18px] w-[18px]" />}>
              Exportar
            </SecondaryButton>
            {canManageEquipos && (
              <Link
                to="/equipos/nuevo"
                className="bt-gradient bt-btn-shadow inline-flex h-11 items-center gap-2 rounded-[14px] px-5 text-[15px] font-bold text-white hover:brightness-105"
              >
                <Plus className="h-[18px] w-[18px]" />
                Registrar Equipo
              </Link>
            )}
          </>
        }
      />

      {/* Filters */}
      <div className="mb-5 flex flex-wrap items-center gap-3">
        <SearchInput
          className="w-full sm:min-w-[260px] sm:flex-1"
          ariaLabel="Buscar equipos por nombre, marca o serie"
          placeholder="Buscar por nombre, marca o serie..."
          value={searchTerm}
          onChange={setSearchTerm}
        />
        <Segmented<EstadoEquipo | 'todos'>
          value={filterEstado}
          onChange={setFilterEstado}
          options={[
            { value: 'todos', label: `Todos · ${equipos.length}` },
            { value: 'activo', label: `Activos · ${equipos.filter(e => e.estado === 'activo').length}` },
            { value: 'mantenimiento', label: `En mantenimiento · ${equipos.filter(e => e.estado === 'mantenimiento').length}` },
            { value: 'inactivo', label: `Inactivos · ${equipos.filter(e => e.estado === 'inactivo').length}` },
          ]}
        />
      </div>

      {/* Table */}
      <Card padded={false} className="overflow-hidden">
        {/* Celular: tarjetas */}
        <div className="divide-y divide-bt-line md:hidden">
          {verMasEquipos.visibles.map((equipo) => (
            <div key={equipo.id} className="flex gap-3 p-4">
              <Link to={`/equipos/${equipo.id}`} className="shrink-0">
                <EquipoArt nombre={equipo.nombre} size={48} />
              </Link>
              <div className="min-w-0 flex-1">
                <Link to={`/equipos/${equipo.id}`} className="block font-semibold text-bt-ink">
                  {equipo.nombre}
                </Link>
                <p className="text-[13px] text-bt-text2 tabular">
                  {equipo.serie} · {equipo.ubicacion}
                </p>
                <div className="mt-2 flex flex-wrap items-center gap-1.5">
                  <EstadoPill estado={equipo.estado} />
                  <CriticidadPill criticidad={equipo.criticidad} />
                </div>
                <p className="mt-2 text-[13px] text-bt-text2">
                  Próx. mant: <ProximoMantenimiento equipo={equipo} />
                </p>
              </div>
              {canManageEquipos && (
                <div className="flex shrink-0 flex-col items-center gap-1">
                  <Link
                    to={`/equipos/${equipo.id}/editar`}
                    className="inline-flex h-9 w-9 items-center justify-center rounded-xl text-bt-text2 hover:bg-bt-tint-soft hover:text-bt-tint-text"
                    title="Editar"
                  >
                    <Edit className="h-[18px] w-[18px]" />
                  </Link>
                  <IconButton title="Eliminar" tone="danger" onClick={() => handleDelete(equipo.id)}>
                    <Trash2 className="h-[18px] w-[18px]" />
                  </IconButton>
                </div>
              )}
            </div>
          ))}
        </div>

        {/* Tablet / escritorio: tabla */}
        <div className="hidden overflow-x-auto md:block">
          <table className="w-full">
            <thead>
              <tr className="border-b border-bt-line">
                <Th className="pl-5">Equipo</Th>
                <Th className="hidden xl:table-cell">Marca / Modelo</Th>
                <Th className="hidden xl:table-cell">Ubicación</Th>
                <Th>Criticidad</Th>
                <Th>Estado</Th>
                <Th className="hidden 2xl:table-cell">Último mant.</Th>
                <Th>
                  <span className="2xl:hidden">Próx. mant.</span>
                  <span className="hidden 2xl:inline">Próximo mantenimiento</span>
                </Th>
                {canManageEquipos && <Th className="pr-5 text-right">Acciones</Th>}
              </tr>
            </thead>
            <tbody>
              {verMasEquipos.visibles.map((equipo) => (
                <tr key={equipo.id} className="border-b border-bt-line last:border-0 hover:bg-bt-bg/60">
                  <td className="py-3 pl-5 pr-4">
                    <Link to={`/equipos/${equipo.id}`} className="flex items-center gap-3">
                      <EquipoArt nombre={equipo.nombre} size={40} />
                      <div className="min-w-0">
                        <p className="font-semibold text-bt-ink hover:text-bt-tint-text">{equipo.nombre}</p>
                        <p className="text-[13px] text-bt-text2 tabular">
                          {equipo.serie} · {equipo.area}
                        </p>
                      </div>
                    </Link>
                  </td>
                  <td className="hidden px-4 py-3 xl:table-cell">
                    <p className="text-sm text-bt-ink">{equipo.marca}</p>
                    <p className="text-[13px] text-bt-text2">{equipo.modelo}</p>
                  </td>
                  <td className="hidden px-4 py-3 text-sm text-bt-ink xl:table-cell">{equipo.ubicacion}</td>
                  <td className="px-4 py-3">
                    <CriticidadPill criticidad={equipo.criticidad} />
                  </td>
                  <td className="px-4 py-3">
                    <EstadoPill estado={equipo.estado} />
                  </td>
                  <td className="hidden px-4 py-3 text-sm text-bt-ink tabular 2xl:table-cell">
                    {equipo.ultimoMantenimiento?.toLocaleDateString('es-CO') || 'N/A'}
                  </td>
                  <td className="px-4 py-3 text-sm">
                    <ProximoMantenimiento equipo={equipo} />
                  </td>
                  {canManageEquipos && (
                    <td className="py-3 pl-4 pr-5">
                      <div className="flex items-center justify-end gap-1">
                        <Link
                          to={`/equipos/${equipo.id}`}
                          className="hidden h-9 w-9 items-center justify-center rounded-xl text-bt-text2 hover:bg-bt-neutral-soft hover:text-bt-ink 2xl:inline-flex"
                          title="Ver detalles"
                        >
                          <Eye className="h-[18px] w-[18px]" />
                        </Link>
                        <Link
                          to={`/equipos/${equipo.id}/editar`}
                          className="inline-flex h-9 w-9 items-center justify-center rounded-xl text-bt-text2 hover:bg-bt-tint-soft hover:text-bt-tint-text"
                          title="Editar"
                        >
                          <Edit className="h-[18px] w-[18px]" />
                        </Link>
                        <IconButton title="Eliminar" tone="danger" onClick={() => handleDelete(equipo.id)}>
                          <Trash2 className="h-[18px] w-[18px]" />
                        </IconButton>
                      </div>
                    </td>
                  )}
                </tr>
              ))}
            </tbody>
          </table>
        </div>

        <VerMasButton mostrados={verMasEquipos.mostrados} total={verMasEquipos.total} onClick={verMasEquipos.verMas} />

        {loading && <p className="py-12 text-center text-sm text-bt-text2">Cargando equipos...</p>}

        {!loading && filteredEquipos.length === 0 && (
          <EmptyState icon={<Package className="h-7 w-7" />} title="No se encontraron equipos" />
        )}
      </Card>

      {/* Delete Modal */}
      {showDeleteModal && (
        <ConfirmDialog title="¿Eliminar Equipo?" onCancel={() => setShowDeleteModal(false)} onConfirm={confirmDelete}>
          Esta acción no se puede deshacer. ¿Estás seguro de que deseas eliminar este equipo?
        </ConfirmDialog>
      )}
    </div>
  );
}
