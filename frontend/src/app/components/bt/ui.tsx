import { ReactNode, useEffect } from 'react';
import { AlertTriangle, Check, Search, Wrench, X, Ban } from 'lucide-react';
import { CriticidadEquipo, Equipo, EstadoEquipo } from '../../types';
import desfibrilador from '../../../assets/equipos/desfibrilador.svg';
import ventilador from '../../../assets/equipos/ventilador.svg';
import bomba from '../../../assets/equipos/bomba.svg';
import electrocardiografo from '../../../assets/equipos/electrocardiografo.svg';
import monitor from '../../../assets/equipos/monitor.svg';

/** Componentes visuales del diseño BiomedicTrack v0.3 (solo presentación). */

export function cx(...c: Array<string | false | null | undefined>) {
  return c.filter(Boolean).join(' ');
}

// ------------------------------------------------------------------ Página

export function PageHeader({
  title,
  count,
  subtitle,
  actions,
}: {
  title: string;
  count?: ReactNode;
  subtitle?: ReactNode;
  actions?: ReactNode;
}) {
  return (
    <div className="flex flex-wrap items-start justify-between gap-4 mb-6">
      <div className="min-w-0">
        <h1 className="text-[32px] leading-[40px] font-extrabold tracking-[-0.03em] text-bt-ink">
          {title}
          {count !== undefined && (
            <span className="ml-3 text-base font-medium tracking-normal text-bt-text2 align-middle tabular">
              {count}
            </span>
          )}
        </h1>
        {subtitle && <p className="mt-1 text-sm text-bt-text2">{subtitle}</p>}
      </div>
      {actions && <div className="flex flex-wrap items-center gap-3">{actions}</div>}
    </div>
  );
}

export function Card({
  children,
  className,
  padded = true,
}: {
  children: ReactNode;
  className?: string;
  padded?: boolean;
}) {
  return (
    <div className={cx('bg-bt-card rounded-[22px] bt-shadow', padded && 'p-5', className)}>
      {children}
    </div>
  );
}

export function CardTitle({ children, action }: { children: ReactNode; action?: ReactNode }) {
  return (
    <div className="flex items-center justify-between gap-3 mb-4">
      <h3 className="text-[17px] leading-6 font-bold text-bt-ink">{children}</h3>
      {action}
    </div>
  );
}

// ------------------------------------------------------------------ Botones

type BtnProps = {
  children: ReactNode;
  onClick?: () => void;
  icon?: ReactNode;
  disabled?: boolean;
  type?: 'button' | 'submit';
  className?: string;
  title?: string;
  form?: string;
};

export function PrimaryButton({ children, onClick, icon, disabled, type = 'button', className, title, form }: BtnProps) {
  return (
    <button
      type={type}
      form={form}
      onClick={onClick}
      disabled={disabled}
      title={title}
      className={cx(
        'bt-gradient bt-btn-shadow inline-flex items-center justify-center gap-2 h-11 px-5 rounded-[14px]',
        'text-[15px] font-bold text-white transition-transform active:scale-[0.98] hover:brightness-105',
        'disabled:opacity-55 disabled:cursor-not-allowed disabled:shadow-none',
        className,
      )}
    >
      {icon}
      {children}
    </button>
  );
}

export function SecondaryButton({ children, onClick, icon, disabled, type = 'button', className, title }: BtnProps) {
  return (
    <button
      type={type}
      onClick={onClick}
      disabled={disabled}
      title={title}
      className={cx(
        'inline-flex items-center justify-center gap-2 h-11 px-4 rounded-[14px] bg-bt-card bt-shadow',
        'text-[15px] font-semibold text-bt-ink hover:bg-white/70 transition-colors',
        'disabled:opacity-50 disabled:cursor-not-allowed',
        className,
      )}
    >
      {icon}
      {children}
    </button>
  );
}

export function SoftButton({
  children,
  onClick,
  icon,
  disabled,
  type = 'button',
  className,
  tone = 'tint',
  title,
}: BtnProps & { tone?: 'tint' | 'neutral' | 'danger' }) {
  const tones = {
    tint: 'bg-bt-tint-soft text-bt-tint-text hover:brightness-95',
    neutral: 'bg-bt-neutral-soft text-bt-ink hover:brightness-95',
    danger: 'bg-bt-urgent-soft text-bt-urgent hover:brightness-95',
  };
  return (
    <button
      type={type}
      onClick={onClick}
      disabled={disabled}
      title={title}
      className={cx(
        'inline-flex items-center justify-center gap-2 h-10 px-4 rounded-xl text-sm font-semibold transition',
        'disabled:opacity-45 disabled:cursor-not-allowed',
        tones[tone],
        className,
      )}
    >
      {icon}
      {children}
    </button>
  );
}

export function IconButton({
  children,
  onClick,
  title,
  tone = 'neutral',
  disabled,
}: {
  children: ReactNode;
  onClick?: () => void;
  title: string;
  tone?: 'neutral' | 'danger' | 'tint';
  disabled?: boolean;
}) {
  const tones = {
    neutral: 'text-bt-text2 hover:bg-bt-neutral-soft hover:text-bt-ink',
    danger: 'text-bt-text2 hover:bg-bt-urgent-soft hover:text-bt-urgent',
    tint: 'text-bt-tint-text hover:bg-bt-tint-soft',
  };
  return (
    <button
      type="button"
      title={title}
      aria-label={title}
      onClick={onClick}
      disabled={disabled}
      className={cx(
        'inline-flex h-9 w-9 items-center justify-center rounded-xl transition-colors disabled:opacity-40 disabled:cursor-not-allowed',
        tones[tone],
      )}
    >
      {children}
    </button>
  );
}

// ------------------------------------------------------------------ Píldoras

export function Pill({
  children,
  className,
  dot,
  icon,
}: {
  children: ReactNode;
  className: string;
  dot?: boolean;
  icon?: ReactNode;
}) {
  return (
    <span
      className={cx(
        'inline-flex items-center gap-1.5 whitespace-nowrap rounded-lg px-2 py-[3px] text-[12.5px] font-semibold leading-5',
        className,
      )}
    >
      {dot && <span className="h-1.5 w-1.5 rounded-full bg-current" />}
      {icon}
      {children}
    </span>
  );
}

export const estadoStyles: Record<EstadoEquipo, { label: string; cls: string }> = {
  activo: { label: 'Activo', cls: 'bg-bt-ok-soft text-bt-ok' },
  mantenimiento: { label: 'En mantenimiento', cls: 'bg-bt-warn-soft text-bt-warn' },
  inactivo: { label: 'Inactivo', cls: 'bg-bt-urgent-soft text-bt-urgent' },
};

export function EstadoPill({ estado }: { estado: EstadoEquipo }) {
  const s = estadoStyles[estado];
  const icon =
    estado === 'activo' ? <Check className="w-3 h-3" /> : estado === 'mantenimiento' ? <Wrench className="w-3 h-3" /> : <Ban className="w-3 h-3" />;
  return <Pill className={s.cls} icon={icon}>{s.label}</Pill>;
}

export const criticidadStyles: Record<CriticidadEquipo, { label: string; cls: string; bar: string }> = {
  alta: { label: 'Alta', cls: 'bg-bt-urgent-soft text-bt-urgent', bar: '#D92D20' },
  media: { label: 'Media', cls: 'bg-bt-warn-soft text-bt-warn', bar: '#D18A00' },
  baja: { label: 'Baja', cls: 'bg-bt-info-soft text-bt-info', bar: '#2F6FED' },
};

export function CriticidadPill({ criticidad, long }: { criticidad: CriticidadEquipo; long?: boolean }) {
  const s = criticidadStyles[criticidad];
  return (
    <Pill className={s.cls} icon={long && criticidad === 'alta' ? <AlertTriangle className="w-3 h-3" /> : undefined}>
      {long ? `Criticidad ${criticidad}` : s.label}
    </Pill>
  );
}

export function TipoPill({ tipo }: { tipo: 'preventivo' | 'correctivo' }) {
  return tipo === 'preventivo' ? (
    <Pill className="bg-bt-info-soft text-bt-info">Preventivo</Pill>
  ) : (
    <Pill className="bg-bt-warn-soft text-bt-warn">Correctivo</Pill>
  );
}

function startOfDay(d: Date) {
  return new Date(d.getFullYear(), d.getMonth(), d.getDate());
}

export function diasParaMantenimiento(equipo: Equipo): number | null {
  if (!equipo.proximoMantenimiento || isNaN(equipo.proximoMantenimiento.getTime())) return null;
  return Math.round(
    (startOfDay(equipo.proximoMantenimiento).getTime() - startOfDay(new Date()).getTime()) / 86400000,
  );
}

/** Texto del próximo mantenimiento: "Vencido hace 3 días", "en 2 días" o la fecha. */
export function ProximoMantenimiento({ equipo }: { equipo: Equipo }) {
  const d = diasParaMantenimiento(equipo);
  if (d === null) return <span className="text-bt-text3">N/A</span>;
  const fecha = equipo.proximoMantenimiento!.toLocaleDateString('es-CO', { day: 'numeric', month: 'short' }).replace('.', '');
  if (d < 0) {
    return (
      <span className="inline-flex items-center gap-1.5 font-semibold text-bt-urgent">
        <span className="h-2 w-2 shrink-0 rounded-full bg-bt-urgent ring-4 ring-bt-urgent-soft" />
        Vencido hace {-d} {d === -1 ? 'día' : 'días'}
      </span>
    );
  }
  if (d <= 7) {
    return (
      <span className="font-semibold text-bt-warn tabular">
        {fecha} · {d === 0 ? 'hoy' : d === 1 ? 'mañana' : `en ${d} días`}
      </span>
    );
  }
  return <span className="text-bt-ink tabular">{fecha}</span>;
}

// ------------------------------------------------------------------ Ilustración

const arte = { desfibrilador, ventilador, bomba, electrocardiografo, monitor };
const arteBg = {
  desfibrilador: '#EEEAFB',
  ventilador: '#ECEBFB',
  bomba: '#E3F4EE',
  electrocardiografo: '#FDECEA',
  monitor: '#E6F0FB',
};

export function arteFor(nombre = ''): keyof typeof arte {
  const n = nombre.toLowerCase();
  if (n.includes('desfibril')) return 'desfibrilador';
  if (n.includes('ventilador') || n.includes('anestesia')) return 'ventilador';
  if (n.includes('bomba') || n.includes('infus')) return 'bomba';
  if (n.includes('electrocardi') || n.includes('ecg') || n.includes('ekg')) return 'electrocardiografo';
  return 'monitor';
}

export function EquipoArt({ nombre, size = 40, plain }: { nombre?: string; size?: number; plain?: boolean }) {
  const t = arteFor(nombre);
  if (plain) return <img src={arte[t]} alt="" width={size} height={size} />;
  return (
    <span
      className="inline-flex shrink-0 items-center justify-center"
      style={{ width: size, height: size, borderRadius: size * 0.28, background: arteBg[t] }}
    >
      <img src={arte[t]} alt="" width={size * 0.8} height={size * 0.8} />
    </span>
  );
}

export function ArtByName({ name, size }: { name: keyof typeof arte; size: number }) {
  return <img src={arte[name]} alt="" width={size} height={size} />;
}

// ------------------------------------------------------------------ Varios

export function Avatar({ text, size = 36 }: { text: string; size?: number }) {
  const palette = [
    'bg-bt-tint-soft text-bt-tint-text',
    'bg-bt-info-soft text-bt-info',
    'bg-bt-warn-soft text-bt-warn',
    'bg-[#EFE9FD] text-[#6A46F0]',
    'bg-bt-urgent-soft text-bt-urgent',
  ];
  const i = Array.from(text).reduce((a, c) => a + c.charCodeAt(0), 0) % palette.length;
  return (
    <span
      className={cx('inline-flex shrink-0 items-center justify-center rounded-full font-bold', palette[i])}
      style={{ width: size, height: size, fontSize: size * 0.34 }}
    >
      {text.toUpperCase()}
    </span>
  );
}

export function initialsOf(name: string) {
  return name
    .trim()
    .split(/\s+/)
    .filter(Boolean)
    .slice(0, 2)
    .map((p) => p[0])
    .join('')
    .toUpperCase();
}

export function Segmented<T extends string>({
  options,
  value,
  onChange,
  className,
}: {
  options: Array<{ value: T; label: ReactNode }>;
  value: T;
  onChange: (v: T) => void;
  className?: string;
}) {
  return (
    <div
      className={cx(
        'no-scrollbar inline-flex max-w-full items-center gap-1 overflow-x-auto rounded-[14px] bg-[#E3E8ED] p-1',
        className,
      )}
    >
      {options.map((o) => (
        <button
          key={o.value}
          type="button"
          onClick={() => onChange(o.value)}
          className={cx(
            'h-9 shrink-0 rounded-[10px] px-3 text-sm whitespace-nowrap transition-all sm:px-3.5',
            o.value === value
              ? 'bg-white font-bold text-bt-ink shadow-[0_1px_3px_rgba(11,27,43,0.12)]'
              : 'font-semibold text-bt-ink/80 hover:text-bt-ink',
          )}
        >
          {o.label}
        </button>
      ))}
    </div>
  );
}

export function SearchInput({
  value,
  onChange,
  placeholder,
  className,
  ariaLabel,
}: {
  value?: string;
  onChange?: (v: string) => void;
  placeholder: string;
  className?: string;
  ariaLabel?: string;
}) {
  return (
    <label className={cx('relative flex items-center', className)}>
      <Search className="pointer-events-none absolute left-4 h-[18px] w-[18px] text-bt-text2" />
      <input
        type="text"
        value={value}
        aria-label={ariaLabel ?? placeholder}
        onChange={(e) => onChange?.(e.target.value)}
        placeholder={placeholder}
        className="h-11 w-full rounded-[14px] bg-bt-card bt-shadow pl-11 pr-4 text-[15px] text-bt-ink placeholder:text-bt-text2 outline-none focus:ring-2 focus:ring-bt-tint/40"
      />
    </label>
  );
}

export function StatTile({ label, value, tone }: { label: string; value: ReactNode; tone?: string }) {
  return (
    <div className="rounded-2xl bg-bt-card bt-shadow px-4 py-3.5">
      <p className="flex items-center gap-1.5 text-[13px] text-bt-text2">
        {tone && <span className="h-2 w-2 rounded-full" style={{ background: tone }} />}
        {label}
      </p>
      <p className="mt-0.5 text-2xl font-bold text-bt-ink tabular">{value}</p>
    </div>
  );
}

export function EmptyState({ icon, title, children }: { icon?: ReactNode; title: string; children?: ReactNode }) {
  return (
    <div className="flex flex-col items-center justify-center px-6 py-14 text-center">
      {icon && (
        <div className="mb-4 flex h-16 w-16 items-center justify-center rounded-2xl bg-bt-info-soft text-bt-info">
          {icon}
        </div>
      )}
      <p className="text-[15px] font-semibold text-bt-ink">{title}</p>
      {children && <div className="mt-2 text-sm text-bt-text2">{children}</div>}
    </div>
  );
}

export function Th({ children, className }: { children?: ReactNode; className?: string }) {
  return (
    <th className={cx('px-4 py-3 text-left text-[13px] font-semibold text-bt-text2 whitespace-nowrap', className)}>
      {children}
    </th>
  );
}

// ------------------------------------------------------------------ Diálogos

function useEscape(onClose: () => void) {
  useEffect(() => {
    const h = (e: KeyboardEvent) => e.key === 'Escape' && onClose();
    window.addEventListener('keydown', h);
    return () => window.removeEventListener('keydown', h);
  }, [onClose]);
}

export function Modal({
  title,
  children,
  onClose,
  width = 'max-w-md',
}: {
  title: ReactNode;
  children: ReactNode;
  onClose: () => void;
  width?: string;
}) {
  useEscape(onClose);
  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center p-4">
      <div className="absolute inset-0 bg-[#0B1B2B]/35 backdrop-blur-[6px]" onClick={onClose} />
      <div
        role="dialog"
        aria-modal="true"
        className={cx('relative w-full max-h-[90vh] overflow-y-auto rounded-[26px] bg-bt-card p-6 shadow-2xl', width)}
      >
        <div className="mb-4 flex items-start justify-between gap-4">
          <h3 className="text-xl font-bold text-bt-ink">{title}</h3>
          <button
            type="button"
            onClick={onClose}
            aria-label="Cerrar"
            className="flex h-9 w-9 items-center justify-center rounded-full bg-bt-neutral-soft text-bt-ink hover:brightness-95"
          >
            <X className="h-4 w-4" />
          </button>
        </div>
        {children}
      </div>
    </div>
  );
}

export function ConfirmDialog({
  title,
  children,
  onCancel,
  onConfirm,
  confirmLabel = 'Eliminar',
}: {
  title: string;
  children: ReactNode;
  onCancel: () => void;
  onConfirm: () => void;
  confirmLabel?: string;
}) {
  useEscape(onCancel);
  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center p-4">
      <div className="absolute inset-0 bg-[#0B1B2B]/35 backdrop-blur-[6px]" onClick={onCancel} />
      <div role="alertdialog" aria-modal="true" className="relative w-full max-w-sm rounded-[22px] bg-bt-card p-6 shadow-2xl">
        <h3 className="text-lg font-bold text-bt-ink">{title}</h3>
        <div className="mt-2 text-sm leading-6 text-bt-text2">{children}</div>
        <div className="mt-6 flex justify-end gap-2">
          <SoftButton tone="neutral" onClick={onCancel}>
            Cancelar
          </SoftButton>
          <button
            type="button"
            onClick={onConfirm}
            className="h-10 rounded-xl bg-bt-urgent px-4 text-sm font-semibold text-white hover:brightness-110"
          >
            {confirmLabel}
          </button>
        </div>
      </div>
    </div>
  );
}

/** Panel lateral derecho (W05 · Registrar mantenimiento). */
export function SlideOver({
  title,
  children,
  footer,
  onClose,
}: {
  title: ReactNode;
  children: ReactNode;
  footer?: ReactNode;
  onClose: () => void;
}) {
  useEscape(onClose);
  return (
    <div className="fixed inset-0 z-50">
      <div className="absolute inset-0 bg-[#0B1B2B]/30 backdrop-blur-[6px]" onClick={onClose} />
      <div
        role="dialog"
        aria-modal="true"
        className="absolute right-3 top-3 bottom-3 flex w-[calc(100%-24px)] max-w-[500px] flex-col overflow-hidden rounded-[28px] bg-bt-bg shadow-2xl"
      >
        <div className="flex items-center justify-between px-6 pt-6 pb-4">
          <h3 className="text-xl font-bold text-bt-ink">{title}</h3>
          <button
            type="button"
            onClick={onClose}
            aria-label="Cerrar"
            className="flex h-10 w-10 items-center justify-center rounded-full bg-bt-neutral-soft hover:brightness-95"
          >
            <X className="h-4 w-4" />
          </button>
        </div>
        <div className="flex-1 overflow-y-auto px-6 pb-6">{children}</div>
        {footer && <div className="border-t border-bt-line bg-bt-card px-6 py-4">{footer}</div>}
      </div>
    </div>
  );
}

// ------------------------------------------------------------------ Formularios

export function Field({
  label,
  children,
  className,
}: {
  label: ReactNode;
  children: ReactNode;
  className?: string;
}) {
  return (
    <label className={cx('block', className)}>
      <span className="mb-1.5 block text-[13px] font-semibold text-bt-ink">{label}</span>
      {children}
    </label>
  );
}

export const inputCls =
  'w-full h-11 rounded-[12px] border border-bt-line bg-white px-3.5 text-[15px] text-bt-ink placeholder:text-bt-text3 outline-none transition focus:border-bt-tint focus:ring-2 focus:ring-bt-tint/25';

export const textareaCls =
  'w-full rounded-[12px] border border-bt-line bg-white px-3.5 py-2.5 text-[15px] text-bt-ink placeholder:text-bt-text3 outline-none transition focus:border-bt-tint focus:ring-2 focus:ring-bt-tint/25';
