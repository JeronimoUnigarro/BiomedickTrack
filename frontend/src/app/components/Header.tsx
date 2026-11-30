import { Bell, Menu, X } from 'lucide-react';
import { useState } from 'react';
import { useNavigate } from 'react-router';
import { Alerta } from '../types';
import { cx } from './bt/ui';

interface HeaderProps {
  onToggleSidebar: () => void;
  isSidebarOpen: boolean;
  alertas: Alerta[];
}

export function Header({ onToggleSidebar, isSidebarOpen, alertas }: HeaderProps) {
  const navigate = useNavigate();
  const [showNotifications, setShowNotifications] = useState(false);
  const alertasNoLeidas = alertas.filter(a => !a.leida);

  return (
    <header className="relative z-30 flex h-14 items-center justify-between">
      <button
        onClick={onToggleSidebar}
        className="flex h-10 w-10 items-center justify-center rounded-xl bg-bt-card bt-shadow lg:invisible"
        aria-label="Toggle menu"
      >
        {isSidebarOpen ? <X className="h-5 w-5" /> : <Menu className="h-5 w-5" />}
      </button>

      <div className="relative">
        <button
          onClick={() => setShowNotifications(!showNotifications)}
          aria-label={`Notificaciones${alertasNoLeidas.length > 0 ? `, ${alertasNoLeidas.length} sin leer` : ''}`}
          aria-expanded={showNotifications}
          aria-haspopup="dialog"
          className="relative flex h-11 w-11 items-center justify-center rounded-[14px] bg-bt-card text-bt-ink bt-shadow hover:bg-white/70"
        >
          <Bell className="h-5 w-5" />
          {alertasNoLeidas.length > 0 && (
            <span className="absolute right-2.5 top-2.5 h-2 w-2 rounded-full bg-bt-urgent ring-2 ring-white" />
          )}
        </button>

        {showNotifications && (
          <>
            <div className="fixed inset-0 z-40" onClick={() => setShowNotifications(false)} />
            <div className="absolute right-0 z-50 mt-2 w-[360px] overflow-hidden rounded-[20px] bg-bt-card shadow-2xl">
              <div className="flex items-center justify-between px-5 py-4">
                <h3 className="text-base font-bold text-bt-ink">Notificaciones</h3>
                <span className="text-[13px] text-bt-text2">{alertasNoLeidas.length} sin leer</span>
              </div>
              <div className="max-h-96 overflow-y-auto">
                {alertas.slice(0, 5).map((alerta) => (
                  <div
                    key={alerta.id}
                    className={cx(
                      'flex gap-3 border-t border-bt-line px-5 py-3.5',
                      !alerta.leida && 'bg-bt-tint-soft/40',
                    )}
                  >
                    <span
                      className={cx(
                        'mt-1.5 h-2 w-2 shrink-0 rounded-full',
                        alerta.prioridad === 'alta'
                          ? 'bg-bt-urgent'
                          : alerta.prioridad === 'media'
                          ? 'bg-[#E5A400]'
                          : 'bg-bt-info',
                      )}
                    />
                    <div className="min-w-0">
                      <p className="text-sm font-semibold text-bt-ink">{alerta.equipoNombre}</p>
                      <p className="text-[13px] text-bt-text2">{alerta.mensaje}</p>
                      <p className="mt-0.5 text-xs text-bt-text3">{alerta.fecha.toLocaleDateString('es-CO')}</p>
                    </div>
                  </div>
                ))}
                {alertas.length === 0 && (
                  <p className="border-t border-bt-line px-5 py-6 text-center text-sm text-bt-text2">
                    No hay notificaciones
                  </p>
                )}
              </div>
              <button
                onClick={() => {
                  setShowNotifications(false);
                  navigate('/alertas');
                }}
                className="w-full border-t border-bt-line py-3 text-sm font-semibold text-bt-tint-text hover:bg-bt-bg"
              >
                Ver todas las alertas
              </button>
            </div>
          </>
        )}
      </div>
    </header>
  );
}
