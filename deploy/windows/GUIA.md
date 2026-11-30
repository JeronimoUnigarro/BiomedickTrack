# Guía de instalación de BiomedicTrack en el servidor Windows del hospital

Esta guía te lleva desde "me dieron acceso al servidor" hasta "la app funciona desde cualquier computador del hospital".
Todo queda **en una sola carpeta independiente**, `C:\BiomedicTrack`, sin mezclarse con otras cosas del servidor.

```
C:\BiomedicTrack\
├── app\        ← el código (copia del repositorio de GitHub)
│   ├── backend\.env   ← configuración y claves (solo lo leen los administradores)
│   └── deploy\windows\ ← estos scripts
├── config\     ← web.config de IIS y el certificado HTTPS (.cer)
├── logs\       ← registros del backend y de los respaldos
├── backups\    ← respaldo diario de la base de datos (.sql.zip, 30 días)
└── diagnostico.txt
```

Cómo funciona una vez instalado:

```
Navegador / app móvil ──HTTPS──► IIS (puertos 80/443) ──┬─► /      → páginas del frontend (app\frontend\dist)
                                                        └─► /api   → servicio "BiomedicTrackAPI" (127.0.0.1:8000)
                                                                       └─► MySQL (127.0.0.1:3306)
```

Solo los puertos 80 y 443 quedan abiertos a la red. MySQL y el backend solo se pueden usar desde dentro del servidor.

---

## Paso 0. Antes de ir: qué pedirle a TI

- [ ] Un **usuario con permisos de administrador** en el servidor.
- [ ] Que el **Escritorio remoto (RDP)** esté habilitado para ese usuario.
- [ ] La **IP del servidor** (y el dominio, si van a ponerle uno, por ejemplo `biomedictrack.hospital.local`).
- [ ] Si para entrar desde otro computador hace falta **VPN**.
- [ ] Que los puertos **80 y 443** estén libres y permitidos en el firewall de la red interna.
- [ ] (Ideal) Un **certificado HTTPS** del hospital para esa IP o dominio. Si no tienen, el script crea uno propio.
- [ ] Que el servidor tenga **salida a internet** durante la instalación (para descargar Python, Node, etc.).

Ten a mano también la **contraseña de aplicación de Gmail** de `biomedictrack@gmail.com`. Te recomiendo crear una **nueva** en
https://myaccount.google.com/apppasswords para el servidor y borrar la que usaste en las pruebas.

---

## Paso 1. Entrar al servidor

### Desde el propio hospital (o con la VPN conectada), en tu computador:

1. Presiona `Windows + R`, escribe `mstsc` y presiona Enter.
2. En **Equipo** escribe la IP del servidor (ej. `10.20.30.40`) → **Conectar**.
3. Usuario: el que te dio TI. Si es de dominio se escribe `DOMINIO\usuario` (ej. `HOSPITAL\jsolarte`).
4. Acepta la advertencia del certificado la primera vez.

Ya estás "dentro" del servidor, como si estuvieras sentado frente a él.

### Abrir PowerShell como administrador (dentro del servidor)

Botón Inicio → escribe `PowerShell` → clic derecho en **Windows PowerShell** → **Ejecutar como administrador**.
**Todos** los comandos de esta guía se escriben ahí.

Antes de ejecutar scripts, en cada ventana nueva escribe:

```powershell
Set-ExecutionPolicy Bypass -Scope Process -Force
```

(Solo aplica a esa ventana; no cambia la seguridad del servidor.)

---

## Paso 2. Saber qué servidor es

Rápido: `Windows + R` → `winver` muestra la versión de Windows.

El diagnóstico completo lo hace el script del paso 4 (`01-diagnostico.ps1`), una vez tengas el código.
Compatible con **Windows Server 2016, 2019, 2022 y 2025**.

---

## Paso 3. Instalar Git y descargar el código

En PowerShell (administrador):

```powershell
Set-ExecutionPolicy Bypass -Scope Process -Force
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor 3072
iex ((New-Object Net.WebClient).DownloadString('https://community.chocolatey.org/install.ps1'))
choco install git -y
```

**Cierra PowerShell y abre uno nuevo como administrador** (para que reconozca `git`). Luego:

```powershell
New-Item -ItemType Directory -Force C:\BiomedicTrack
git clone --depth 1 https://github.com/JeronimoUnigarro/BiomedickTrack.git C:\BiomedicTrack\app
cd C:\BiomedicTrack\app\deploy\windows
```

> Si el servidor no tiene internet: en tu PC descarga el ZIP del repositorio (GitHub → Code → Download ZIP),
> cópialo por el Escritorio remoto (copiar y pegar archivos funciona) y descomprímelo en `C:\BiomedicTrack\app`.
> En ese caso `04-actualizar.ps1` no sirve; se actualiza copiando de nuevo.

---

## Paso 4. Diagnóstico

```powershell
Set-ExecutionPolicy Bypass -Scope Process -Force
.\01-diagnostico.ps1
```

Muestra la versión de Windows, RAM, disco, IPs, si ya hay IIS o MySQL y qué puertos están ocupados.
Lo guarda en `C:\BiomedicTrack\diagnostico.txt`. **No cambia nada.** Si ves algo raro (por ejemplo, el puerto 80 ya lo usa otra
aplicación), habla con TI antes de seguir.

---

## Paso 5. Instalar requisitos

### 5.1 Programas (automático)

```powershell
.\02-requisitos.ps1
```

Instala: **IIS**, **Python 3.13**, **Node.js**, **NSSM** (convierte el backend en servicio de Windows),
**URL Rewrite + ARR** (para que IIS pase `/api` al backend) y el **servidor SSH** (para WinSCP y HeidiSQL).
Opciones: `-SinSSH` si TI no quiere SSH; `-ConHeidiSQL` para tener HeidiSQL también dentro del servidor.

### 5.2 MySQL (manual, 5 minutos)

1. Descarga **MySQL Installer for Windows** de https://dev.mysql.com/downloads/installer/ (el archivo grande, "mysql-installer-community").
2. Tipo de instalación: **Server only**.
3. *Config Type*: **Server Computer**. Puerto **3306**. **Desmarca** *Open Windows Firewall port for network access* (MySQL no debe quedar abierto a la red).
4. *Authentication*: **Use Strong Password Encryption**.
5. **Contraseña de root**: ponle una fuerte y **guárdala** (la pide el paso 6). No hace falta crear más usuarios aquí.
6. *Windows Service*: deja marcado **Start the MySQL Server at System Startup**.
7. Termina el asistente.

**Cierra PowerShell y abre uno nuevo como administrador** antes del paso 6.

---

## Paso 6. Instalar BiomedicTrack

```powershell
cd C:\BiomedicTrack\app\deploy\windows
Set-ExecutionPolicy Bypass -Scope Process -Force
.\03-instalar.ps1 -Direccion 10.20.30.40
```

Cambia `10.20.30.40` por la IP del servidor (o el dominio). Si TI te dio un certificado ya instalado en el servidor:
`.\03-instalar.ps1 -Direccion biomedictrack.hospital.local -CertThumbprint <huella>`.

El script te pedirá:

| Pregunta | Qué responder |
|---|---|
| Contraseña de `root` de MySQL | La del paso 5.2 |
| Servidor SMTP | Enter (usa `smtp.gmail.com`) |
| Correo remitente | `biomedictrack@gmail.com` |
| Contraseña de aplicación | La contraseña de 16 letras de Gmail (no se ve al escribirla; es normal) |

Y hace todo lo demás solo:

1. Instala las librerías de Python del backend.
2. Crea la base de datos `biomedictrack` y un usuario `biomedic` con **contraseña aleatoria** (no necesitas saberla; queda en el `.env`).
3. Crea `backend\.env` de **producción**: clave JWT aleatoria, sin código 2FA fijo, correo configurado.
   Si algo queda inseguro, el backend **se niega a arrancar** y dice qué falta.
4. Crea las tablas.
5. Compila el frontend.
6. Registra el servicio de Windows **BiomedicTrackAPI** (arranca solo al prender el servidor y se reinicia si falla).
7. Crea el sitio **BiomedicTrack** en IIS con HTTPS.
8. Abre en el firewall solo los puertos 80 y 443.
9. Programa el **respaldo diario** de la base de datos a las 2:00 a. m.
10. Prueba que todo responda.

Se puede ejecutar de nuevo sin miedo: no borra datos ni reemplaza el `.env` existente.

---

## Paso 7. Primer usuario y pruebas

1. Desde **otro computador del hospital**, abre `https://10.20.30.40` (tu IP).
2. **Advertencia de certificado**: si el script creó un certificado propio, el navegador dirá "La conexión no es privada".
   Clic en **Configuración avanzada → Continuar**. Para quitar la advertencia en los PCs del hospital, TI puede instalar
   `C:\BiomedicTrack\config\biomedictrack.cer` como "Entidad de certificación raíz de confianza" (o usar un certificado del hospital).
3. Ve a **Registro** y crea la cuenta de **Gerencia** con un **correo real** (el código 2FA llega a ese correo).
   ⚠️ **No ejecutes `scripts\seed.py` en el servidor**: crea usuarios de prueba con contraseñas conocidas.
4. Prueba: iniciar sesión (código por correo), recuperar contraseña (enlace por correo), crear un equipo, escanear un QR
   (la cámara **solo funciona con HTTPS**).

---

## Paso 8. Manejar el servidor desde otro computador (con la IP)

Sí: con la IP puedes administrarlo desde tu computador **siempre que estés en la red del hospital o conectado a la VPN**.
Desde tu casa sin VPN no se puede (y está bien que así sea).

| Para qué | Herramienta | Cómo |
|---|---|---|
| Entrar al escritorio del servidor | **Escritorio remoto** | `mstsc` → IP → usuario de TI |
| Consola rápida | **SSH** | En PowerShell de tu PC: `ssh usuario@10.20.30.40` (si es de dominio: `ssh HOSPITAL\usuario@10.20.30.40`) |
| Ver/editar archivos (`.env`, logs, respaldos) | **WinSCP** | Protocolo **SFTP**, Host: la IP, Puerto **22**, usuario y contraseña del servidor |
| Base de datos | **HeidiSQL** | Ver abajo |

### HeidiSQL desde tu PC (por túnel SSH, sin abrir MySQL a la red)

1. **Nueva sesión** → *Tipo de red*: **MariaDB or MySQL (SSH tunnel)**.
2. Pestaña **Configuración**: Host `127.0.0.1`, Usuario `root` (o `biomedic`), su contraseña, Puerto `3306`.
3. Pestaña **Túnel SSH**: Ejecutable `ssh.exe` (o `plink.exe`), Host SSH: la **IP del servidor**, Puerto `22`,
   usuario y contraseña **del servidor Windows**, Puerto local `3307`.
4. Abrir. Verás la base `biomedictrack`.

La contraseña de `biomedic` está en `C:\BiomedicTrack\app\backend\.env` (línea `DATABASE_URL`, entre `biomedic:` y `@`).

---

## Actualizar a una nueva versión

1. En tu PC: haces los cambios, commit y push a `main` en GitHub.
2. En el servidor (PowerShell administrador):

```powershell
cd C:\BiomedicTrack\app\deploy\windows
Set-ExecutionPolicy Bypass -Scope Process -Force
.\04-actualizar.ps1
```

Hace respaldo de la base de datos, descarga la última versión, actualiza las librerías y tablas, recompila el frontend y reinicia el backend.
**No edites código dentro del servidor**: la actualización lo sobrescribe. El `.env` y los respaldos no se tocan.

---

## Respaldos

- Automático todos los días a las 2:00 a. m. en `C:\BiomedicTrack\backups` (se guardan 30 días).
- Manual: `.\05-respaldo.ps1`
- **Copia los respaldos fuera del servidor** de vez en cuando (WinSCP o una carpeta de red que indique TI).
  Si el disco del servidor falla, los respaldos que están en el mismo disco se pierden con él.
- Restaurar: descomprime el `.zip` y ejecuta el `.sql` en HeidiSQL (*Archivo → Ejecutar archivo SQL*) o con
  `mysql -u root -p < archivo.sql`. **Reemplaza los datos actuales.**

---

## Comandos útiles

```powershell
Get-Service BiomedicTrackAPI                  # ¿está corriendo el backend?
Restart-Service BiomedicTrackAPI              # reiniciar el backend (por ejemplo después de editar el .env)
Get-Content C:\BiomedicTrack\logs\backend.log -Tail 50 -Wait   # ver el log en vivo (Ctrl+C para salir)
iisreset                                      # reiniciar IIS
notepad C:\BiomedicTrack\app\backend\.env     # editar configuración (luego Restart-Service BiomedicTrackAPI)
```

---

## Problemas frecuentes

| Síntoma | Causa probable / solución |
|---|---|
| La página no abre desde otro PC | Firewall de la red del hospital (pedir a TI abrir 80/443 hacia el servidor) o estás fuera de la red/VPN. Desde el propio servidor prueba `https://localhost`. |
| La página abre pero al iniciar sesión dice error de conexión | El backend está caído: `Get-Service BiomedicTrackAPI` y revisa `logs\backend.log`. |
| El servicio no arranca y el log dice "Configuracion de produccion invalida" | Falta algo en el `.env` (el mensaje dice qué). Corrígelo y `Restart-Service BiomedicTrackAPI`. |
| No llega el código 2FA | Revisa Spam. Revisa `SMTP_USER`/`SMTP_PASS` en el `.env`. Puede que la red del hospital bloquee el puerto **587** hacia internet: pídelo a TI. |
| Error 502 en `/api` | IIS no llega al backend: el servicio está detenido o ARR no está activo (vuelve a ejecutar `02-requisitos.ps1`). |
| La cámara del escáner QR no abre | Debe abrirse por `https://`, no `http://`. |
| El sitio muestra la página azul de IIS | Ejecuta de nuevo `03-instalar.ps1` (el sitio de ejemplo de IIS ocupaba el puerto). |

---

## App móvil (después de que la web funcione)

Se compila apuntando al servidor:

```
flutter build apk --dart-define=API_URL=https://10.20.30.40/api --dart-define=WEB_URL=https://10.20.30.40
```

- El celular debe estar en el **Wi-Fi del hospital** (o VPN) para llegar al servidor.
- Android **no acepta certificados autofirmados** en las apps. Para la app móvil hace falta un certificado emitido por TI del hospital
  (o ajustar la app para confiar en el certificado del hospital). Esto se resuelve cuando sepamos qué certificado usará TI.
