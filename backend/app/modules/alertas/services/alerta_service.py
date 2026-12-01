from __future__ import annotations

from collections import defaultdict
from datetime import date, datetime
from sqlalchemy import select
from sqlalchemy.orm import Session, joinedload

from app.core.email import EmailService
from app.modules.alertas.models.alerta import Alerta
from app.modules.alertas.schemas.alerta_schema import alerta_to_read
from app.modules.equipos.models.equipo import Equipo
from app.modules.equipos.services.maintenance_policy import next_maintenance_date
from app.modules.usuarios.models.usuario import Usuario
from app.shared.enums import CriticidadEquipo, EstadoEquipo, PrioridadAlerta, TipoAlerta
from app.shared.exceptions import not_found


class AlertaService:
    def __init__(self, db: Session):
        self.db = db

    def list(self):
        self.sync_all()
        self.db.commit()
        alertas = self.db.scalars(
            select(Alerta).options(joinedload(Alerta.equipo)).order_by(Alerta.fecha.desc())
        ).all()
        return [alerta_to_read(alerta) for alerta in alertas]

    def mark_read(self, alerta_id: str):
        alerta = self.db.get(Alerta, alerta_id)
        if not alerta:
            raise not_found("Alerta")
        alerta.leida = True
        self.db.commit()
        self.db.refresh(alerta)
        return alerta_to_read(alerta)

    def mark_all_read(self):
        self.db.query(Alerta).update({"leida": True})
        self.db.commit()
        return {"updated": True}

    def sync_equipo_alertas(self, equipo: Equipo, existentes: list[Alerta] | None = None):
        """Sincroniza las alertas de un equipo.

        `existentes` (opcional) son las alertas ya cargadas de ese equipo; sync_all las pasa
        precargadas para no consultar la base por cada equipo.
        """
        base_date = equipo.ultimo_mantenimiento or equipo.fecha_adquisicion
        expected_next = next_maintenance_date(base_date, equipo.criticidad)
        if equipo.proximo_mantenimiento != expected_next:
            equipo.proximo_mantenimiento = expected_next

        if equipo.estado == EstadoEquipo.inactivo:
            self._create_if_missing(
                equipo,
                TipoAlerta.equipo_inactivo,
                "Equipo inactivo - Requiere revision operacional",
                PrioridadAlerta.alta,
                existentes=existentes,
            )
        if equipo.criticidad == CriticidadEquipo.alta:
            self._create_if_missing(
                equipo,
                TipoAlerta.equipo_critico,
                "Equipo critico - Verificar disponibilidad y mantenimiento",
                PrioridadAlerta.media,
                existentes=existentes,
            )
        if equipo.proximo_mantenimiento:
            today = date.today()
            days_left = (equipo.proximo_mantenimiento - today).days

            if days_left <= 0 and equipo.estado != EstadoEquipo.mantenimiento:
                equipo.estado = EstadoEquipo.mantenimiento

            if days_left < 0:
                self._create_if_missing(
                    equipo,
                    TipoAlerta.mantenimiento_vencido,
                    f"Mantenimiento vencido ({equipo.proximo_mantenimiento.isoformat()})",
                    PrioridadAlerta.alta,
                    maintenance_date=equipo.proximo_mantenimiento,
                    existentes=existentes,
                )
            elif days_left <= 10:
                self._create_if_missing(
                    equipo,
                    TipoAlerta.mantenimiento_proximo,
                    f"Mantenimiento preventivo proximo ({equipo.proximo_mantenimiento.isoformat()})",
                    self._maintenance_priority(equipo),
                    maintenance_date=equipo.proximo_mantenimiento,
                    existentes=existentes,
                )
            else:
                self._resolve_maintenance_alerts(equipo, existentes)

    def sync_all(self):
        # Precarga equipos y alertas en 2 consultas en lugar de varias por equipo.
        equipos = self.db.scalars(select(Equipo)).all()
        alertas_por_equipo: dict[str, list[Alerta]] = defaultdict(list)
        for alerta in self.db.scalars(select(Alerta)).all():
            alertas_por_equipo[alerta.equipo_id].append(alerta)
        self._usuarios_activos = None
        for equipo in equipos:
            self.sync_equipo_alertas(equipo, alertas_por_equipo[equipo.id])

    def _create_if_missing(
        self,
        equipo: Equipo,
        tipo: TipoAlerta,
        mensaje: str,
        prioridad: PrioridadAlerta,
        maintenance_date: date | None = None,
        existentes: list[Alerta] | None = None,
    ):
        if existentes is not None:
            exists = next(
                (
                    a
                    for a in existentes
                    if a.tipo == tipo
                    and (maintenance_date is None or maintenance_date.isoformat() in a.mensaje)
                ),
                None,
            )
        else:
            exists_query = select(Alerta).where(
                Alerta.equipo_id == equipo.id,
                Alerta.tipo == tipo,
            )
            if maintenance_date is not None:
                exists_query = exists_query.where(Alerta.mensaje.contains(maintenance_date.isoformat()))
            exists = self.db.scalar(exists_query)
        if exists:
            self._refresh_existing_alert(exists, mensaje, prioridad)
            return
        alerta = Alerta(
            equipo_id=equipo.id,
            tipo=tipo,
            mensaje=mensaje,
            prioridad=prioridad,
            fecha=datetime.utcnow(),
        )
        self.db.add(alerta)
        if existentes is not None:
            existentes.append(alerta)
        self._notify_if_maintenance_alert(equipo, tipo, prioridad)

    def _refresh_existing_alert(self, alerta: Alerta, mensaje: str, prioridad: PrioridadAlerta):
        changed = False
        if alerta.mensaje != mensaje:
            alerta.mensaje = mensaje
            changed = True
        if alerta.prioridad != prioridad:
            alerta.prioridad = prioridad
            changed = True
        if changed:
            alerta.fecha = datetime.utcnow()

    def _resolve_maintenance_alerts(self, equipo: Equipo, existentes: list[Alerta] | None = None):
        tipos = {TipoAlerta.mantenimiento_proximo, TipoAlerta.mantenimiento_vencido}
        if existentes is not None:
            for alerta in existentes:
                if alerta.tipo in tipos and not alerta.leida:
                    alerta.leida = True
            return
        self.db.query(Alerta).filter(
            Alerta.equipo_id == equipo.id,
            Alerta.tipo.in_(
                [TipoAlerta.mantenimiento_proximo, TipoAlerta.mantenimiento_vencido]
            ),
            Alerta.leida.is_(False),
        ).update({"leida": True}, synchronize_session=False)

    def _maintenance_priority(self, equipo: Equipo) -> PrioridadAlerta:
        if equipo.criticidad == CriticidadEquipo.alta:
            return PrioridadAlerta.alta
        if equipo.criticidad == CriticidadEquipo.media:
            return PrioridadAlerta.media
        return PrioridadAlerta.baja

    def _notify_if_maintenance_alert(
        self,
        equipo: Equipo,
        tipo: TipoAlerta,
        prioridad: PrioridadAlerta,
    ):
        if tipo not in {TipoAlerta.mantenimiento_proximo, TipoAlerta.mantenimiento_vencido}:
            return

        usuarios = getattr(self, "_usuarios_activos", None)
        if usuarios is None:
            usuarios = self.db.scalars(
                select(Usuario).where(Usuario.is_active.is_(True))
            ).all()
            self._usuarios_activos = usuarios
        recipients = [usuario.email for usuario in usuarios if usuario.email]
        if not recipients:
            return

        email_service = EmailService()
        for email in recipients:
            try:
                email_service.send_maintenance_alert(
                    email,
                    equipo.nombre,
                    equipo.proximo_mantenimiento.isoformat(),
                    prioridad.value,
                )
            except Exception as exc:
                print(f"[BiomedicTrack] No se pudo enviar alerta a {email}: {exc}")
