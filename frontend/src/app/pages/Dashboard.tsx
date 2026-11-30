import { useEffect, useState } from 'react';
import { Link } from 'react-router';
import { useAuth } from '../contexts/AuthContext';
import { AlertTriangle, Wrench } from 'lucide-react';
import { PieChart, Pie, Cell, ResponsiveContainer } from 'recharts';
import { Alerta, Equipo, Mantenimiento } from '../types';
import { api } from '../services/api';
import { Card, CardTitle, EquipoArt, Pill, TipoPill, criticidadStyles } from '../components/bt/ui';

export default function Dashboard() {
  const { user } = useAuth();
  const [equipos, setEquipos] = useState<Equipo[]>([]);
  const [mantenimientos, setMantenimientos] = useState<Mantenimiento[]>([]);
  const [alertas, setAlertas] = useState<Alerta[]>([]);

  useEffect(() => {
    Promise.all([api.getEquipos(), api.getMantenimientos(), api.getAlertas()])
      .then(([equiposData, mantenimientosData, alertasData]) => {
        setEquipos(equiposData);
        setMantenimientos(mantenimientosData);
        setAlertas(alertasData);
      })
      .catch(() => {
        setEquipos([]);
        setMantenimientos([]);
        setAlertas([]);
      });
  }, []);

  // Calcular estadísticas
  const totalEquipos = equipos.length;
  const equiposActivos = equipos.filter(e => e.estado === 'activo').length;
  const equiposMantenimiento = equipos.filter(e => e.estado === 'mantenimiento').length;
  const equiposInactivos = equipos.filter(e => e.estado === 'inactivo').length;
  const alertasActivas = alertas.filter(a => !a.leida).length;
  const equiposCriticos = equipos.filter(e => e.criticidad === 'alta').length;
  const mantenimientosMes = mantenimientos.filter(
    m => m.fecha.getMonth() === new Date().getMonth()
  ).length;
  const costoMantenimientoMes = mantenimientos
    .filter(m => m.fecha.getMonth() === new Date().getMonth())
    .reduce((sum, m) => sum + (m.costo || 0), 0);

  // Datos para gráficas
  const estadoData = [
    { name: 'Activos', value: equiposActivos, color: '#14A66B' },
    { name: 'En mantenimiento', value: equiposMantenimiento, color: '#E5A400' },
    { name: 'Inactivos', value: equiposInactivos, color: '#E5322D' },
  ];

  const criticidadData = [
    { key: 'alta' as const, value: equipos.filter(e => e.criticidad === 'alta').length },
    { key: 'media' as const, value: equipos.filter(e => e.criticidad === 'media').length },
    { key: 'baja' as const, value: equipos.filter(e => e.criticidad === 'baja').length },
  ];

  const noLeidas = alertas
    .filter(a => !a.leida)
    .sort((a, b) => ['alta', 'media', 'baja'].indexOf(a.prioridad) - ['alta', 'media', 'baja'].indexOf(b.prioridad));
  const altas = noLeidas.filter(a => a.prioridad === 'alta').length;

  const today = new Date().toLocaleDateString('es-CO', { weekday: 'long', day: 'numeric', month: 'long', year: 'numeric' });

  return (
    <div>
      {/* Welcome */}
      <div className="mb-6">
        <p className="text-[15px] text-bt-text2">{today.charAt(0).toUpperCase() + today.slice(1)}</p>
        <h1 className="text-[32px] leading-[40px] font-extrabold tracking-[-0.03em] text-bt-ink">
          Hola, {user?.nombre}
        </h1>
      </div>

      <div className="grid grid-cols-1 gap-5 xl:grid-cols-3">
        {/* Atención inmediata */}
        <Card className="xl:col-span-2 bg-gradient-to-b from-[#FFF3F2] to-white" padded={false}>
          <div className="flex items-start justify-between gap-4 px-5 pt-5">
            <div className="flex items-start gap-3">
              <span className="flex h-10 w-10 items-center justify-center rounded-xl bg-bt-urgent-soft text-bt-urgent">
                <AlertTriangle className="h-5 w-5" />
              </span>
              <div>
                <h3 className="text-[17px] font-bold text-bt-ink">Atención inmediata</h3>
                <p className="text-sm text-bt-text2">
                  {alertasActivas} alertas sin leer · {altas} de prioridad alta
                </p>
              </div>
            </div>
            <Link to="/alertas" className="shrink-0 pt-2 text-sm font-semibold text-bt-tint-text hover:underline">
              Ver todas
            </Link>
          </div>
          <div className="mt-3 px-2 pb-2">
            {noLeidas.length === 0 ? (
              <p className="px-3 py-8 text-center text-sm text-bt-text2">No hay alertas sin leer</p>
            ) : (
              <table className="w-full">
                <thead>
                  <tr className="text-left text-[13px] font-semibold text-bt-text2">
                    <th className="px-3 py-2">Equipo</th>
                    <th className="hidden px-3 py-2 md:table-cell">Alerta</th>
                    <th className="hidden px-3 py-2 sm:table-cell">Prioridad</th>
                    <th className="px-3 py-2" />
                  </tr>
                </thead>
                <tbody>
                  {noLeidas.slice(0, 4).map((a) => (
                    <tr key={a.id} className="border-t border-bt-line">
                      <td className="px-3 py-3">
                        <div className="flex items-center gap-3">
                          <EquipoArt nombre={a.equipoNombre} size={40} />
                          <div className="min-w-0">
                            <span className="font-semibold text-bt-ink">{a.equipoNombre}</span>
                            <p className="text-[13px] text-bt-text2 md:hidden">{a.mensaje}</p>
                            <span className="mt-1 inline-block sm:hidden">
                              <Pill className={criticidadStyles[a.prioridad].cls} dot={a.prioridad === 'alta'}>
                                {criticidadStyles[a.prioridad].label}
                              </Pill>
                            </span>
                          </div>
                        </div>
                      </td>
                      <td className="hidden px-3 py-3 text-sm text-bt-text2 md:table-cell">{a.mensaje}</td>
                      <td className="hidden px-3 py-3 sm:table-cell">
                        <Pill className={criticidadStyles[a.prioridad].cls} dot={a.prioridad === 'alta'}>
                          {criticidadStyles[a.prioridad].label}
                        </Pill>
                      </td>
                      <td className="px-3 py-3 text-right">
                        <Link
                          to={`/equipos/${a.equipoId}`}
                          className="inline-flex h-9 items-center rounded-xl bg-bt-tint-soft px-3.5 text-sm font-semibold text-bt-tint-text hover:brightness-95"
                        >
                          Ver
                        </Link>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            )}
          </div>
        </Card>

        {/* Inventario */}
        <Card>
          <CardTitle>Estado de equipos</CardTitle>
          <div className="flex items-center gap-5">
            <div className="relative h-[136px] w-[136px] shrink-0">
              <ResponsiveContainer width="100%" height="100%">
                <PieChart>
                  <Pie
                    data={totalEquipos ? estadoData : [{ name: 'vacío', value: 1, color: '#E8ECF0' }]}
                    dataKey="value"
                    innerRadius={52}
                    outerRadius={66}
                    paddingAngle={totalEquipos ? 2 : 0}
                    startAngle={90}
                    endAngle={-270}
                    stroke="none"
                  >
                    {(totalEquipos ? estadoData : [{ color: '#E8ECF0' }]).map((entry, index) => (
                      <Cell key={`cell-${index}`} fill={entry.color} />
                    ))}
                  </Pie>
                </PieChart>
              </ResponsiveContainer>
              <div className="absolute inset-0 flex flex-col items-center justify-center">
                <span className="text-[28px] font-extrabold leading-none text-bt-ink tabular">{totalEquipos}</span>
                <span className="text-xs text-bt-text2">equipos</span>
              </div>
            </div>
            <ul className="flex-1 space-y-2.5">
              {estadoData.map((item) => (
                <li key={item.name} className="flex items-center gap-2 text-sm">
                  <span className="h-2.5 w-2.5 rounded-full" style={{ backgroundColor: item.color }} />
                  <span className="flex-1 text-bt-text2">{item.name}</span>
                  <span className="font-bold text-bt-ink tabular">{item.value}</span>
                </li>
              ))}
            </ul>
          </div>
        </Card>

        {/* Actividad reciente */}
        <Card>
          <CardTitle action={<Link to="/mantenimientos" className="text-sm font-semibold text-bt-tint-text hover:underline">Ver todos</Link>}>
            Actividad reciente
          </CardTitle>
          <div className="divide-y divide-bt-line">
            {mantenimientos.slice(0, 5).map((mant) => {
              const equipo = equipos.find(e => e.id === mant.equipoId);
              return (
                <div key={mant.id} className="flex items-center gap-3 py-3 first:pt-0">
                  <div className="w-10 shrink-0 text-center">
                    <p className="text-lg font-bold leading-6 text-bt-ink tabular">{mant.fecha.getDate()}</p>
                    <p className="text-xs text-bt-text2">
                      {mant.fecha.toLocaleDateString('es-CO', { month: 'short' }).replace('.', '')}
                    </p>
                  </div>
                  <div className="min-w-0 flex-1">
                    <p className="truncate font-semibold text-bt-ink">{equipo?.nombre}</p>
                    <p className="truncate text-[13px] text-bt-text2">{mant.descripcion}</p>
                    <p className="truncate text-xs text-bt-text3">{mant.tecnicoResponsable}</p>
                  </div>
                  <TipoPill tipo={mant.tipo} />
                </div>
              );
            })}
            {mantenimientos.length === 0 && (
              <p className="py-6 text-center text-sm text-bt-text2">Sin mantenimientos registrados</p>
            )}
          </div>
        </Card>

        {/* Este mes */}
        <Card>
          <CardTitle>Este mes</CardTitle>
          <div className="grid grid-cols-2 gap-3">
            <div className="rounded-2xl bg-bt-bg p-4">
              <p className="text-[13px] text-bt-text2">Mantenimientos</p>
              <p className="mt-1 text-[28px] font-extrabold leading-8 text-bt-ink tabular">{mantenimientosMes}</p>
            </div>
            <div className="rounded-2xl bg-bt-bg p-4">
              <p className="text-[13px] text-bt-text2">Costo mantenimiento</p>
              <p className="mt-1 text-[28px] font-extrabold leading-8 text-bt-ink tabular">
                ${(costoMantenimientoMes / 1000000).toFixed(1)}M
              </p>
            </div>
            <div className="rounded-2xl bg-bt-bg p-4">
              <p className="text-[13px] text-bt-text2">Equipos activos</p>
              <p className="mt-1 text-[28px] font-extrabold leading-8 text-bt-ink tabular">{equiposActivos}</p>
            </div>
            <div className="rounded-2xl bg-bt-bg p-4">
              <p className="flex items-center gap-1.5 text-[13px] text-bt-text2">
                <Wrench className="h-3.5 w-3.5" /> En mantenimiento
              </p>
              <p className="mt-1 text-[28px] font-extrabold leading-8 text-bt-ink tabular">{equiposMantenimiento}</p>
            </div>
          </div>
        </Card>

        {/* Por criticidad */}
        <Card>
          <CardTitle
            action={<Link to="/criticidad" className="text-sm font-semibold text-bt-tint-text hover:underline">Ver detalle</Link>}
          >
            Por criticidad
          </CardTitle>
          <div className="mb-4 flex h-3 gap-1 overflow-hidden rounded-full bg-bt-line">
            {totalEquipos > 0 &&
              criticidadData
                .filter((c) => c.value > 0)
                .map((c) => (
                  <div key={c.key} style={{ flex: c.value, background: criticidadStyles[c.key].bar }} />
                ))}
          </div>
          <div className="grid grid-cols-3 gap-3">
            {criticidadData.map((c) => (
              <div key={c.key} className="rounded-2xl bg-bt-bg p-4">
                <p className="text-[13px] text-bt-text2">{criticidadStyles[c.key].label}</p>
                <p className="mt-1 text-[28px] font-extrabold leading-8 text-bt-ink tabular">{c.value}</p>
              </div>
            ))}
          </div>
          <p className="mt-4 flex items-center gap-2 text-[13px] text-bt-text2">
            <AlertTriangle className="h-4 w-4 text-bt-urgent" />
            {equiposCriticos} equipos de criticidad alta
          </p>
        </Card>
      </div>
    </div>
  );
}
