import { useState } from 'react';
import { Link, useNavigate, useSearchParams } from 'react-router';
import { Mail, ArrowLeft, CheckCircle, Lock } from 'lucide-react';
import { toast } from 'sonner';
import { api } from '../services/api';
import { AuthLayout, AuthTitle, IconInput } from '../components/bt/AuthLayout';
import { PrimaryButton } from '../components/bt/ui';

export default function RecuperarContraseña() {
  const navigate = useNavigate();
  const [searchParams] = useSearchParams();
  const token = searchParams.get('token') ?? '';
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [confirmPassword, setConfirmPassword] = useState('');
  const [loading, setLoading] = useState(false);
  const [sent, setSent] = useState(false);
  const [resetDone, setResetDone] = useState(false);

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setLoading(true);

    try {
      await api.recover(email);
      setSent(true);
      toast.success('Solicitud de recuperacion enviada');
    } catch (error) {
      toast.error(error instanceof Error ? error.message : 'No se pudo procesar la solicitud');
    } finally {
      setLoading(false);
    }
  };

  const handleResetPassword = async (e: React.FormEvent) => {
    e.preventDefault();

    if (password !== confirmPassword) {
      toast.error('Las contrasenas no coinciden');
      return;
    }

    if (password.length < 6) {
      toast.error('La contrasena debe tener al menos 6 caracteres');
      return;
    }

    setLoading(true);
    try {
      await api.resetPassword(token, password);
      setResetDone(true);
      toast.success('Contrasena actualizada correctamente');
      setTimeout(() => navigate('/'), 1800);
    } catch (error) {
      toast.error(error instanceof Error ? error.message : 'No se pudo actualizar la contrasena');
    } finally {
      setLoading(false);
    }
  };

  const spinner = <div className="h-5 w-5 animate-spin rounded-full border-2 border-white border-t-transparent" />;
  const label = 'mb-1.5 block text-[13px] font-semibold text-bt-ink';

  return (
    <AuthLayout>
      {token && !resetDone ? (
        <>
          <AuthTitle title="Nueva contraseña" subtitle="Ingresa una nueva contraseña para tu cuenta." />
          <form onSubmit={handleResetPassword} className="space-y-4">
            <div>
              <label htmlFor="password" className={label}>
                Nueva Contrasena
              </label>
              <IconInput
                id="password"
                type="password"
                value={password}
                onChange={(e) => setPassword(e.target.value)}
                placeholder="********"
                required
                icon={<Lock className="h-[18px] w-[18px]" />}
              />
            </div>
            <div>
              <label htmlFor="confirmPassword" className={label}>
                Confirmar Contraseña
              </label>
              <IconInput
                id="confirmPassword"
                type="password"
                value={confirmPassword}
                onChange={(e) => setConfirmPassword(e.target.value)}
                placeholder="********"
                required
                icon={<Lock className="h-[18px] w-[18px]" />}
              />
            </div>
            <PrimaryButton type="submit" disabled={loading} className="h-12 w-full">
              {loading ? <>{spinner}Actualizando...</> : 'Actualizar Contraseña'}
            </PrimaryButton>
          </form>
        </>
      ) : resetDone ? (
        <Success title="Contraseña Actualizada">Ya puedes iniciar sesion con tu nueva contraseña.</Success>
      ) : !sent ? (
        <>
          <AuthTitle
            title="Recuperar contraseña"
            subtitle="Ingresa tu correo electronico y procesaremos tu solicitud de recuperacion."
          />
          <form onSubmit={handleSubmit} className="space-y-4">
            <div>
              <label htmlFor="email" className={label}>
                Correo
              </label>
              <IconInput
                id="email"
                type="email"
                value={email}
                onChange={(e) => setEmail(e.target.value)}
                placeholder="tu@email.com"
                required
                icon={<Mail className="h-[18px] w-[18px]" />}
              />
            </div>
            <PrimaryButton type="submit" disabled={loading} className="h-12 w-full">
              {loading ? <>{spinner}Enviando...</> : 'Enviar Instrucciones'}
            </PrimaryButton>
          </form>
        </>
      ) : (
        <Success title="Solicitud Enviada">
          Si el correo existe, se genero una solicitud para <strong className="text-bt-ink">{email}</strong>.
        </Success>
      )}

      <Link
        to="/"
        className="mt-6 flex items-center justify-center gap-2 text-sm font-semibold text-bt-tint-text hover:underline"
      >
        <ArrowLeft className="h-4 w-4" />
        Volver al inicio de sesion
      </Link>
    </AuthLayout>
  );
}

function Success({ title, children }: { title: string; children: React.ReactNode }) {
  return (
    <div className="py-4 text-center">
      <div className="mx-auto mb-5 flex h-20 w-20 items-center justify-center rounded-full bg-bt-ok-soft">
        <CheckCircle className="h-10 w-10 text-bt-ok" />
      </div>
      <h2 className="text-2xl font-extrabold tracking-[-0.02em] text-bt-ink">{title}</h2>
      <p className="mt-2 text-[15px] text-bt-text2">{children}</p>
    </div>
  );
}
