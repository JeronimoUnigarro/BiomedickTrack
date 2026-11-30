import { useEffect, useState } from 'react';
import { useParams, Link, useNavigate } from 'react-router';
import { ChevronRight, Download, QrCode as QrCodeIcon, Check, Wrench, Lock, History, Package } from 'lucide-react';
import { QRCodeSVG } from 'qrcode.react';
import { toast } from 'sonner';
import { Bitacora, Equipo, Mantenimiento } from '../types';
import { api } from '../services/api';
import {
  Card,
  CriticidadPill,
  EmptyState,
  EquipoArt,
  EstadoPill,
  Modal,
  PrimaryButton,
  ProximoMantenimiento,
  SecondaryButton,
  Segmented,
  SoftButton,
  Avatar,
  initialsOf,
} from '../components/bt/ui';

function getFriendlyQrCode(id: string) {
  const hash = Array.from(id).reduce((sum, char) => sum + char.charCodeAt(0), 0);
  return `QR-${String((hash % 999) + 1).padStart(3, '0')}`;
}

export default function EquipoDetalle() {
  const { id } = useParams();
  const navigate = useNavigate();
  const [activeTab, setActiveTab] = useState('mantenimientos');
  const [showQR, setShowQR] = useState(false);
  const [equipo, setEquipo] = useState<Equipo | null>(null);
  const [mantenimientos, setMantenimientos] = useState<Mantenimiento[]>([]);
  const [bitacoras, setBitacoras] = useState<Bitacora[]>([]);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    if (!id) return;

    Promise.all([api.getEquipo(id), api.getMantenimientos(), api.getBitacoras()])
      .then(([equipoData, mantenimientosData, bitacorasData]) => {
        setEquipo(equipoData);
        setMantenimientos(mantenimientosData.filter(m => m.equipoId === id));
        setBitacoras(bitacorasData.filter(b => b.equipoId === id));
      })
      .catch((error) => toast.error(error.message))
      .finally(() => setLoading(false));
  }, [id]);

  if (loading) {
    return <div className="py-16 text-center text-sm text-bt-text2">Cargando equipo...</div>;
  }

  if (!equipo) {
    return (
      <div className="py-16 text-center">
        <p className="text-bt-text2">Equipo no encontrado</p>
        <Link to="/equipos" className="mt-4 inline-block font-semibold text-bt-tint-text hover:underline">
          Volver a equipos
        </Link>
      </div>
    );
  }

  const tabs = [
    { id: 'general', label: 'Información General' },
    { id: 'especificaciones', label: 'Especificaciones Técnicas' },
    { id: 'mantenimientos', label: 'Historial de Mantenimiento' },
    { id: 'bitacora', label: 'Bitácora' },
  ];

  const downloadQR = () => {
    const svg = document.getElementById('qr-code');
    if (svg) {
      const svgData = new XMLSerializer().serializeToString(svg);
      const canvas = document.createElement('canvas');
      const ctx = canvas.getContext('2d');
      const img = new Image();
      img.onload = () => {
        canvas.width = img.width;
        canvas.height = img.height;
        ctx?.drawImage(img, 0, 0);
        const pngFile = canvas.toDataURL('image/png');
        const downloadLink = document.createElement('a');
        downloadLink.download = `QR-${equipo.serie}.png`;
        downloadLink.href = pngFile;
        downloadLink.click();
      };
      img.src = 'data:image/svg+xml;base64,' + btoa(svgData);
    }
    toast.success('QR descargado exitosamente');
  };

  const friendlyQrCode = getFriendlyQrCode(equipo.id);
  const qrValue = `${window.location.origin}/equipos/${equipo.id}?qr=${friendlyQrCode}`;

  const Row = ({ label, value }: { label: string; value: React.ReactNode }) => (
    <div className="flex items-start justify-between gap-4 border-b border-bt-line py-3 last:border-0">
      <span className="text-sm text-bt-text2">{label}</span>
      <span className="text-right text-sm font-semibold text-bt-ink">{value || 'N/A'}</span>
    </div>
  );

  const Section = ({ title, children }: { title: string; children: React.ReactNode }) => (
    <div className="mb-5 last:mb-0">
      <p className="mb-1 text-[13px] font-semibold uppercase tracking-[0.04em] text-bt-text3">{title}</p>
      {children}
    </div>
  );

  return (
    <div>
      {/* Breadcrumb */}
      <nav className="mb-4 flex items-center gap-2 text-sm">
        <Link to="/equipos" className="font-semibold text-bt-tint-text hover:underline">
          Equipos
        </Link>
        <ChevronRight className="h-4 w-4 text-bt-text3" />
        <span className="text-bt-text2 tabular">{equipo.serie}</span>
      </nav>

      {/* Header */}
      <Card className="mb-5">
        <div className="flex flex-wrap items-center gap-5">
          <div className="flex h-[140px] w-[160px] items-center justify-center rounded-[22px] bg-[#EEEAFB]">
            <EquipoArt nombre={equipo.nombre} size={118} plain />
          </div>
          <div className="min-w-[260px] flex-1">
            <p className="text-sm font-semibold text-[#6A46F0] tabular">
              {equipo.serie} · {equipo.area} · {equipo.ubicacion}
            </p>
            <h1 className="mt-1 text-[30px] leading-[38px] font-extrabold tracking-[-0.03em] text-bt-ink">{equipo.nombre}</h1>
            <div className="mt-2 flex flex-wrap items-center gap-2">
              <EstadoPill estado={equipo.estado} />
              <CriticidadPill criticidad={equipo.criticidad} long />
              <span className="rounded-lg bg-bt-bg px-2 py-[3px] text-[12.5px]">
                Próx. mant: <ProximoMantenimiento equipo={equipo} />
              </span>
            </div>
          </div>
          <SecondaryButton onClick={() => setShowQR(true)} icon={<QrCodeIcon className="h-[18px] w-[18px]" />}>
            Ver QR
          </SecondaryButton>
        </div>
      </Card>

      <div className="grid grid-cols-1 gap-5 xl:grid-cols-[minmax(0,5fr)_minmax(0,7fr)]">
        {/* Información */}
        <Card>
          <h3 className="mb-3 text-[17px] font-bold text-bt-ink">Información General</h3>
          <Section title="Información Básica">
            <Row label="Nombre del Equipo" value={equipo.nombre} />
            <Row label="Marca" value={equipo.marca} />
            <Row label="Modelo" value={equipo.modelo} />
            <Row label="Número de Serie" value={<span className="tabular">{equipo.serie}</span>} />
          </Section>
          <Section title="Fabricante">
            <Row label="Fabricante" value={equipo.fabricante} />
            <Row label="País de Origen" value={equipo.paisOrigen} />
            <Row label="Año de Fabricación" value={equipo.añoFabricacion} />
          </Section>
          <Section title="Adquisición">
            <Row label="Fecha de Adquisición" value={equipo.fechaAdquisicion.toLocaleDateString('es-CO')} />
            <Row label="Costo de Adquisición" value={`$${equipo.costoAdquisicion.toLocaleString('es-CO')} COP`} />
            <Row label="Proveedor" value={equipo.proveedor} />
          </Section>
          <Section title="Ubicación y Responsable">
            <Row label="Ubicación" value={equipo.ubicacion} />
            <Row label="Área" value={equipo.area} />
            <Row label="Responsable" value={equipo.responsable} />
          </Section>
          {equipo.accesorios.length > 0 && (
            <Section title="Accesorios">
              <div className="flex flex-wrap gap-2 pt-1">
                {equipo.accesorios.map((accesorio, index) => (
                  <span key={index} className="rounded-lg bg-bt-info-soft px-2.5 py-1 text-[13px] font-medium text-bt-info">
                    {accesorio}
                  </span>
                ))}
              </div>
            </Section>
          )}
          {equipo.observaciones && (
            <Section title="Observaciones">
              <p className="rounded-2xl bg-bt-bg p-4 text-sm text-bt-ink">{equipo.observaciones}</p>
            </Section>
          )}
        </Card>

        {/* Historial */}
        <Card>
          <div className="mb-4 flex flex-wrap items-center justify-between gap-3">
            <h3 className="text-[17px] font-bold text-bt-ink">Historial</h3>
            <Segmented
              value={activeTab}
              onChange={setActiveTab}
              options={[
                { value: 'mantenimientos', label: 'Mantenimientos' },
                { value: 'especificaciones', label: 'Especificaciones' },
                { value: 'bitacora', label: 'Bitácora' },
              ].filter((t) => tabs.some((x) => x.id === t.value))}
            />
          </div>

          {/* Mantenimientos Tab */}
          {activeTab === 'mantenimientos' && (
            <div>
              {mantenimientos.map((mant, i) => (
                <div key={mant.id} className="flex gap-4">
                  <div className="flex flex-col items-center">
                    <span
                      className={`flex h-8 w-8 shrink-0 items-center justify-center rounded-full ${
                        mant.tipo === 'preventivo' ? 'bg-bt-info-soft text-bt-info' : 'bg-bt-warn-soft text-[#D97706]'
                      }`}
                    >
                      {mant.tipo === 'preventivo' ? <Check className="h-4 w-4" /> : <Wrench className="h-4 w-4" />}
                    </span>
                    {i < mantenimientos.length - 1 && <span className="w-0.5 flex-1 bg-bt-line" />}
                  </div>
                  <div className="min-w-0 flex-1 pb-5">
                    <div className="flex items-start justify-between gap-3">
                      <p className="text-[15px] font-semibold text-bt-ink">
                        {mant.tipo.charAt(0).toUpperCase() + mant.tipo.slice(1)}
                      </p>
                      <span className="shrink-0 text-[13px] text-bt-text2 tabular">{mant.fecha.toLocaleDateString('es-CO')}</span>
                    </div>
                    <p className="text-[13px] text-bt-text2 tabular">
                      Técnico: {mant.tecnicoResponsable}
                      {mant.duracion && <> · Duración: {mant.duracion}h</>}
                      {mant.costo && <> · ${mant.costo.toLocaleString('es-CO')}</>}
                    </p>
                    <p className="mt-1 text-sm text-bt-ink">{mant.descripcion}</p>
                    {mant.observaciones && <p className="mt-0.5 text-[13px] text-bt-text2">{mant.observaciones}</p>}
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
                </div>
              ))}
              {mantenimientos.length === 0 && (
                <EmptyState icon={<Wrench className="h-7 w-7" />} title="No hay mantenimientos registrados" />
              )}
            </div>
          )}

          {/* Especificaciones Tab */}
          {activeTab === 'especificaciones' && (
            <div>
              {equipo.especificaciones.voltaje && <Row label="Voltaje" value={equipo.especificaciones.voltaje} />}
              {equipo.especificaciones.frecuencia && <Row label="Frecuencia" value={equipo.especificaciones.frecuencia} />}
              {equipo.especificaciones.potencia && <Row label="Potencia" value={equipo.especificaciones.potencia} />}
              {equipo.especificaciones.dimensiones && <Row label="Dimensiones" value={equipo.especificaciones.dimensiones} />}
              {equipo.especificaciones.peso && <Row label="Peso" value={equipo.especificaciones.peso} />}
              {equipo.especificaciones.otros && (
                <div className="mt-4">
                  <p className="mb-1 text-sm text-bt-text2">Otras Especificaciones</p>
                  <p className="rounded-2xl bg-bt-bg p-4 text-sm text-bt-ink">{equipo.especificaciones.otros}</p>
                </div>
              )}
              {!Object.values(equipo.especificaciones).some(Boolean) && (
                <EmptyState icon={<Package className="h-7 w-7" />} title="Sin especificaciones técnicas registradas" />
              )}
            </div>
          )}

          {/* Bitácora Tab */}
          {activeTab === 'bitacora' && (
            <div className="space-y-3">
              {bitacoras.map((bit) => (
                <div key={bit.id} className="flex gap-3 rounded-2xl bg-bt-bg p-4">
                  <Avatar text={initialsOf(bit.usuario)} size={36} />
                  <div className="min-w-0 flex-1">
                    <div className="flex items-start justify-between gap-3">
                      <p className="text-[15px] font-semibold text-bt-ink">{bit.accion}</p>
                      <span className="shrink-0 text-[13px] text-bt-text2 tabular">{bit.fecha.toLocaleString('es-CO')}</span>
                    </div>
                    <p className="text-[13px] text-bt-text2">{bit.usuario}</p>
                    <p className="mt-1 text-sm text-bt-ink">{bit.detalles}</p>
                    {bit.firmaDigital && (
                      <p className="mt-2 inline-flex items-center gap-1.5 rounded-lg bg-bt-ok-soft px-2 py-0.5 text-[12.5px] font-medium text-bt-ok">
                        <Lock className="h-3 w-3" /> Firma: {bit.firmaDigital}
                      </p>
                    )}
                  </div>
                </div>
              ))}
              {bitacoras.length === 0 && (
                <EmptyState icon={<History className="h-7 w-7" />} title="No hay registros en la bitácora" />
              )}
            </div>
          )}
        </Card>
      </div>

      {/* QR Modal */}
      {showQR && (
        <Modal title="Código QR del Equipo" onClose={() => setShowQR(false)} width="max-w-sm">
          <div className="flex flex-col items-center text-center">
            <div className="rounded-[20px] bg-white p-3 ring-1 ring-bt-line">
              <QRCodeSVG id="qr-code" value={qrValue} size={232} level="H" includeMargin={true} />
            </div>
            <span className="mt-4 rounded-lg bg-bt-tint-soft px-3 py-1 text-sm font-bold text-bt-tint-text tabular">
              {friendlyQrCode}
            </span>
            <p className="mt-3 text-sm text-bt-text2">Escanea este código para acceder a la hoja de vida del equipo</p>
            <div className="mt-6 grid w-full grid-cols-2 gap-3">
              <SoftButton tone="neutral" onClick={() => setShowQR(false)} className="h-11">
                Cerrar
              </SoftButton>
              <PrimaryButton onClick={downloadQR} icon={<Download className="h-[18px] w-[18px]" />}>
                Descargar
              </PrimaryButton>
            </div>
          </div>
        </Modal>
      )}
    </div>
  );
}
