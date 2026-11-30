import { useState } from 'react';
import { Link, useNavigate } from 'react-router';
import { Mail, Lock, User, Phone, AlertCircle } from 'lucide-react';
import { useAuth } from '../contexts/AuthContext';
import { toast } from 'sonner';
import { AuthLayout, AuthTitle, IconInput } from '../components/bt/AuthLayout';
import { PrimaryButton, inputCls } from '../components/bt/ui';

export default function Registro() {
  const navigate = useNavigate();
  const { register } = useAuth();
  const [formData, setFormData] = useState({
    nombre: '',
    apellido: '',
    email: '',
    telefono: '',
    password: '',
    confirmPassword: '',
  });
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState('');

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setError('');

    // Validaciones
    if (formData.password !== formData.confirmPassword) {
      setError('Las contraseñas no coinciden');
      return;
    }

    if (formData.password.length < 6) {
      setError('La contraseña debe tener al menos 6 caracteres');
      return;
    }

    setLoading(true);

    try {
      const success = await register({
        nombre: formData.nombre,
        apellido: formData.apellido,
        email: formData.email,
        telefono: formData.telefono,
        role: 'gerencia',
        password: formData.password,
      });

      if (success) {
        toast.success('Cuenta creada exitosamente');
        navigate('/');
      } else {
        setError('Error al crear la cuenta. Intenta nuevamente.');
      }
    } catch (err) {
      setError('Error al registrar usuario. Intenta nuevamente.');
    } finally {
      setLoading(false);
    }
  };

  const handleChange = (e: React.ChangeEvent<HTMLInputElement>) => {
    setFormData({
      ...formData,
      [e.target.name]: e.target.value,
    });
  };

  const label = 'mb-1.5 block text-[13px] font-semibold text-bt-ink';
  const icon = 'h-[18px] w-[18px]';

  return (
    <AuthLayout>
      <AuthTitle title="Crear cuenta" subtitle="Registro para Gerencia" />

      {error && (
        <div className="mb-4 flex items-start gap-3 rounded-[14px] bg-bt-urgent-soft p-3.5">
          <AlertCircle className="mt-0.5 h-5 w-5 shrink-0 text-bt-urgent" />
          <p className="text-sm text-bt-urgent">{error}</p>
        </div>
      )}

      <form onSubmit={handleSubmit} className="space-y-4">
        <div className="grid grid-cols-2 gap-3">
          <div>
            <label htmlFor="nombre" className={label}>
              Nombre
            </label>
            <IconInput
              id="nombre"
              name="nombre"
              type="text"
              value={formData.nombre}
              onChange={handleChange}
              placeholder="Juan"
              required
              icon={<User className={icon} />}
            />
          </div>
          <div>
            <label htmlFor="apellido" className={label}>
              Apellido
            </label>
            <input
              id="apellido"
              name="apellido"
              type="text"
              value={formData.apellido}
              onChange={handleChange}
              className={`${inputCls} h-12 rounded-[14px]`}
              placeholder="Pérez"
              required
            />
          </div>
        </div>

        <div>
          <label htmlFor="email" className={label}>
            Correo Electrónico
          </label>
          <IconInput
            id="email"
            name="email"
            type="email"
            value={formData.email}
            onChange={handleChange}
            placeholder="tu@hospital.com"
            required
            icon={<Mail className={icon} />}
          />
        </div>

        <div>
          <label htmlFor="telefono" className={label}>
            Teléfono
          </label>
          <IconInput
            id="telefono"
            name="telefono"
            type="tel"
            value={formData.telefono}
            onChange={handleChange}
            placeholder="+57 310 123 4567"
            icon={<Phone className={icon} />}
          />
        </div>

        <div>
          <label htmlFor="password" className={label}>
            Contraseña
          </label>
          <IconInput
            id="password"
            name="password"
            type="password"
            value={formData.password}
            onChange={handleChange}
            placeholder="••••••••"
            required
            icon={<Lock className={icon} />}
          />
        </div>

        <div>
          <label htmlFor="confirmPassword" className={label}>
            Confirmar Contraseña
          </label>
          <IconInput
            id="confirmPassword"
            name="confirmPassword"
            type="password"
            value={formData.confirmPassword}
            onChange={handleChange}
            placeholder="••••••••"
            required
            icon={<Lock className={icon} />}
          />
        </div>

        <PrimaryButton type="submit" disabled={loading} className="h-12 w-full">
          {loading ? (
            <>
              <div className="h-5 w-5 animate-spin rounded-full border-2 border-white border-t-transparent" />
              Registrando...
            </>
          ) : (
            'Crear Cuenta'
          )}
        </PrimaryButton>
      </form>

      <p className="mt-6 text-center text-[13px] text-bt-text2">
        ¿Ya tienes una cuenta?{' '}
        <Link to="/" className="font-semibold text-bt-tint-text hover:underline">
          Iniciar Sesión
        </Link>
      </p>
    </AuthLayout>
  );
}
