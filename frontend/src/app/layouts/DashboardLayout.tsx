import { useEffect, useState } from 'react';
import { Outlet, useLocation } from 'react-router';
import { Sidebar } from '../components/Sidebar';
import { Header } from '../components/Header';
import { Alerta } from '../types';
import { api } from '../services/api';

export default function DashboardLayout() {
  const [isSidebarOpen, setIsSidebarOpen] = useState(false);
  const [alertas, setAlertas] = useState<Alerta[]>([]);
  const location = useLocation();

  // Mismo dato que usaba el Header; ahora también alimenta el contador del menú.
  useEffect(() => {
    api.getAlertas().then(setAlertas).catch(() => setAlertas([]));
  }, [location.pathname]);

  const unread = alertas.filter((a) => !a.leida).length;

  return (
    <div className="min-h-screen bg-bt-bg">
      <Sidebar isOpen={isSidebarOpen} unread={unread} onNavigate={() => setIsSidebarOpen(false)} />
      {isSidebarOpen && (
        <div className="fixed inset-0 z-30 bg-[#0B1B2B]/30 lg:hidden" onClick={() => setIsSidebarOpen(false)} />
      )}
      <div className="bt-page-glow min-h-screen lg:ml-[250px]">
        <div className="mx-auto max-w-[1280px] px-5 pb-10 sm:px-8">
          <Header
            onToggleSidebar={() => setIsSidebarOpen(!isSidebarOpen)}
            isSidebarOpen={isSidebarOpen}
            alertas={alertas}
          />
          <main>
            <Outlet />
          </main>
        </div>
      </div>
    </div>
  );
}
