import { ReactNode, useEffect, useState } from 'react';
import { ChevronDown } from 'lucide-react';
import { SecondaryButton } from './ui';

/** Cantidad de registros que se muestran al inicio y que se suman con cada "Ver más". */
export const VER_MAS_PASO = 25;

/**
 * Muestra los primeros VER_MAS_PASO elementos y permite ir sumando.
 * La busqueda y los filtros se aplican antes, sobre la lista completa; cuando cambia
 * `resetKey` (p. ej. el texto buscado o el filtro) se vuelve a mostrar solo el primer bloque.
 */
export function useVerMas<T>(items: T[], resetKey: string = '') {
  const [limite, setLimite] = useState(VER_MAS_PASO);

  useEffect(() => {
    setLimite(VER_MAS_PASO);
  }, [resetKey]);

  return {
    visibles: items.slice(0, limite),
    mostrados: Math.min(limite, items.length),
    total: items.length,
    verMas: () => setLimite((actual) => actual + VER_MAS_PASO),
  };
}

export function VerMasButton({
  mostrados,
  total,
  onClick,
  className,
}: {
  mostrados: number;
  total: number;
  onClick: () => void;
  className?: string;
}) {
  if (mostrados >= total) return null;
  return (
    <div className={className ?? 'flex justify-center border-t border-bt-line px-5 py-4'}>
      <SecondaryButton onClick={onClick} icon={<ChevronDown className="h-4 w-4" />}>
        Ver más ({mostrados} de {total})
      </SecondaryButton>
    </div>
  );
}

/** Variante para listas dentro de un .map() (donde no se puede llamar el hook directamente). */
export function ConVerMas<T>({
  items,
  resetKey,
  children,
  buttonClassName,
}: {
  items: T[];
  resetKey?: string;
  children: (visibles: T[]) => ReactNode;
  buttonClassName?: string;
}) {
  const { visibles, mostrados, total, verMas } = useVerMas(items, resetKey);
  return (
    <>
      {children(visibles)}
      <VerMasButton mostrados={mostrados} total={total} onClick={verMas} className={buttonClassName} />
    </>
  );
}
