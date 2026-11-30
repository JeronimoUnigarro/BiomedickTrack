import { useMemo, useState } from 'react';
import { ChevronLeft, ChevronRight, Edit, Trash2 } from 'lucide-react';
import { Mantenimiento } from '../../types';
import { Card, EquipoArt, IconButton, TipoPill, cx } from './ui';

/**
 * Vista de calendario (Mes / Semana) de los mantenimientos ya registrados.
 * Solo presenta los mismos datos que la lista, agrupados por su fecha.
 */

const DIAS = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];

// Las fechas "YYYY-MM-DD" ya llegan como fecha local (ver api-client.ts).
const keyLocal = (d: Date) => `${d.getFullYear()}-${d.getMonth()}-${d.getDate()}`;

function startOfWeek(d: Date) {
  const r = new Date(d.getFullYear(), d.getMonth(), d.getDate());
  r.setDate(r.getDate() - ((r.getDay() + 6) % 7)); // lunes
  return r;
}

function addDays(d: Date, n: number) {
  const r = new Date(d);
  r.setDate(r.getDate() + n);
  return r;
}

export function MantenimientosCalendario({
  mantenimientos,
  vista,
  getEquipoNombre,
  canManage,
  onEdit,
  onDelete,
}: {
  mantenimientos: Mantenimiento[];
  vista: 'mes' | 'semana';
  getEquipoNombre: (id: string) => string;
  canManage: boolean;
  onEdit: (m: Mantenimiento) => void;
  onDelete: (m: Mantenimiento) => void;
}) {
  const hoy = new Date();
  const [cursor, setCursor] = useState(new Date(hoy.getFullYear(), hoy.getMonth(), hoy.getDate()));
  const [seleccionado, setSeleccionado] = useState(cursor);

  const porDia = useMemo(() => {
    const map = new Map<string, Mantenimiento[]>();
    for (const m of mantenimientos) {
      if (isNaN(m.fecha.getTime())) continue;
      const k = keyLocal(m.fecha);
      map.set(k, [...(map.get(k) ?? []), m]);
    }
    return map;
  }, [mantenimientos]);

  const dias = useMemo(() => {
    if (vista === 'semana') {
      const ini = startOfWeek(cursor);
      return Array.from({ length: 7 }, (_, i) => addDays(ini, i));
    }
    const primero = new Date(cursor.getFullYear(), cursor.getMonth(), 1);
    const ini = startOfWeek(primero);
    const ultimo = new Date(cursor.getFullYear(), cursor.getMonth() + 1, 0);
    const semanas = Math.ceil(((primero.getDay() + 6) % 7 + ultimo.getDate()) / 7);
    return Array.from({ length: semanas * 7 }, (_, i) => addDays(ini, i));
  }, [cursor, vista]);

  const mover = (dir: number) => {
    setCursor((c) =>
      vista === 'semana' ? addDays(c, dir * 7) : new Date(c.getFullYear(), c.getMonth() + dir, 1),
    );
  };

  const titulo =
    vista === 'semana'
      ? `${dias[0].toLocaleDateString('es-CO', { day: 'numeric', month: 'short' })} – ${dias[6].toLocaleDateString('es-CO', {
          day: 'numeric',
          month: 'short',
          year: 'numeric',
        })}`
      : cursor.toLocaleDateString('es-CO', { month: 'long', year: 'numeric' });

  const delDia = porDia.get(keyLocal(seleccionado)) ?? [];
  const maxChips = vista === 'semana' ? 8 : 2;
  const etiquetaDia = seleccionado.toLocaleDateString('es-CO', { weekday: 'long', day: 'numeric', month: 'long' });
  const esHoy = keyLocal(seleccionado) === keyLocal(hoy);

  return (
    <div className="grid grid-cols-1 gap-5 xl:grid-cols-[minmax(0,1fr)_360px]">
      <Card padded={false} className="overflow-hidden">
        <div className="flex flex-wrap items-center justify-between gap-3 px-5 py-4">
          <h3 className="text-lg font-bold text-bt-ink first-letter:uppercase">{titulo}</h3>
          <div className="flex items-center gap-2">
            <span className="hidden rounded-lg bg-bt-info-soft px-2 py-[3px] text-[12.5px] font-semibold text-bt-info sm:inline">Preventivo</span>
            <span className="hidden rounded-lg bg-bt-warn-soft px-2 py-[3px] text-[12.5px] font-semibold text-bt-warn sm:inline">Correctivo</span>
            <button
              onClick={() => {
                const h = new Date(hoy.getFullYear(), hoy.getMonth(), hoy.getDate());
                setCursor(h);
                setSeleccionado(h);
              }}
              className="ml-2 h-9 rounded-xl px-3 text-sm font-semibold text-bt-tint-text hover:bg-bt-tint-soft"
            >
              Hoy
            </button>
            <IconButton title="Anterior" onClick={() => mover(-1)}>
              <ChevronLeft className="h-5 w-5" />
            </IconButton>
            <IconButton title="Siguiente" onClick={() => mover(1)}>
              <ChevronRight className="h-5 w-5" />
            </IconButton>
          </div>
        </div>

        <div className="grid grid-cols-7 border-t border-bt-line">
          {DIAS.map((d) => (
            <div key={d} className="px-1 py-2 text-center text-[12px] font-semibold text-bt-text2 sm:px-2.5 sm:text-left sm:text-[13px]">
              {d}
            </div>
          ))}
          {dias.map((d, i) => {
            const items = porDia.get(keyLocal(d)) ?? [];
            const fuera = vista === 'mes' && d.getMonth() !== cursor.getMonth();
            const finde = i % 7 >= 5;
            const sel = keyLocal(d) === keyLocal(seleccionado);
            const esH = keyLocal(d) === keyLocal(hoy);
            return (
              <button
                key={d.toISOString()}
                type="button"
                onClick={() => setSeleccionado(d)}
                className={cx(
                  'flex min-w-0 flex-col items-center gap-1 border-t border-l border-bt-line p-1 text-left sm:items-stretch sm:p-1.5 transition-colors first:border-l-0 [&:nth-child(7n+1)]:border-l-0',
                  vista === 'semana' ? 'min-h-[120px] sm:min-h-[300px]' : 'min-h-[60px] sm:min-h-[104px]',
                  sel ? 'bg-bt-tint-soft/45' : 'hover:bg-bt-bg/70',
                )}
              >
                <span
                  className={cx(
                    'flex h-7 w-7 items-center justify-center rounded-full text-sm font-semibold tabular',
                    esH ? 'bg-bt-tint text-white' : fuera || finde ? 'text-bt-text3' : 'text-bt-ink',
                  )}
                >
                  {d.getDate()}
                </span>
                {items.length > 0 && (
                  <span className="flex flex-wrap gap-0.5 px-0.5 sm:hidden" aria-label={`${items.length} mantenimientos`}>
                    {items.slice(0, 4).map((m) => (
                      <span
                        key={m.id}
                        className={cx('h-1.5 w-1.5 rounded-full', m.tipo === 'preventivo' ? 'bg-bt-info' : 'bg-[#D18A00]')}
                      />
                    ))}
                  </span>
                )}
                {items.slice(0, maxChips).map((m) => (
                  <span
                    key={m.id}
                    title={`${getEquipoNombre(m.equipoId)} · ${m.descripcion}`}
                    className={cx(
                      'hidden truncate rounded-md px-1.5 py-0.5 text-[12px] font-medium sm:block',
                      m.tipo === 'preventivo' ? 'bg-bt-info-soft text-bt-info' : 'bg-bt-warn-soft text-bt-warn',
                    )}
                  >
                    {getEquipoNombre(m.equipoId)}
                  </span>
                ))}
                {items.length > maxChips && (
                  <span className="hidden px-1.5 text-[12px] text-bt-text2 sm:block">+{items.length - maxChips} más</span>
                )}
              </button>
            );
          })}
        </div>
      </Card>

      <Card className="self-start">
        <p className="text-[13px] text-bt-text2">{esHoy ? 'Hoy' : 'Día seleccionado'}</p>
        <h3 className="mb-4 text-xl font-extrabold tracking-[-0.02em] text-bt-ink first-letter:uppercase">{etiquetaDia}</h3>
        {delDia.length === 0 ? (
          <p className="rounded-2xl bg-bt-bg px-4 py-6 text-center text-sm text-bt-text2">
            No hay mantenimientos registrados este día
          </p>
        ) : (
          <div className="divide-y divide-bt-line">
            {delDia.map((m) => (
              <div key={m.id} className="flex items-center gap-3 py-3 first:pt-0">
                <EquipoArt nombre={getEquipoNombre(m.equipoId)} size={42} />
                <div className="min-w-0 flex-1">
                  <p className="truncate text-[15px] font-semibold text-bt-ink">{getEquipoNombre(m.equipoId)}</p>
                  <p className="truncate text-[13px] text-bt-text2">
                    {m.tipo === 'preventivo' ? 'Preventivo' : 'Correctivo'} · {m.tecnicoResponsable}
                  </p>
                  <p className="truncate text-[13px] text-bt-text3">{m.descripcion}</p>
                </div>
                {canManage ? (
                  <div className="flex">
                    <IconButton title="Editar mantenimiento" tone="tint" onClick={() => onEdit(m)}>
                      <Edit className="h-4 w-4" />
                    </IconButton>
                    <IconButton title="Eliminar mantenimiento" tone="danger" onClick={() => onDelete(m)}>
                      <Trash2 className="h-4 w-4" />
                    </IconButton>
                  </div>
                ) : (
                  <TipoPill tipo={m.tipo} />
                )}
              </div>
            ))}
          </div>
        )}
      </Card>
    </div>
  );
}
