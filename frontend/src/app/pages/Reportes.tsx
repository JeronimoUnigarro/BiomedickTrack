import { useEffect, useMemo, useState } from 'react';
import { Download, FileSpreadsheet } from 'lucide-react';
import { BarChart, Bar, XAxis, YAxis, CartesianGrid, Tooltip, ResponsiveContainer, LineChart, Line } from 'recharts';
import { toast } from 'sonner';
import { Equipo, Mantenimiento } from '../types';
import { api } from '../services/api';
import { Card, EstadoPill, Field, PageHeader, PrimaryButton, SecondaryButton, Th, cx, inputCls } from '../components/bt/ui';

type ReportRow = Record<string, string | number>;

function formatDate(value?: Date) {
  return value ? value.toLocaleDateString('es-CO') : 'N/A';
}

function formatCurrency(value?: number) {
  return `$${(value || 0).toLocaleString('es-CO')}`;
}

function escapeHtml(value: string | number) {
  return String(value)
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#039;');
}

function downloadFile(content: string, filename: string, type: string) {
  const blob = new Blob([content], { type });
  const url = URL.createObjectURL(blob);
  const link = document.createElement('a');
  link.href = url;
  link.download = filename;
  document.body.appendChild(link);
  link.click();
  document.body.removeChild(link);
  URL.revokeObjectURL(url);
}

function buildTableHtml(title: string, rows: ReportRow[]) {
  const headers = Object.keys(rows[0] || { Mensaje: 'Sin datos' });
  const data = rows.length ? rows : [{ Mensaje: 'Sin datos para el rango seleccionado' }];

  return `
    <!doctype html>
    <html>
      <head>
        <meta charset="utf-8" />
        <title>${escapeHtml(title)}</title>
        <style>
          body { font-family: Arial, sans-serif; color: #111827; margin: 32px; }
          h1 { font-size: 22px; margin-bottom: 4px; }
          p { color: #4b5563; margin-top: 0; }
          table { width: 100%; border-collapse: collapse; margin-top: 20px; font-size: 12px; }
          th { background: #f3f4f6; text-align: left; }
          th, td { border: 1px solid #d1d5db; padding: 8px; vertical-align: top; }
        </style>
      </head>
      <body>
        <h1>${escapeHtml(title)}</h1>
        <p>Generado desde BiomedicTrack</p>
        <table>
          <thead>
            <tr>${headers.map((header) => `<th>${escapeHtml(header)}</th>`).join('')}</tr>
          </thead>
          <tbody>
            ${data.map((row) => `
              <tr>${headers.map((header) => `<td>${escapeHtml(row[header] ?? '')}</td>`).join('')}</tr>
            `).join('')}
          </tbody>
        </table>
      </body>
    </html>
  `;
}

export default function Reportes() {
  const [tipoReporte, setTipoReporte] = useState<'equipos' | 'mantenimientos' | 'costos'>('equipos');
  const [fechaInicio, setFechaInicio] = useState('2026-01-01');
  const [fechaFin, setFechaFin] = useState('2026-12-31');
  const [equipos, setEquipos] = useState<Equipo[]>([]);
  const [mantenimientos, setMantenimientos] = useState<Mantenimiento[]>([]);

  useEffect(() => {
    Promise.all([api.getEquipos(), api.getMantenimientos()])
      .then(([equiposData, mantenimientosData]) => {
        setEquipos(equiposData);
        setMantenimientos(mantenimientosData);
      })
      .catch((error) => toast.error(error.message));
  }, []);

  const mantenimientosFiltrados = useMemo(() => {
    const inicio = new Date(`${fechaInicio}T00:00:00`);
    const fin = new Date(`${fechaFin}T23:59:59`);
    return mantenimientos.filter((mantenimiento) => mantenimiento.fecha >= inicio && mantenimiento.fecha <= fin);
  }, [fechaFin, fechaInicio, mantenimientos]);

  const equiposFiltrados = useMemo(() => {
    const inicio = new Date(`${fechaInicio}T00:00:00`);
    const fin = new Date(`${fechaFin}T23:59:59`);
    return equipos.filter((equipo) => equipo.fechaAdquisicion >= inicio && equipo.fechaAdquisicion <= fin);
  }, [equipos, fechaFin, fechaInicio]);

  const getEquipoNombre = (equipoId: string) => {
    return equipos.find((equipo) => equipo.id === equipoId)?.nombre || 'Equipo no encontrado';
  };

  const buildReportRows = (): ReportRow[] => {
    if (tipoReporte === 'equipos') {
      return equiposFiltrados.map((equipo) => ({
        Equipo: equipo.nombre,
        Marca: equipo.marca,
        Modelo: equipo.modelo,
        Serie: equipo.serie,
        Area: equipo.area,
        Ubicacion: equipo.ubicacion,
        Estado: equipo.estado,
        Criticidad: equipo.criticidad,
        'Fecha adquisicion': formatDate(equipo.fechaAdquisicion),
        'Ultimo mantenimiento': formatDate(equipo.ultimoMantenimiento),
        'Proximo mantenimiento': formatDate(equipo.proximoMantenimiento),
      }));
    }

    if (tipoReporte === 'mantenimientos') {
      return mantenimientosFiltrados.map((mantenimiento) => ({
        Equipo: getEquipoNombre(mantenimiento.equipoId),
        Tipo: mantenimiento.tipo,
        Fecha: formatDate(mantenimiento.fecha),
        Tecnico: mantenimiento.tecnicoResponsable,
        Descripcion: mantenimiento.descripcion,
        Costo: formatCurrency(mantenimiento.costo),
        Duracion: mantenimiento.duracion ? `${mantenimiento.duracion}h` : 'N/A',
        Repuestos: mantenimiento.repuestos?.join(', ') || 'N/A',
      }));
    }

    return costosPorMes.map((item) => ({
      Mes: item.mes,
      Costo: formatCurrency(item.costo),
    }));
  };

  const reportTitle = {
    equipos: 'Reporte de Inventario de Equipos',
    mantenimientos: 'Reporte de Mantenimientos',
    costos: 'Reporte de Analisis de Costos',
  }[tipoReporte];

  const handleExportar = (formato: 'pdf' | 'excel') => {
    const rows = buildReportRows();
    const html = buildTableHtml(`${reportTitle} (${fechaInicio} a ${fechaFin})`, rows);
    const filename = `${tipoReporte}-${fechaInicio}-${fechaFin}`;

    if (formato === 'excel') {
      downloadFile(html, `${filename}.xls`, 'application/vnd.ms-excel;charset=utf-8');
      toast.success('Reporte Excel generado');
      return;
    }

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

  const equiposPorArea = useMemo(() => {
    const grouped = equiposFiltrados.reduce<Record<string, number>>((acc, equipo) => {
      const area = equipo.area || 'Sin area';
      acc[area] = (acc[area] ?? 0) + 1;
      return acc;
    }, {});

    return Object.entries(grouped).map(([area, cantidad]) => ({ area, cantidad }));
  }, [equiposFiltrados]);

  const costosPorMes = useMemo(() => {
    const meses = ['Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio', 'Julio', 'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre'];
    return meses.map((mes, index) => ({
      mes,
      costo: mantenimientosFiltrados.filter(m => m.fecha.getMonth() === index).reduce((sum, m) => sum + (m.costo || 0), 0),
    }));
  }, [mantenimientosFiltrados]);

  const mantenimientosPorTipo = useMemo(() => {
    const meses = ['Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio', 'Julio', 'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre'];
    return meses.map((mes, index) => ({
      mes,
      preventivo: mantenimientosFiltrados.filter(m => m.fecha.getMonth() === index && m.tipo === 'preventivo').length,
      correctivo: mantenimientosFiltrados.filter(m => m.fecha.getMonth() === index && m.tipo === 'correctivo').length,
    }));
  }, [mantenimientosFiltrados]);

  const costoTotal = costosPorMes.reduce((sum, item) => sum + item.costo, 0);
  const promedioMensual = costoTotal / Math.max(costosPorMes.length, 1);
  const mesMasAlto = costosPorMes.reduce((max, item) => item.costo > max.costo ? item : max, costosPorMes[0]);
  const mesMasBajo = costosPorMes.reduce((min, item) => item.costo < min.costo ? item : min, costosPorMes[0]);

  const tipos = [
    { value: 'equipos' as const, label: 'Inventario de Equipos', desc: 'Equipos adquiridos en el rango, por área' },
    { value: 'mantenimientos' as const, label: 'Mantenimientos', desc: 'Preventivos y correctivos por mes' },
    { value: 'costos' as const, label: 'Analisis de Costos', desc: 'Costo de mantenimiento por mes' },
  ];
  const axis = { fontSize: 12, fill: '#5B6B7C' };

  return (
    <div>
      <PageHeader
        title="Reportes"
        subtitle="Genera reportes detallados y visualiza analisis estadisticos"
        actions={
          <>
            <SecondaryButton onClick={() => handleExportar('excel')} icon={<FileSpreadsheet className="h-[18px] w-[18px]" />}>
              Exportar Excel
            </SecondaryButton>
            <PrimaryButton onClick={() => handleExportar('pdf')} icon={<Download className="h-[18px] w-[18px]" />}>
              Exportar PDF
            </PrimaryButton>
          </>
        }
      />

      <div className="grid grid-cols-1 gap-5 xl:grid-cols-[380px_minmax(0,1fr)]">
        {/* Configurar Reporte */}
        <Card className="self-start">
          <p className="mb-2 text-[13px] font-semibold text-bt-ink" id="tipo-reporte">
            Tipo de Reporte
          </p>
          <div className="space-y-2" role="radiogroup" aria-labelledby="tipo-reporte">
            {tipos.map((t) => {
              const active = tipoReporte === t.value;
              return (
                <button
                  key={t.value}
                  type="button"
                  role="radio"
                  aria-checked={active}
                  onClick={() => setTipoReporte(t.value)}
                  className={cx(
                    'flex w-full items-center gap-3 rounded-[16px] border px-4 py-3 text-left transition',
                    active ? 'border-bt-tint bg-bt-tint-soft/50' : 'border-bt-line hover:bg-bt-bg',
                  )}
                >
                  <span
                    className={cx(
                      'flex h-5 w-5 shrink-0 items-center justify-center rounded-full border-2',
                      active ? 'border-bt-tint' : 'border-[#C5CED6]',
                    )}
                  >
                    {active && <span className="h-2.5 w-2.5 rounded-full bg-bt-tint" />}
                  </span>
                  <span>
                    <span className="block text-[15px] font-semibold text-bt-ink">{t.label}</span>
                    <span className="block text-[13px] text-bt-text2">{t.desc}</span>
                  </span>
                </button>
              );
            })}
          </div>

          <div className="mt-5 grid grid-cols-2 gap-3">
            <Field label="Fecha Inicio">
              <input
                id="fecha-inicio-reporte"
                type="date"
                value={fechaInicio}
                onChange={(e) => setFechaInicio(e.target.value)}
                aria-label="Fecha inicio del reporte"
                className={inputCls}
              />
            </Field>
            <Field label="Fecha Fin">
              <input
                id="fecha-fin-reporte"
                type="date"
                value={fechaFin}
                onChange={(e) => setFechaFin(e.target.value)}
                aria-label="Fecha fin del reporte"
                className={inputCls}
              />
            </Field>
          </div>

          <p className="mt-5 mb-2 text-[13px] font-semibold text-bt-ink">Formato</p>
          <div className="grid grid-cols-2 gap-2">
            <PrimaryButton onClick={() => handleExportar('pdf')} icon={<Download className="h-4 w-4" />}>
              PDF
            </PrimaryButton>
            <SecondaryButton onClick={() => handleExportar('excel')} icon={<FileSpreadsheet className="h-4 w-4" />}>
              Excel
            </SecondaryButton>
          </div>
        </Card>

        {/* Vista previa */}
        <div className="rounded-[24px] bg-[#E6EBEF] p-5">
          <p className="mb-4 text-[15px] font-semibold text-bt-ink">Vista previa</p>
          <div className="rounded-[14px] bg-white p-7 shadow-[0_8px_30px_rgba(11,27,43,0.10)]">
            <div className="flex items-start justify-between gap-4 border-b-2 border-bt-ink pb-3">
              <div>
                <p className="font-bold text-bt-ink">BiomedicTrack</p>
                <p className="text-[13px] text-bt-text2">Hospital E.S.E Juan Pablo II</p>
              </div>
              <p className="text-right text-[13px] text-bt-text2 tabular">
                {fechaInicio} a {fechaFin}
              </p>
            </div>
            <h2 className="mt-5 text-xl font-bold text-bt-ink">{reportTitle}</h2>

            {tipoReporte === 'equipos' && (
              <>
                <p className="mt-5 mb-2 text-sm font-semibold text-bt-ink">Distribucion de Equipos por Area</p>
                <ResponsiveContainer width="100%" height={260}>
                  <BarChart data={equiposPorArea}>
                    <CartesianGrid strokeDasharray="3 3" vertical={false} stroke="#E8ECF0" />
                    <XAxis dataKey="area" tick={axis} axisLine={false} tickLine={false} />
                    <YAxis tick={axis} axisLine={false} tickLine={false} allowDecimals={false} />
                    <Tooltip />
                    <Bar dataKey="cantidad" fill="#0B9C96" radius={[6, 6, 0, 0]} />
                  </BarChart>
                </ResponsiveContainer>

                <p className="mt-5 mb-2 text-sm font-semibold text-bt-ink">Resumen de Inventario</p>
                <div className="overflow-x-auto">
                  <table className="w-full text-sm">
                    <thead>
                      <tr className="border-b border-bt-line">
                        <Th className="pl-0">Equipo</Th>
                        <Th>Area</Th>
                        <Th>Estado</Th>
                        <Th>Criticidad</Th>
                        <Th>Ultimo Mant.</Th>
                      </tr>
                    </thead>
                    <tbody>
                      {equiposFiltrados.slice(0, 5).map((equipo) => (
                        <tr key={equipo.id} className="border-b border-bt-line last:border-0">
                          <td className="py-2.5 pr-4 font-semibold text-bt-ink">{equipo.nombre}</td>
                          <td className="px-4 py-2.5 text-bt-text2">{equipo.area}</td>
                          <td className="px-4 py-2.5">
                            <EstadoPill estado={equipo.estado} />
                          </td>
                          <td className="px-4 py-2.5 capitalize text-bt-ink">{equipo.criticidad}</td>
                          <td className="px-4 py-2.5 text-bt-text2 tabular">
                            {equipo.ultimoMantenimiento?.toLocaleDateString('es-CO') || 'N/A'}
                          </td>
                        </tr>
                      ))}
                    </tbody>
                  </table>
                </div>
              </>
            )}

            {tipoReporte === 'mantenimientos' && (
              <>
                <div className="mt-5 grid grid-cols-3 gap-3">
                  {[
                    { label: 'Total Mantenimientos', value: mantenimientosFiltrados.length },
                    { label: 'Preventivos', value: mantenimientosFiltrados.filter(m => m.tipo === 'preventivo').length },
                    { label: 'Correctivos', value: mantenimientosFiltrados.filter(m => m.tipo === 'correctivo').length },
                  ].map((s) => (
                    <div key={s.label} className="rounded-xl border border-bt-line p-3">
                      <p className="text-xs text-bt-text2">{s.label}</p>
                      <p className="text-2xl font-bold text-bt-ink tabular">{s.value}</p>
                    </div>
                  ))}
                </div>
                <p className="mt-5 mb-2 text-sm font-semibold text-bt-ink">Mantenimientos por Tipo</p>
                <ResponsiveContainer width="100%" height={260}>
                  <LineChart data={mantenimientosPorTipo}>
                    <CartesianGrid strokeDasharray="3 3" vertical={false} stroke="#E8ECF0" />
                    <XAxis dataKey="mes" tick={axis} axisLine={false} tickLine={false} tickFormatter={(m: string) => m.slice(0, 3)} />
                    <YAxis tick={axis} axisLine={false} tickLine={false} allowDecimals={false} />
                    <Tooltip />
                    <Line type="monotone" dataKey="preventivo" stroke="#2F6FED" strokeWidth={2.5} dot={false} />
                    <Line type="monotone" dataKey="correctivo" stroke="#D18A00" strokeWidth={2.5} dot={false} />
                  </LineChart>
                </ResponsiveContainer>
              </>
            )}

            {tipoReporte === 'costos' && (
              <>
                <div className="mt-5 grid grid-cols-2 gap-3 md:grid-cols-4">
                  {[
                    { label: 'Costo Total', value: `$${(costoTotal / 1000000).toFixed(1)}M` },
                    { label: 'Promedio Mensual', value: `$${(promedioMensual / 1000000).toFixed(1)}M` },
                    { label: 'Mes Mas Alto', value: mesMasAlto?.mes ?? 'N/A' },
                    { label: 'Mes Mas Bajo', value: mesMasBajo?.mes ?? 'N/A' },
                  ].map((s) => (
                    <div key={s.label} className="rounded-xl border border-bt-line p-3">
                      <p className="text-xs text-bt-text2">{s.label}</p>
                      <p className="text-xl font-bold text-bt-ink tabular">{s.value}</p>
                    </div>
                  ))}
                </div>
                <p className="mt-5 mb-2 text-sm font-semibold text-bt-ink">Evolucion de Costos de Mantenimiento</p>
                <ResponsiveContainer width="100%" height={260}>
                  <LineChart data={costosPorMes}>
                    <CartesianGrid strokeDasharray="3 3" vertical={false} stroke="#E8ECF0" />
                    <XAxis dataKey="mes" tick={axis} axisLine={false} tickLine={false} tickFormatter={(m: string) => m.slice(0, 3)} />
                    <YAxis tick={axis} axisLine={false} tickLine={false} />
                    <Tooltip formatter={(value: number) => `$${value.toLocaleString('es-CO')}`} />
                    <Line type="monotone" dataKey="costo" stroke="#0B9C96" strokeWidth={3} dot={false} />
                  </LineChart>
                </ResponsiveContainer>
              </>
            )}
          </div>
        </div>
      </div>
    </div>
  );
}
