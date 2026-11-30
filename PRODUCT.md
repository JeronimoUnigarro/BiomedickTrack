# Product

<!-- impeccable:product-schema 1 -->

## Platform

web

## Users

- **Ingeniero biomédico** (rol `BIOMEDICO`, mostrado como "ingeniero"): registra, edita y elimina equipos y mantenimientos; atiende alertas; escanea códigos QR de los equipos en piso.
- **Gerencia** (rol `GERENCIA`): consulta el mismo estado del parque de equipos y además administra usuarios.
- Ambos roles ven el **mismo dashboard**; la diferencia de permisos vive en la navegación (Gerencia ve "Usuarios") y en las acciones de escritura, no en el contenido del dashboard (confirmado por el usuario).

## Product Purpose

BiomedicTrack es el sistema de gestión de equipos biomédicos del Hospital E.S.E Juan Pablo II: inventario y hoja de vida de cada equipo, mantenimientos preventivos y correctivos, alertas automáticas de mantenimiento, matriz de criticidad, bitácora de auditoría y reportes exportables. El éxito es que ningún equipo crítico llegue a su fecha de mantenimiento sin ser atendido.

## Operating Context

- Uso en computador de escritorio en la oficina biomédica y en móvil/tablet en piso (escáner QR con la cámara).
- Alertas generadas automáticamente cada 24 h según criticidad (alta 2 meses, media 3, baja 6) y notificadas por correo.
- Inicio de sesión con verificación en dos pasos por correo.

## Capabilities and Constraints

- Frontend React 18 + Vite + Tailwind v4; backend FastAPI + MySQL; despliegue en Azure App Service.
- Datos reales disponibles en la API: equipos (estado, criticidad, área, fechas de mantenimiento, costo de adquisición), mantenimientos (tipo, fecha, costo, duración), alertas (tipo, prioridad, leída), bitácora, estadísticas del dashboard.
- **Abierto (asumido, sin confirmar):** se añade una landing pública en `/` y el login pasa a `/login`.

## Brand Commitments

- Nombre del producto: **BiomedicTrack**. Institución: **Hospital E.S.E Juan Pablo II**.
- **No usar logo** del hospital ni crear uno (instrucción del usuario).
- Colores: paleta institucional hospitalaria a proponer; el usuario elige.
- Idioma: español (Colombia).

## Evidence on Hand

- No hay testimonios, clientes, cifras de impacto ni casos de estudio. No inventarlos en la landing.
- No hay fotografías propias del hospital; la landing usará fotografía de stock (instrucción del usuario).

## Product Principles

1. Lo urgente primero: un equipo vencido o crítico debe verse antes que cualquier dato informativo.
2. Solo datos reales: nada de tendencias, porcentajes ni gráficas con valores inventados.
3. Una sola pantalla para todos: mismo dashboard para ambos roles; los permisos se resuelven en acciones y navegación.
4. Trazabilidad: cada cambio sobre un equipo queda en la bitácora.
