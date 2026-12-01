import { useEffect, useState } from 'react';
import { AlertTriangle, TrendingUp, Shield } from 'lucide-react';
import { Equipo } from '../types';
import { api } from '../services/api';
import { Link } from 'react-router';
import { VerMasButton, useVerMas } from '../components/bt/VerMas';
import { Card, EquipoArt, EstadoPill, PageHeader, ProximoMantenimiento, Th, criticidadStyles } from '../components/bt/ui';

export default function Criticidad() {
  const [equipos, setEquipos] = useState<Equipo[]>([]);

  useEffect(() => {
    api.getEquipos().then(setEquipos).catch(() => setEquipos([]));
  }, []);

  const equiposCriticidadAlta = equipos.filter(e => e.criticidad === 'alta');
  const equiposCriticidadMedia = equipos.filter(e => e.criticidad === 'media');
  const equiposCriticidadBaja = equipos.filter(e => e.criticidad === 'baja');
  const verMasAlta = useVerMas(equiposCriticidadAlta);
  const verMasMedia = useVerMas(equiposCriticidadMedia);
  const verMasBaja = useVerMas(equiposCriticidadBaja);

  const criticidadData = [
    { name: 'Alta', value: equiposCriticidadAlta.length, color: '#ef4444' },
    { name: 'Media', value: equiposCriticidadMedia.length, color: '#f59e0b' },
    { name: 'Baja', value: equiposCriticidadBaja.length, color: '#10b981' },
  ];

  const tile = {
    Alta: 'bg-bt-urgent-soft text-bt-urgent',
    Media: 'bg-bt-warn-soft text-bt-warn',
    Baja: 'bg-bt-info-soft text-bt-info',
  } as const;

  const otras = [
    {
      key: 'media' as const,
      title: 'Equipos de Criticidad Media',
      desc: 'Equipos importantes para la operación que tienen alternativas disponibles',
      icon: TrendingUp,
      list: equiposCriticidadMedia,
    },
    {
      key: 'baja' as const,
      title: 'Equipos de Baja Criticidad',
      desc: 'Equipos auxiliares o de soporte con impacto limitado en la operación',
      icon: Shield,
      list: equiposCriticidadBaja,
    },
  ];

  return (
    <div>
      <PageHeader
        title="Criticidad"
        count={`${equipos.length} equipos`}
        subtitle="Clasificación de equipos por nivel de criticidad operacional"
      />

      <div className="grid grid-cols-1 gap-5 xl:grid-cols-[minmax(0,4fr)_minmax(0,7fr)]">
        {/* Distribución */}
        <Card>
          <h3 className="text-[17px] font-bold text-bt-ink">Distribución de Criticidad</h3>
          <p className="mb-5 text-sm text-bt-text2">Total Equipos: {equipos.length}</p>
          <div className="grid grid-cols-3 gap-3">
            {criticidadData.map((item) => (
              <div key={item.name} className={`flex flex-col items-center rounded-2xl py-6 ${tile[item.name as keyof typeof tile]}`}>
                <span className="text-[34px] font-extrabold leading-10 tabular">{item.value}</span>
                <span className="text-[13px] font-semibold">{item.name}</span>
                <span className="mt-1 text-xs opacity-80 tabular">
                  {equipos.length ? ((item.value / equipos.length) * 100).toFixed(1) : '0.0'}%
                </span>
              </div>
            ))}
          </div>
          <div className="mt-5 flex h-3 gap-1 overflow-hidden rounded-full bg-bt-line">
            {equipos.length > 0 &&
              criticidadData
                .filter((c) => c.value > 0)
                .map((c) => <div key={c.name} style={{ flex: c.value, background: c.color }} />)}
          </div>
          <div className="mt-4 flex flex-wrap gap-2">
            {criticidadData.map((item) => (
              <span key={item.name} className={`rounded-lg px-2.5 py-1 text-[13px] font-semibold ${tile[item.name as keyof typeof tile]}`}>
                {item.name} · {item.value}
              </span>
            ))}
          </div>
        </Card>

        {/* Alta */}
        <Card padded={false} className="overflow-hidden">
          <div className="px-5 pt-5 pb-3">
            <h3 className="flex items-center gap-2 text-[17px] font-bold text-bt-ink">
              <AlertTriangle className="h-5 w-5 text-bt-urgent" />
              Equipos de Alta Criticidad
            </h3>
            <p className="text-sm text-bt-text2">
              Equipos esenciales para la operación hospitalaria que requieren monitoreo constante
            </p>
          </div>
          <div className="overflow-x-auto">
            <table className="w-full">
              <thead>
                <tr className="border-y border-bt-line">
                  <Th className="pl-5">Equipo</Th>
                  <Th className="hidden sm:table-cell">Ubicación</Th>
                  <Th className="hidden md:table-cell">Próx. mant</Th>
                  <Th className="pr-5">Estado</Th>
                </tr>
              </thead>
              <tbody>
                {verMasAlta.visibles.map((equipo) => (
                  <tr key={equipo.id} className="border-b border-bt-line last:border-0">
                    <td className="py-3 pl-5 pr-4">
                      <Link to={`/equipos/${equipo.id}`} className="flex items-center gap-3">
                        <EquipoArt nombre={equipo.nombre} size={38} />
                        <div className="min-w-0">
                          <span className="font-semibold text-bt-ink hover:text-bt-tint-text">{equipo.nombre}</span>
                          <p className="text-[13px] text-bt-text2 md:hidden">
                            <span className="sm:hidden">{equipo.ubicacion} · </span>
                            <ProximoMantenimiento equipo={equipo} />
                          </p>
                        </div>
                      </Link>
                    </td>
                    <td className="hidden px-4 py-3 text-sm text-bt-ink sm:table-cell">{equipo.ubicacion}</td>
                    <td className="hidden px-4 py-3 text-sm md:table-cell">
                      <ProximoMantenimiento equipo={equipo} />
                    </td>
                    <td className="py-3 pl-4 pr-5">
                      <EstadoPill estado={equipo.estado} />
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
            <VerMasButton mostrados={verMasAlta.mostrados} total={verMasAlta.total} onClick={verMasAlta.verMas} />
            {equiposCriticidadAlta.length === 0 && (
              <p className="px-5 py-8 text-center text-sm text-bt-text2">Sin equipos de criticidad alta</p>
            )}
          </div>
        </Card>
      </div>

      <div className="mt-5 grid grid-cols-1 gap-5 lg:grid-cols-2">
        {otras.map((g) => {
          const Icon = g.icon;
          const vm = g.key === 'media' ? verMasMedia : verMasBaja;
          return (
            <Card key={g.key}>
              <h3 className="flex items-center gap-2 text-[17px] font-bold text-bt-ink">
                <Icon className="h-5 w-5" style={{ color: criticidadStyles[g.key].bar }} />
                {g.title}
              </h3>
              <p className="mb-4 text-sm text-bt-text2">{g.desc}</p>
              <div className="divide-y divide-bt-line">
                {vm.visibles.map((equipo) => (
                  <Link key={equipo.id} to={`/equipos/${equipo.id}`} className="flex items-center gap-3 py-2.5 hover:text-bt-tint-text">
                    <EquipoArt nombre={equipo.nombre} size={36} />
                    <div className="min-w-0">
                      <p className="truncate text-sm font-semibold text-bt-ink">{equipo.nombre}</p>
                      <p className="truncate text-[13px] text-bt-text2">{equipo.ubicacion}</p>
                    </div>
                  </Link>
                ))}
                {g.list.length === 0 && <p className="py-4 text-sm text-bt-text2">Sin equipos en este nivel</p>}
              </div>
              <VerMasButton mostrados={vm.mostrados} total={vm.total} onClick={vm.verMas} className="flex justify-center pt-3" />
            </Card>
          );
        })}
      </div>
    </div>
  );
}
