import { useState } from 'react';
import { Link, useNavigate } from 'react-router';
import { Mail, Lock, AlertCircle, ShieldCheck, Eye, EyeOff } from 'lucide-react';
import { useAuth } from '../contexts/AuthContext';
import { toast } from 'sonner';
import { AuthLayout, AuthTitle, IconInput } from '../components/bt/AuthLayout';
import { PrimaryButton } from '../components/bt/ui';

export default function Login() {
  const navigate = useNavigate();
  const { login, verifyTwoFactor } = useAuth();
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [code, setCode] = useState('');
  const [awaitingCode, setAwaitingCode] = useState(false);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState('');
  const [showPassword, setShowPassword] = useState(false);

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setError('');
    setLoading(true);

    try {
      const success = await login(email, password);
      if (success) {
        setAwaitingCode(true);
        toast.success('Codigo de verificacion enviado a tu correo');
      } else {
        setError('Credenciales incorrectas. Por favor, verifica tu email y contraseña.');
      }
    } catch {
      setError('Error al iniciar sesion. Intenta nuevamente.');
    } finally {
      setLoading(false);
    }
  };

  const handleVerifyCode = async (e: React.FormEvent) => {
    e.preventDefault();
    setError('');
    setLoading(true);

    try {
      const success = await verifyTwoFactor(email, code);
      if (success) {
        toast.success('Bienvenido a BiomedicTrack');
        navigate('/dashboard');
      } else {
        setError('Codigo incorrecto o expirado.');
      }
    } catch {
      setError('Error al verificar el codigo. Intenta nuevamente.');
    } finally {
      setLoading(false);
    }
  };

  return (
    <AuthLayout>
      <AuthTitle
        title={awaitingCode ? 'Revisa tu correo' : 'Inicia sesión'}
        subtitle={
          awaitingCode ? (
            <>
              Ingresa el codigo enviado a <strong className="text-bt-ink">{email}</strong>
            </>
          ) : (
            'Con tu correo institucional del hospital.'
          )
        }
      />

      {error && (
        <div className="mb-4 flex items-start gap-3 rounded-[14px] bg-bt-urgent-soft p-3.5">
          <AlertCircle className="mt-0.5 h-5 w-5 shrink-0 text-bt-urgent" />
          <p className="text-sm text-bt-urgent">{error}</p>
        </div>
      )}

      {!awaitingCode ? (
        <form onSubmit={handleSubmit} className="space-y-4">
          <div>
            <label htmlFor="email" className="mb-1.5 block text-[13px] font-semibold text-bt-ink">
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

          <div>
            <label htmlFor="password" className="mb-1.5 block text-[13px] font-semibold text-bt-ink">
              Contraseña
            </label>
            <IconInput
              id="password"
              type={showPassword ? 'text' : 'password'}
              value={password}
              onChange={(e) => setPassword(e.target.value)}
              placeholder="********"
              required
              icon={<Lock className="h-[18px] w-[18px]" />}
              trailing={
                <button
                  type="button"
                  onClick={() => setShowPassword(!showPassword)}
                  aria-label={showPassword ? 'Ocultar contraseña' : 'Mostrar contraseña'}
                  className="flex h-8 w-8 items-center justify-center text-bt-text2 hover:text-bt-ink"
                >
                  {showPassword ? <EyeOff className="h-[18px] w-[18px]" /> : <Eye className="h-[18px] w-[18px]" />}
                </button>
              }
            />
          </div>

          <div className="flex items-center justify-between">
            <label className="flex cursor-pointer items-center gap-2">
              <input type="checkbox" className="h-[18px] w-[18px] rounded accent-[#0B9C96]" />
              <span className="text-sm text-bt-text2">Recordarme</span>
            </label>
            <Link to="/recuperar-contraseña" className="text-sm font-semibold text-bt-tint-text hover:underline">
              ¿Olvidaste tu contraseña?
            </Link>
          </div>

          <PrimaryButton type="submit" disabled={loading} className="h-12 w-full">
            {loading ? (
              <>
                <div className="h-5 w-5 animate-spin rounded-full border-2 border-white border-t-transparent" />
                Enviando codigo...
              </>
            ) : (
              'Continuar'
            )}
          </PrimaryButton>

          <div className="flex items-start gap-3 rounded-[14px] bg-bt-card p-3.5 bt-shadow">
            <ShieldCheck className="mt-0.5 h-5 w-5 shrink-0 text-bt-tint" />
            <p className="text-[13px] leading-5 text-bt-text2">
              Después te pediremos un código de 6 dígitos enviado a tu correo.
            </p>
          </div>
        </form>
      ) : (
        <form onSubmit={handleVerifyCode} className="space-y-4">
          <div>
            <label htmlFor="code" className="mb-1.5 block text-[13px] font-semibold text-bt-ink">
              Codigo de 6 digitos
            </label>
            <IconInput
              id="code"
              type="text"
              inputMode="numeric"
              maxLength={6}
              value={code}
              onChange={(e) => setCode(e.target.value.replace(/\D/g, '').slice(0, 6))}
              placeholder="000000"
              required
              icon={<ShieldCheck className="h-[18px] w-[18px]" />}
              style={{ letterSpacing: '0.5em', fontWeight: 700 }}
            />
          </div>

          <PrimaryButton type="submit" disabled={loading || code.length !== 6} className="h-12 w-full">
            {loading ? (
              <>
                <div className="h-5 w-5 animate-spin rounded-full border-2 border-white border-t-transparent" />
                Verificando...
              </>
            ) : (
              'Verificar codigo'
            )}
          </PrimaryButton>

          <button
            type="button"
            onClick={() => {
              setAwaitingCode(false);
              setCode('');
              setError('');
            }}
            className="w-full rounded-[14px] py-2.5 text-sm font-semibold text-bt-text2 hover:text-bt-ink"
          >
            Cambiar correo o contraseña
          </button>
        </form>
      )}

      <p className="mt-6 text-center text-[13px] text-bt-text2">
        ¿Eres administrador?{' '}
        <Link to="/registro" className="font-semibold text-bt-tint-text hover:underline">
          Registra tu cuenta
        </Link>
      </p>
    </AuthLayout>
  );
}
