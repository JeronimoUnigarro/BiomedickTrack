import { useEffect, useState } from 'react';
import { useNavigate, Link, useParams } from 'react-router';
import { ChevronRight, Save } from 'lucide-react';
import { toast } from 'sonner';
import { EstadoEquipo, CriticidadEquipo } from '../types';
import { api } from '../services/api';
import { toInputDate } from '../services/api-client';
import { useAuth } from '../contexts/AuthContext';
import { Card, PageHeader, PrimaryButton, inputCls, textareaCls } from '../components/bt/ui';

export default function NuevoEquipo() {
  const { user } = useAuth();
  const navigate = useNavigate();
  const { id } = useParams();
  const isEditing = Boolean(id);
  const [formData, setFormData] = useState({
    nombre: '',
    marca: '',
    modelo: '',
    serie: '',
    fabricante: '',
    paisOrigen: '',
    añoFabricacion: new Date().getFullYear(),
    fechaAdquisicion: '',
    costoAdquisicion: '',
    proveedor: '',
    ubicacion: '',
    area: '',
    responsable: '',
    estado: 'activo' as EstadoEquipo,
    criticidad: 'media' as CriticidadEquipo,
    voltaje: '',
    frecuencia: '',
    potencia: '',
    dimensiones: '',
    peso: '',
    otros: '',
    observaciones: '',
  });
  const [saving, setSaving] = useState(false);

  useEffect(() => {
    if (!id) return;

    api.getEquipo(id)
      .then((equipo) => {
        setFormData({
          nombre: equipo.nombre,
          marca: equipo.marca,
          modelo: equipo.modelo,
          serie: equipo.serie,
          fabricante: equipo.fabricante,
          paisOrigen: equipo.paisOrigen,
          añoFabricacion: equipo.añoFabricacion,
          fechaAdquisicion: toInputDate(equipo.fechaAdquisicion),
          costoAdquisicion: String(equipo.costoAdquisicion),
          proveedor: equipo.proveedor,
          ubicacion: equipo.ubicacion,
          area: equipo.area,
          responsable: equipo.responsable,
          estado: equipo.estado,
          criticidad: equipo.criticidad,
          voltaje: equipo.especificaciones.voltaje ?? '',
          frecuencia: equipo.especificaciones.frecuencia ?? '',
          potencia: equipo.especificaciones.potencia ?? '',
          dimensiones: equipo.especificaciones.dimensiones ?? '',
          peso: equipo.especificaciones.peso ?? '',
          otros: equipo.especificaciones.otros ?? '',
          observaciones: equipo.observaciones ?? '',
        });
      })
      .catch((error) => toast.error(error.message));
  }, [id]);

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setSaving(true);

    try {
      if (id) {
        await api.updateEquipo(id, formData);
        toast.success('Equipo actualizado exitosamente');
      } else {
        await api.createEquipo(formData);
        toast.success('Equipo registrado exitosamente');
      }
      navigate('/equipos');
    } catch (error) {
      toast.error(error instanceof Error ? error.message : 'No se pudo guardar el equipo');
    } finally {
      setSaving(false);
    }
  };

  const handleChange = (e: React.ChangeEvent<HTMLInputElement | HTMLSelectElement | HTMLTextAreaElement>) => {
    setFormData({
      ...formData,
      [e.target.name]: e.target.value,
    });
  };

  if (user?.role !== 'ingeniero') {
    return (
      <div className="py-16 text-center">
        <h2 className="mb-2 text-2xl font-bold text-bt-ink">Acceso Restringido</h2>
        <p className="mb-4 text-bt-text2">Gerencia solo puede consultar equipos. El CRUD corresponde al ingeniero biomédico.</p>
        <Link to="/equipos" className="font-semibold text-bt-tint-text hover:underline">
          Volver a equipos
        </Link>
      </div>
    );
  }

  type F = {
    name: keyof typeof formData;
    label: string;
    type?: string;
    required?: boolean;
    placeholder?: string;
    min?: string;
    max?: number;
  };

  const input = (f: F) => (
    <label key={f.name} className="block">
      <span className="mb-1.5 block text-[13px] font-semibold text-bt-ink">
        {f.label}
        {f.required && ' *'}
      </span>
      <input
        type={f.type ?? 'text'}
        name={f.name}
        value={formData[f.name] as string | number}
        onChange={handleChange}
        placeholder={f.placeholder}
        min={f.min}
        max={f.max}
        className={inputCls}
        required={f.required}
      />
    </label>
  );

  const section = (title: string, children: React.ReactNode) => (
    <Card>
      <h3 className="mb-4 text-[17px] font-bold text-bt-ink">{title}</h3>
      {children}
    </Card>
  );

  return (
    <div>
      <nav className="mb-4 flex items-center gap-2 text-sm">
        <Link to="/equipos" className="font-semibold text-bt-tint-text hover:underline">
          Equipos
        </Link>
        <ChevronRight className="h-4 w-4 text-bt-text3" />
        <span className="text-bt-text2">{isEditing ? 'Editar' : 'Nuevo'}</span>
      </nav>

      <PageHeader
        title={isEditing ? 'Editar Equipo' : 'Registrar Nuevo Equipo'}
        subtitle="Completa la información del equipo biomédico"
      />

      <form onSubmit={handleSubmit} className="space-y-5">
        <div className="grid grid-cols-1 gap-5 xl:grid-cols-2">
          {section(
            'Información Básica',
            <div className="grid grid-cols-1 gap-4 md:grid-cols-2">
              {input({ name: 'nombre', label: 'Nombre del Equipo', required: true })}
              {input({ name: 'marca', label: 'Marca', required: true })}
              {input({ name: 'modelo', label: 'Modelo', required: true })}
              {input({ name: 'serie', label: 'Número de Serie', required: true })}
            </div>,
          )}

          {section(
            'Información del Fabricante',
            <div className="grid grid-cols-1 gap-4 md:grid-cols-2">
              {input({ name: 'fabricante', label: 'Fabricante', required: true })}
              {input({ name: 'paisOrigen', label: 'País de Origen', required: true })}
              {input({
                name: 'añoFabricacion',
                label: 'Año de Fabricación',
                type: 'number',
                required: true,
                min: '1990',
                max: new Date().getFullYear(),
              })}
            </div>,
          )}

          {section(
            'Información de Adquisición',
            <div className="grid grid-cols-1 gap-4 md:grid-cols-2">
              {input({ name: 'fechaAdquisicion', label: 'Fecha de Adquisición', type: 'date', required: true })}
              {input({ name: 'costoAdquisicion', label: 'Costo de Adquisición (COP)', type: 'number', required: true })}
              {input({ name: 'proveedor', label: 'Proveedor', required: true })}
            </div>,
          )}

          {section(
            'Ubicación y Responsable',
            <div className="grid grid-cols-1 gap-4 md:grid-cols-2">
              {input({ name: 'ubicacion', label: 'Ubicación', required: true, placeholder: 'Ej: UCI - Piso 3' })}
              {input({ name: 'area', label: 'Área', required: true, placeholder: 'Ej: Unidad de Cuidados Intensivos' })}
              {input({ name: 'responsable', label: 'Responsable', required: true, placeholder: 'Ej: Dr. Juan Pérez' })}
            </div>,
          )}

          {section(
            'Estado y Clasificación',
            <div className="grid grid-cols-1 gap-4 md:grid-cols-2">
              <label className="block">
                <span className="mb-1.5 block text-[13px] font-semibold text-bt-ink">Estado *</span>
                <select name="estado" value={formData.estado} onChange={handleChange} className={inputCls} required>
                  <option value="activo">Activo</option>
                  <option value="mantenimiento">En Mantenimiento</option>
                  <option value="inactivo">Inactivo</option>
                </select>
              </label>
              <label className="block">
                <span className="mb-1.5 block text-[13px] font-semibold text-bt-ink">Nivel de Criticidad *</span>
                <select name="criticidad" value={formData.criticidad} onChange={handleChange} className={inputCls} required>
                  <option value="alta">Alta</option>
                  <option value="media">Media</option>
                  <option value="baja">Baja</option>
                </select>
              </label>
            </div>,
          )}

          {section(
            'Especificaciones Técnicas',
            <div className="grid grid-cols-1 gap-4 md:grid-cols-2">
              {input({ name: 'voltaje', label: 'Voltaje', placeholder: 'Ej: 110-240V AC' })}
              {input({ name: 'frecuencia', label: 'Frecuencia', placeholder: 'Ej: 50/60 Hz' })}
              {input({ name: 'potencia', label: 'Potencia', placeholder: 'Ej: 150W' })}
              {input({ name: 'dimensiones', label: 'Dimensiones', placeholder: 'Ej: 35 x 28 x 38 cm' })}
              {input({ name: 'peso', label: 'Peso', placeholder: 'Ej: 12.5 kg' })}
              <label className="block md:col-span-2">
                <span className="mb-1.5 block text-[13px] font-semibold text-bt-ink">Otras Especificaciones</span>
                <textarea
                  name="otros"
                  value={formData.otros}
                  onChange={handleChange}
                  rows={3}
                  className={textareaCls}
                  placeholder="Ingresa especificaciones adicionales..."
                />
              </label>
            </div>,
          )}
        </div>

        {section(
          'Observaciones',
          <textarea
            name="observaciones"
            value={formData.observaciones}
            onChange={handleChange}
            rows={4}
            className={textareaCls}
            placeholder="Ingresa observaciones adicionales sobre el equipo..."
          />,
        )}

        {/* Actions */}
        <div className="flex items-center justify-end gap-3">
          <Link
            to="/equipos"
            className="inline-flex h-11 items-center rounded-[14px] bg-bt-neutral-soft px-5 text-[15px] font-semibold text-bt-ink hover:brightness-95"
          >
            Cancelar
          </Link>
          <PrimaryButton type="submit" disabled={saving} icon={<Save className="h-[18px] w-[18px]" />}>
            {saving ? 'Guardando...' : isEditing ? 'Actualizar Equipo' : 'Registrar Equipo'}
          </PrimaryButton>
        </div>
      </form>
    </div>
  );
}
