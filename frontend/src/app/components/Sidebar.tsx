import { Link, useLocation, useNavigate } from 'react-router';
import {
  Home,
  Package,
  Wrench,
  Users,
  Bell,
  LayoutGrid,
  FileText,
  QrCode,
  LogOut,
  History,
} from 'lucide-react';
import { useAuth } from '../contexts/AuthContext';
import { Avatar, cx } from './bt/ui';

interface SidebarProps {
  isOpen: boolean;
  unread: number;
  onNavigate?: () => void;
}

export function Sidebar({ isOpen, unread, onNavigate }: SidebarProps) {
  const location = useLocation();
  const navigate = useNavigate();
  const { user, logout } = useAuth();

  const handleLogout = () => {
    logout();
    navigate('/', { replace: true });
  };

  const menuItems = [
    { icon: Home, label: 'Inicio', path: '/dashboard' },
    { icon: Package, label: 'Equipos', path: '/equipos' },
    { icon: QrCode, label: 'Escanear QR', path: '/scanner' },
    { icon: Wrench, label: 'Mantenimientos', path: '/mantenimientos' },
    { icon: Bell, label: 'Alertas', path: '/alertas', badge: unread },
    { icon: LayoutGrid, label: 'Criticidad', path: '/criticidad' },
    { icon: History, label: 'Bitácora', path: '/bitacora' },
    { icon: FileText, label: 'Reportes', path: '/reportes' },
  ];

  const isActive = (path: string) =>
    location.pathname === path || (path !== '/dashboard' && location.pathname.startsWith(`${path}/`));

  const item = (it: { icon: typeof Home; label: string; path: string; badge?: number }) => {
    const Icon = it.icon;
    const active = isActive(it.path);
    return (
      <li key={it.path}>
        <Link
          to={it.path}
          onClick={onNavigate}
          className={cx(
            'flex h-11 items-center gap-3 rounded-[14px] px-3 text-[15px] transition-colors',
            active
              ? 'bg-bt-card font-semibold text-bt-tint-text bt-shadow'
              : 'font-medium text-bt-ink/85 hover:bg-white/60 hover:text-bt-ink',
          )}
        >
          <Icon className="h-5 w-5 shrink-0" strokeWidth={active ? 2.2 : 1.8} />
          <span className="flex-1">{it.label}</span>
          {!!it.badge && it.badge > 0 && (
            <span className="flex h-5 min-w-5 items-center justify-center rounded-full bg-bt-urgent px-1.5 text-[11px] font-bold text-white tabular">
              {it.badge > 99 ? '99+' : it.badge}
            </span>
          )}
        </Link>
      </li>
    );
  };

  return (
    <aside
      className={cx(
        'fixed left-0 top-0 z-40 flex h-full w-[250px] flex-col bg-bt-bg px-3.5 py-6 transition-transform duration-300',
        isOpen ? 'translate-x-0' : '-translate-x-full lg:translate-x-0',
      )}
    >
      <div className="px-3 pb-6">
        <p className="text-[19px] font-extrabold tracking-[-0.02em] text-bt-ink">BiomedicTrack</p>
        <p className="text-[12.5px] text-bt-text2">Hospital E.S.E Juan Pablo II</p>
      </div>

      <nav className="flex-1 overflow-y-auto">
        <ul className="space-y-1">{menuItems.map(item)}</ul>
        {user?.role === 'gerencia' && (
          <>
            <p className="mt-6 mb-2 px-3 text-[12.5px] font-semibold text-bt-text2">Administración</p>
            <ul className="space-y-1">{item({ icon: Users, label: 'Usuarios', path: '/usuarios' })}</ul>
          </>
        )}
      </nav>

      <div className="mt-4 flex items-center gap-3 rounded-[16px] bg-bt-card p-3 bt-shadow">
        <Avatar text={`${user?.nombre.charAt(0) ?? ''}${user?.apellido.charAt(0) ?? ''}`} size={38} />
        <div className="min-w-0 flex-1">
          <p className="truncate text-sm font-semibold text-bt-ink">
            {user?.nombre} {user?.apellido}
          </p>
          <p className="truncate text-[12.5px] text-bt-text2">
            {user?.role === 'gerencia' ? 'Gerencia' : 'Ingeniero biomédico'}
          </p>
        </div>
        <button
          onClick={handleLogout}
          title="Cerrar Sesión"
          aria-label="Cerrar Sesión"
          className="flex h-9 w-9 items-center justify-center rounded-xl text-bt-text2 hover:bg-bt-urgent-soft hover:text-bt-urgent"
        >
          <LogOut className="h-[18px] w-[18px]" />
        </button>
      </div>
    </aside>
  );
}
