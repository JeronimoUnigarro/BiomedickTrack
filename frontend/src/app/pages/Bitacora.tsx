import { useEffect, useState } from 'react';
import { History, Lock } from 'lucide-react';
import { Bitacora as BitacoraType, Equipo } from '../types';
import { api } from '../services/api';
import { VerMasButton, useVerMas } from '../components/bt/VerMas';
import { Avatar, Card, EmptyState, PageHeader, SearchInput, StatTile, Th, initialsOf } from '../components/bt/ui';

export default function Bitacora() {
  const [bitacoras, setBitacoras] = useState<BitacoraType[]>([]);
  const [equipos, setEquipos] = useState<Equipo[]>([]);

  useEffect(() => {
    Promise.all([api.getBitacoras(), api.getEquipos()])
      .then(([bitacorasData, equiposData]) => {
        setBitacoras(bitacorasData);
        setEquipos(equiposData);
      })
      .catch(() => {
        setBitacoras([]);
        setEquipos([]);
      });
  }, []);

  const verMasBitacora = useVerMas(bitacoras);

  const getEquipoNombre = (equipoId: string) => {
    return equipos.find(e => e.id === equipoId)?.nombre || 'Equipo no encontrado';
  };

  return (
    <div>
      <PageHeader
        title="Bitácora"
        count={`${bitacoras.length} registros`}
        subtitle="Registro cronológico de todas las actividades y operaciones"
      />

      {/* Stats */}
      <div className="mb-5 grid grid-cols-2 gap-4 md:grid-cols-4">
        <StatTile label="Total Registros" value={bitacoras.length} />
        <StatTile label="Este Mes" value={bitacoras.filter(b => b.fecha.getMonth() === new Date().getMonth()).length} />
        <StatTile label="Con Firma Digital" tone="#0E7A4B" value={bitacoras.filter(b => b.firmaDigital).length} />
        <StatTile label="Usuarios Activos" value={new Set(bitacoras.map(b => b.usuario)).size} />
      </div>

      {/* Filters */}
      <div className="mb-5 flex flex-wrap items-center gap-3">
        <SearchInput className="w-full sm:min-w-[260px] sm:flex-1" ariaLabel="Buscar en bitacora" placeholder="Buscar en bitácora..." />
        <input
          type="date"
          aria-label="Filtrar bitacora por fecha"
          className="h-11 rounded-[14px] bg-bt-card px-4 text-[15px] text-bt-ink bt-shadow outline-none focus:ring-2 focus:ring-bt-tint/40"
        />
      </div>

      {/* Timeline */}
      <Card padded={false} className="overflow-hidden">
        {/* Celular: tarjetas */}
        <div className="divide-y divide-bt-line md:hidden">
          {verMasBitacora.visibles.map((bit) => (
            <div key={bit.id} className="flex gap-3 p-4">
              <Avatar text={initialsOf(bit.usuario)} size={36} />
              <div className="min-w-0 flex-1">
                <div className="flex items-start justify-between gap-2">
                  <p className="text-sm font-semibold text-bt-ink">{bit.usuario}</p>
                  <span className="shrink-0 text-xs text-bt-text2 tabular">
                    {bit.fecha.toLocaleString('es-CO', { day: '2-digit', month: 'short', hour: '2-digit', minute: '2-digit' })}
                  </span>
                </div>
                <span className="mt-1 inline-block rounded-lg bg-bt-tint-soft px-2 py-[3px] text-[12.5px] font-semibold text-bt-tint-text">
                  {bit.accion}
                </span>
                <p className="mt-1.5 text-sm font-semibold text-bt-ink">{getEquipoNombre(bit.equipoId)}</p>
                <p className="text-[13px] text-bt-text2">{bit.detalles}</p>
                {bit.firmaDigital && (
                  <span className="mt-1.5 inline-flex rounded-lg bg-bt-ok-soft px-2 py-[3px] text-[12.5px] font-semibold text-bt-ok">
                    ✓ Firmado
                  </span>
                )}
              </div>
            </div>
          ))}
        </div>

        <div className="hidden overflow-x-auto md:block">
          <table className="w-full">
            <thead>
              <tr className="border-b border-bt-line">
                <Th className="pl-5">Fecha</Th>
                <Th>Usuario</Th>
                <Th>Acción</Th>
                <Th>Equipo</Th>
                <Th>Detalles</Th>
                <Th className="hidden pr-5 xl:table-cell">Firma</Th>
              </tr>
            </thead>
            <tbody>
              {verMasBitacora.visibles.map((bit) => (
                <tr key={bit.id} className="border-b border-bt-line align-top last:border-0">
                  <td className="py-3.5 pl-5 pr-4 whitespace-nowrap">
                    <p className="font-semibold text-bt-ink tabular">
                      {bit.fecha.toLocaleTimeString('es-CO', { hour: '2-digit', minute: '2-digit' })}
                    </p>
                    <p className="text-[13px] text-bt-text2 tabular">
                      {bit.fecha.toLocaleDateString('es-CO', { day: '2-digit', month: 'short', year: 'numeric' })}
                    </p>
                  </td>
                  <td className="px-4 py-3.5">
                    <div className="flex items-center gap-2.5 whitespace-nowrap">
                      <Avatar text={initialsOf(bit.usuario)} size={32} />
                      <span className="text-sm text-bt-ink">{bit.usuario}</span>
                    </div>
                  </td>
                  <td className="px-4 py-3.5">
                    <span className="inline-block rounded-lg bg-bt-tint-soft px-2 py-[3px] text-[12.5px] font-semibold text-bt-tint-text">
                      {bit.accion}
                    </span>
                  </td>
                  <td className="px-4 py-3.5 text-sm font-semibold text-bt-ink">{getEquipoNombre(bit.equipoId)}</td>
                  <td className="px-4 py-3.5 text-sm text-bt-text2">{bit.detalles}</td>
                  <td className="hidden py-3.5 pl-4 pr-5 whitespace-nowrap xl:table-cell">
                    {bit.firmaDigital ? (
                      <span className="inline-flex items-center gap-1.5 rounded-lg bg-bt-ok-soft px-2 py-[3px] text-[12.5px] font-semibold text-bt-ok" title={bit.firmaDigital}>
                        ✓ Firmado
                      </span>
                    ) : (
                      <span className="text-sm text-bt-text3">—</span>
                    )}
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
        <VerMasButton mostrados={verMasBitacora.mostrados} total={verMasBitacora.total} onClick={verMasBitacora.verMas} />
        {bitacoras.length === 0 && (
          <EmptyState icon={<History className="h-7 w-7" />} title="No hay registros en la bitácora" />
        )}
        <div className="flex items-center gap-2 border-t border-bt-line px-5 py-3.5 text-[13px] text-bt-text2">
          <Lock className="h-4 w-4" />
          Línea de tiempo de solo lectura.
        </div>
      </Card>
    </div>
  );
}
