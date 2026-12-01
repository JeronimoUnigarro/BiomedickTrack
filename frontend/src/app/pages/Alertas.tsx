import { useEffect, useState } from 'react';
import { Bell, CheckCheck, Check, AlertTriangle, Clock, XCircle } from 'lucide-react';
import { toast } from 'sonner';
import { Alerta } from '../types';
import { api } from '../services/api';
import { Link } from 'react-router';
import { ConVerMas } from '../components/bt/VerMas';
import { Card, EmptyState, EquipoArt, PageHeader, SecondaryButton, Segmented, StatTile, cx, criticidadStyles } from '../components/bt/ui';

export default function Alertas() {
  const [alertas, setAlertas] = useState<Alerta[]>([]);
  const [filter, setFilter] = useState<'todas' | 'alta' | 'media' | 'baja'>('todas');

  useEffect(() => {
    api.getAlertas()
      .then(setAlertas)
      .catch((error) => toast.error(error.message));
  }, []);

  const filteredAlertas = alertas.filter(a =>
    filter === 'todas' || a.prioridad === filter
  );

  const marcarComoLeida = async (id: string) => {
    try {
      const alerta = await api.markAlertaRead(id);
      setAlertas(alertas.map(a => a.id === id ? alerta : a));
      toast.success('Alerta marcada como leida');
    } catch (error) {
      toast.error(error instanceof Error ? error.message : 'No se pudo actualizar la alerta');
    }
  };

  const marcarTodasLeidas = async () => {
    try {
      await api.markAllAlertasRead();
      setAlertas(alertas.map(a => ({ ...a, leida: true })));
      toast.success('Todas las alertas marcadas como leidas');
    } catch (error) {
      toast.error(error instanceof Error ? error.message : 'No se pudieron actualizar las alertas');
    }
  };



  const grupos = [
    { key: 'alta' as const, label: 'Alta prioridad', dot: 'bg-bt-urgent' },
    { key: 'media' as const, label: 'Media prioridad', dot: 'bg-[#E5A400]' },
    { key: 'baja' as const, label: 'Baja prioridad', dot: 'bg-bt-info' },
  ];

  const iconFor = (tipo: string) => {
    switch (tipo) {
      case 'mantenimiento_vencido':
      case 'equipo_inactivo':
        return <XCircle className="h-3.5 w-3.5" />;
      case 'mantenimiento_proximo':
        return <Clock className="h-3.5 w-3.5" />;
      case 'equipo_critico':
        return <AlertTriangle className="h-3.5 w-3.5" />;
      default:
        return <Bell className="h-3.5 w-3.5" />;
    }
  };

  return (
    <div>
      <PageHeader
        title="Alertas"
        count={`${alertas.filter(a => !a.leida).length} sin leer`}
        subtitle="Notificaciones y alertas importantes sobre equipos"
        actions={
          <>
            <Segmented<'todas' | 'alta' | 'media' | 'baja'>
              value={filter}
              onChange={setFilter}
              options={[
                { value: 'todas', label: 'Todas' },
                { value: 'alta', label: 'Alta Prioridad' },
                { value: 'media', label: 'Media Prioridad' },
                { value: 'baja', label: 'Baja Prioridad' },
              ]}
            />
            <SecondaryButton onClick={marcarTodasLeidas} icon={<CheckCheck className="h-[18px] w-[18px]" />}>
              Marcar todas como leidas
            </SecondaryButton>
          </>
        }
      />

      <div className="mb-5 grid grid-cols-2 gap-4 md:grid-cols-4">
        <StatTile label="Total Alertas" value={alertas.length} />
        <StatTile label="No Leidas" tone="#0B9C96" value={alertas.filter(a => !a.leida).length} />
        <StatTile label="Alta Prioridad" tone="#D92D20" value={alertas.filter(a => a.prioridad === 'alta').length} />
        <StatTile label="Leidas" value={alertas.filter(a => a.leida).length} />
      </div>

      <Card padded={false} className="overflow-hidden">
        {grupos.map((g) => {
          const items = filteredAlertas.filter((a) => a.prioridad === g.key);
          if (items.length === 0) return null;
          return (
            <section key={g.key}>
              <p className="flex items-center gap-2 bg-bt-bg/60 px-5 py-2.5 text-[12.5px] font-bold uppercase tracking-[0.05em] text-bt-text2">
                <span className={cx('h-2 w-2 rounded-full', g.dot)} />
                {g.label} · {items.length}
              </p>
              <ConVerMas items={items} resetKey={filter}>{(visibles) => visibles.map((alerta) => (
                <div
                  key={alerta.id}
                  className={cx(
                    'flex items-center gap-3 border-t border-bt-line px-4 py-3.5 sm:gap-4 sm:px-5',
                    !alerta.leida && 'border-l-[3px] border-l-bt-tint bg-bt-tint-soft/25',
                  )}
                >
                  <span className={cx('hidden h-2 w-2 shrink-0 rounded-full sm:block', alerta.leida ? 'bg-transparent' : g.dot)} />
                  <EquipoArt nombre={alerta.equipoNombre} size={40} />
                  <div className="min-w-0 flex-1">
                    <Link to={`/equipos/${alerta.equipoId}`} className="font-semibold text-bt-ink hover:text-bt-tint-text">
                      {alerta.equipoNombre}
                    </Link>
                    <p className={cx('text-sm', alerta.prioridad === 'alta' ? 'text-bt-urgent' : 'text-bt-ink')}>
                      {alerta.mensaje}
                    </p>
                    <p className="mt-0.5 flex flex-wrap items-center gap-x-2 gap-y-1 text-[13px] text-bt-text2">
                      <span className={cx('inline-flex items-center gap-1 rounded-md px-1.5 py-px font-semibold', criticidadStyles[alerta.prioridad].cls)}>
                        {iconFor(alerta.tipo)}
                        {alerta.prioridad.toUpperCase()}
                      </span>
                      Fecha: {alerta.fecha.toLocaleDateString('es-CO')}
                    </p>
                  </div>
                  {!alerta.leida && (
                    <button
                      onClick={() => marcarComoLeida(alerta.id)}
                      title="Marcar como leida"
                      aria-label="Marcar como leida"
                      className="flex h-9 shrink-0 items-center gap-1.5 rounded-xl bg-bt-tint-soft px-2.5 text-sm font-semibold text-bt-tint-text hover:brightness-95 sm:px-3"
                    >
                      <Check className="h-4 w-4" />
                      <span className="hidden sm:inline">Leída</span>
                    </button>
                  )}
                </div>
              ))}</ConVerMas>
            </section>
          );
        })}

        {filteredAlertas.length === 0 && (
          <EmptyState icon={<Bell className="h-7 w-7" />} title="No hay alertas en esta categoria" />
        )}
      </Card>
    </div>
  );
}
