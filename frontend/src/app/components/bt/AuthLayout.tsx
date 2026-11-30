import { ReactNode } from 'react';
import { ArtByName } from './ui';

/** W01 · pantalla dividida: hero con ilustraciones + formulario. */
export function AuthLayout({ children }: { children: ReactNode }) {
  const tiles: Array<{ name: Parameters<typeof ArtByName>[0]['name']; size: number; x: string; y: string; rot: number }> = [
    { name: 'monitor', size: 150, x: '10%', y: '14%', rot: -5 },
    { name: 'desfibrilador', size: 186, x: '37%', y: '8%', rot: 3 },
    { name: 'bomba', size: 136, x: '67%', y: '18%', rot: 6 },
    { name: 'ventilador', size: 118, x: '23%', y: '52%', rot: -3 },
    { name: 'electrocardiografo', size: 118, x: '52%', y: '55%', rot: 4 },
  ];
  return (
    <div className="min-h-screen bg-bt-bg p-4 lg:flex lg:gap-4">
      <section className="bt-hero-gradient relative hidden overflow-hidden rounded-[28px] text-white lg:flex lg:w-[52%] lg:flex-col">
        <p className="px-12 pt-12 text-xl font-extrabold tracking-[-0.02em]">BiomedicTrack</p>
        <div className="relative flex-1">
          {tiles.map((t) => (
            <div
              key={t.name}
              className="absolute flex items-center justify-center rounded-[30px] border border-white/35 bg-white/[0.16]"
              style={{
                left: t.x,
                top: t.y,
                width: t.size,
                height: t.size,
                transform: `rotate(${t.rot}deg)`,
              }}
            >
              <ArtByName name={t.name} size={t.size * 0.74} />
            </div>
          ))}
        </div>
        <div className="px-12 pb-12">
          <h2 className="max-w-[460px] text-[34px] leading-[42px] font-extrabold tracking-[-0.03em]">
            Que ningún equipo crítico llegue vencido a su mantenimiento.
          </h2>
          <p className="mt-3 max-w-[500px] text-[15px] font-medium text-white/90">
            Inventario, hojas de vida, alertas y bitácora del Hospital E.S.E Juan Pablo II en un solo lugar.
          </p>
        </div>
      </section>
      <section className="flex min-h-[calc(100vh-2rem)] flex-1 items-center justify-center px-2 py-10">
        <div className="w-full max-w-[400px]">
          <p className="mb-8 text-xl font-extrabold tracking-[-0.02em] text-bt-ink lg:hidden">BiomedicTrack</p>
          {children}
        </div>
      </section>
    </div>
  );
}

export function AuthTitle({ title, subtitle }: { title: string; subtitle?: ReactNode }) {
  return (
    <div className="mb-6">
      <h1 className="text-[32px] leading-[40px] font-extrabold tracking-[-0.03em] text-bt-ink">{title}</h1>
      {subtitle && <p className="mt-1 text-[15px] text-bt-text2">{subtitle}</p>}
    </div>
  );
}

export function IconInput({
  icon,
  trailing,
  ...props
}: React.InputHTMLAttributes<HTMLInputElement> & { icon: ReactNode; trailing?: ReactNode }) {
  return (
    <div className="relative flex items-center">
      <span className="pointer-events-none absolute left-3.5 text-bt-text2">{icon}</span>
      <input
        {...props}
        className="h-12 w-full rounded-[14px] border border-bt-line bg-white pl-11 pr-11 text-[15px] text-bt-ink placeholder:text-bt-text3 outline-none transition focus:border-bt-tint focus:ring-2 focus:ring-bt-tint/25"
      />
      {trailing && <span className="absolute right-3">{trailing}</span>}
    </div>
  );
}
