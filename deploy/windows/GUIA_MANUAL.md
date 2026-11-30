# Instalación MANUAL de BiomedicTrack en el servidor (sin scripts)

Servidor: **Windows Server**, IP **192.168.0.20**. Todo se hace **dentro del servidor** (por VPN + Escritorio remoto o AnyDesk).
Todo queda en `C:\BiomedicTrack`.

Cuando un paso dice **PowerShell (admin)**: Inicio → escribe `PowerShell` → clic derecho → **Ejecutar como administrador**.

Al final de cada parte hay una **✔ Comprobación**. No sigas a la siguiente parte si la comprobación falla.

---

## Parte 1. Crear las carpetas

En el Explorador de archivos crea:

```
C:\BiomedicTrack
C:\BiomedicTrack\config
C:\BiomedicTrack\logs
C:\BiomedicTrack\backups
C:\BiomedicTrack\tools
```

---

## Parte 2. Instalar programas (descargar con el navegador del servidor)

Instálalos **en este orden**. En todos: siguiente, siguiente, salvo lo que se indica.

### 2.1 IIS (servidor web) – viene con Windows

1. Abre **Administrador del servidor** (Server Manager) → **Administrar** → **Agregar roles y características**.
2. Siguiente hasta **Roles de servidor** → marca **Servidor web (IIS)** → **Agregar características**.
3. Siguiente, siguiente → **Instalar**. Espera a que termine.

✔ Abre en el navegador del servidor `http://localhost` → debe salir la página azul de bienvenida de IIS.

### 2.2 URL Rewrite y ARR (para que IIS pase `/api` al backend)

1. **URL Rewrite**: https://www.iis.net/downloads/microsoft/url-rewrite → *English x64* → instalar.
2. **Application Request Routing 3.0**: https://www.iis.net/downloads/microsoft/application-request-routing → *x64* → instalar.
3. Abre **Administrador de IIS** (Inicio → `inetmgr`).
4. Clic en el **nombre del servidor** (arriba a la izquierda) → doble clic en **Application Request Routing Cache**.
5. A la derecha: **Server Proxy Settings…** → marca **Enable proxy** → a la derecha **Aplicar**.

✔ En el Administrador de IIS, al seleccionar un sitio aparece el ícono **URL Rewrite**.

### 2.3 Python 3.13

1. https://www.python.org/downloads/windows/ → **Python 3.13.x – Windows installer (64-bit)**.
2. En la primera pantalla marca **Add python.exe to PATH**.
3. Clic en **Customize installation** → Siguiente → marca **Install Python 3.13 for all users** → Install.

### 2.4 Node.js (LTS)

https://nodejs.org → descarga la versión **LTS** (.msi) → instalar con las opciones por defecto.

### 2.5 Git

https://git-scm.com/download/win → **64-bit Git for Windows Setup** → instalar con las opciones por defecto.

### 2.6 NSSM (convierte el backend en servicio de Windows)

1. https://nssm.cc/download → **nssm 2.24** (zip).
2. Abre el zip → carpeta `win64` → copia `nssm.exe` a `C:\BiomedicTrack\tools\`.

✔ **Cierra todas las ventanas de PowerShell**, abre una nueva (admin) y escribe:

```powershell
python --version
node --version
npm --version
git --version
```

Las cuatro deben mostrar un número de versión.

---

## Parte 3. MySQL

### 3.1 Instalar

1. https://dev.mysql.com/downloads/installer/ → descarga el instalador **grande** (*mysql-installer-community*). En la siguiente página: **No thanks, just start my download**.
2. *Choosing a Setup Type*: **Server only**.
3. *Type and Networking*: Config Type **Server Computer**, puerto **3306**, **desmarca** *Open Windows Firewall port for network access*.
4. *Authentication Method*: **Use Strong Password Encryption**.
5. *Accounts and Roles*: escribe la **contraseña de root** y **anótala en un lugar seguro**.
6. *Windows Service*: deja marcado **Start the MySQL Server at System Startup**.
7. Execute → Finish.

### 3.2 Crear la base de datos y el usuario de la app

1. Inventa una **contraseña para el usuario de la app** (solo letras y números, 24 caracteres o más). Para generar una, en PowerShell:

   ```powershell
   -join ((48..57)+(65..90)+(97..122) | Get-Random -Count 32 | % {[char]$_})
   ```

   **Anótala**: la necesitas en la Parte 5. La llamaremos `CLAVE_APP`.

2. Abre **MySQL 8.0 Command Line Client** (está en el menú Inicio), escribe la contraseña de root y pega esto (cambiando `CLAVE_APP`):

   ```sql
   CREATE DATABASE biomedictrack CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
   CREATE USER 'biomedic'@'localhost' IDENTIFIED BY 'CLAVE_APP';
   CREATE USER 'biomedic'@'127.0.0.1' IDENTIFIED BY 'CLAVE_APP';
   GRANT ALL PRIVILEGES ON biomedictrack.* TO 'biomedic'@'localhost';
   GRANT ALL PRIVILEGES ON biomedictrack.* TO 'biomedic'@'127.0.0.1';
   FLUSH PRIVILEGES;
   exit
   ```

   (También puedes hacerlo en HeidiSQL si lo tienes instalado en el servidor.)

✔ Ninguna línea debe decir `ERROR`.

---

## Parte 4. Descargar el código

PowerShell (admin):

```powershell
git clone --depth 1 https://github.com/JeronimoUnigarro/BiomedickTrack.git C:\BiomedicTrack\app
```

✔ Existe la carpeta `C:\BiomedicTrack\app\backend`.

---

## Parte 5. Configurar el backend (`.env`)

### 5.1 Generar la clave JWT

PowerShell:

```powershell
python -c "import secrets; print(secrets.token_hex(32))"
```

Copia el resultado (64 letras y números). La llamaremos `CLAVE_JWT`.

### 5.2 Crear el archivo

1. Abre el **Bloc de notas** y pega esto, reemplazando `CLAVE_APP`, `CLAVE_JWT` y `CLAVE_GMAIL`:

   ```ini
   # BiomedicTrack - configuracion de produccion
   APP_NAME=BiomedicTrack API
   ENVIRONMENT=production
   DEBUG=false

   DATABASE_URL=mysql+pymysql://biomedic:CLAVE_APP@127.0.0.1:3306/biomedictrack

   JWT_SECRET_KEY=CLAVE_JWT
   JWT_ALGORITHM=HS256
   ACCESS_TOKEN_EXPIRE_MINUTES=480

   CORS_ORIGINS=https://192.168.0.20
   FRONTEND_URL=https://192.168.0.20

   DEV_2FA_CODE=
   TWO_FACTOR_EXPIRE_MINUTES=10
   RECOVERY_TOKEN_TTL_MINUTES=30

   SMTP_HOST=smtp.gmail.com
   SMTP_PORT=587
   SMTP_SECURE=false
   SMTP_USER=biomedictrack@gmail.com
   SMTP_PASS=CLAVE_GMAIL
   SMTP_FROM=BiomedicTrack <biomedictrack@gmail.com>

   ENABLE_SCHEDULER=true
   ```

   `CLAVE_GMAIL` = una **contraseña de aplicación nueva** de https://myaccount.google.com/apppasswords (16 letras; puede ir con o sin espacios).

2. **Archivo → Guardar como**:
   - Carpeta: `C:\BiomedicTrack\app\backend`
   - Tipo: **Todos los archivos (\*.\*)**
   - Nombre: `.env`
   - Codificación: **UTF-8**

✔ En el Explorador debe verse `.env` (no `.env.txt`). Si ves `.env.txt`, renómbralo.

---

## Parte 6. Instalar y probar el backend

PowerShell (admin):

```powershell
cd C:\BiomedicTrack\app\backend
python -m venv .venv
.venv\Scripts\python -m pip install --upgrade pip
.venv\Scripts\python -m pip install -r requirements.txt
```

Comprobar la configuración (si falta algo, dice exactamente qué):

```powershell
.venv\Scripts\python -c "from app.core.config import settings; print('OK', settings.environment)"
```

✔ Debe decir `OK production`.

Crear las tablas:

```powershell
.venv\Scripts\python -m alembic upgrade head
```

Prueba rápida:

```powershell
.venv\Scripts\python -m uvicorn app.main:app --host 127.0.0.1 --port 8000
```

✔ Abre `http://127.0.0.1:8000/health` en el navegador del servidor → `{"success":true,"status":"ok"}`.
Luego vuelve a PowerShell y presiona **Ctrl + C** para detenerlo.

> ⚠️ **No ejecutes `scripts\seed.py`**: crea usuarios de prueba con contraseñas conocidas.

---

## Parte 7. El backend como servicio de Windows (arranca solo)

PowerShell (admin):

```powershell
C:\BiomedicTrack\tools\nssm.exe install BiomedicTrackAPI
```

Se abre una ventana. Llénala así:

| Pestaña | Campo | Valor |
|---|---|---|
| **Application** | Path | `C:\BiomedicTrack\app\backend\.venv\Scripts\python.exe` |
| | Startup directory | `C:\BiomedicTrack\app\backend` |
| | Arguments | `-m uvicorn app.main:app --host 127.0.0.1 --port 8000 --workers 1 --proxy-headers` |
| **Details** | Display name | `BiomedicTrack API` |
| | Startup type | **Automatic (Delayed Start)** |
| **I/O** | Output (stdout) | `C:\BiomedicTrack\logs\backend.log` |
| | Error (stderr) | `C:\BiomedicTrack\logs\backend.log` |
| **File rotation** | | marca **Rotate files** y **Rotate while service is running**; *Restrict rotation to files bigger than* `10485760` bytes |
| **Exit actions** | Action to take | **Restart application** |

Clic en **Install service**. Luego:

```powershell
Start-Service BiomedicTrackAPI
Get-Service BiomedicTrackAPI
```

✔ Debe decir `Running`, y `http://127.0.0.1:8000/health` debe responder otra vez.
Si no arranca: abre `C:\BiomedicTrack\logs\backend.log` y mira el error.

> `--workers 1` es obligatorio: el backend tiene un planificador de alertas y con varios workers se duplicarían.

---

## Parte 8. Compilar el frontend

PowerShell (admin):

```powershell
cd C:\BiomedicTrack\app\frontend
npm ci
$env:VITE_API_URL = "/api"
npm run build
```

✔ Existe `C:\BiomedicTrack\app\frontend\dist\index.html`.

### 8.1 El `web.config` (reglas de IIS)

1. Bloc de notas → pega esto → **Guardar como** `C:\BiomedicTrack\config\web.config` (Tipo: Todos los archivos, UTF-8):

   ```xml
   <?xml version="1.0" encoding="UTF-8"?>
   <configuration>
     <system.webServer>
       <rewrite>
         <rules>
           <rule name="HTTP a HTTPS" stopProcessing="true">
             <match url="(.*)" />
             <conditions><add input="{HTTPS}" pattern="off" /></conditions>
             <action type="Redirect" url="https://{SERVER_NAME}/{R:1}" redirectType="Permanent" />
           </rule>
           <rule name="API BiomedicTrack" stopProcessing="true">
             <match url="^api/(.*)" />
             <action type="Rewrite" url="http://127.0.0.1:8000/api/{R:1}" />
           </rule>
           <rule name="SPA" stopProcessing="true">
             <match url=".*" />
             <conditions logicalGrouping="MatchAll">
               <add input="{REQUEST_FILENAME}" matchType="IsFile" negate="true" />
               <add input="{REQUEST_FILENAME}" matchType="IsDirectory" negate="true" />
             </conditions>
             <action type="Rewrite" url="/index.html" />
           </rule>
         </rules>
       </rewrite>
       <httpProtocol>
         <customHeaders>
           <add name="X-Content-Type-Options" value="nosniff" />
           <add name="X-Frame-Options" value="SAMEORIGIN" />
         </customHeaders>
       </httpProtocol>
     </system.webServer>
     <location path="index.html">
       <system.webServer>
         <staticContent><clientCache cacheControlMode="DisableCache" /></staticContent>
       </system.webServer>
     </location>
   </configuration>
   ```

2. Cópialo a la carpeta del frontend (hay que hacerlo **cada vez que se compile**, porque `npm run build` borra `dist`):

   ```powershell
   Copy-Item C:\BiomedicTrack\config\web.config C:\BiomedicTrack\app\frontend\dist\web.config
   icacls C:\BiomedicTrack\app\frontend\dist /grant "IIS_IUSRS:(OI)(CI)RX" /grant "IUSR:(OI)(CI)RX"
   ```

---

## Parte 9. Certificado HTTPS

Si TI te da un certificado del hospital, impórtalo en *Certificados (equipo local) → Personal* y salta a la Parte 10.
Si no, crea uno propio. PowerShell (admin):

```powershell
$cert = New-SelfSignedCertificate -Subject "CN=192.168.0.20" -TextExtension @("2.5.29.17={text}IPAddress=192.168.0.20") -CertStoreLocation Cert:\LocalMachine\My -FriendlyName "BiomedicTrack" -NotAfter (Get-Date).AddYears(5)
Export-Certificate -Cert $cert -FilePath C:\BiomedicTrack\config\biomedictrack.cer
```

---

## Parte 10. Crear el sitio en IIS

1. **Administrador de IIS** (`inetmgr`) → despliega el servidor → **Sitios**.
2. Si existe **Default Web Site** y **no lo usa nada más** (pregunta a TI): clic derecho → **Administrar sitio web → Detener**.
3. Clic derecho en **Sitios** → **Agregar sitio web**:
   - Nombre del sitio: `BiomedicTrack`
   - Ruta de acceso física: `C:\BiomedicTrack\app\frontend\dist`
   - Enlace: **http**, IP *Todas las no asignadas*, puerto **80**, nombre de host **vacío**
   - Aceptar.
4. Selecciona el sitio **BiomedicTrack** → a la derecha **Enlaces…** → **Agregar**:
   - Tipo **https**, puerto **443**, Certificado SSL: **BiomedicTrack** → Aceptar → Cerrar.
5. **Grupos de aplicaciones** → doble clic en **BiomedicTrack** → Versión de .NET CLR: **Sin código administrado** → Aceptar.

✔ En el navegador del servidor abre `https://localhost` → advertencia de certificado → **Avanzado → Continuar** → debe salir el login de BiomedicTrack.

---

## Parte 11. Firewall de Windows

PowerShell (admin):

```powershell
New-NetFirewallRule -DisplayName "BiomedicTrack (web)" -Direction Inbound -Protocol TCP -LocalPort 80,443 -Action Allow
```

**No abras** los puertos 3306 (MySQL) ni 8000 (backend).

---

## Parte 12. Probar desde otro computador

1. Desde otro PC de la red del hospital: `https://192.168.0.20` → acepta la advertencia del certificado.
2. **Registro** → crea la cuenta de **Gerencia** con tu **correo real**.
3. Inicia sesión → te llega el **código 2FA** al correo (revisa Spam).
4. Prueba **Recuperar contraseña** → llega un enlace al correo.
5. Crea un equipo y prueba el **escáner QR** (la cámara solo funciona por `https://`).

Si la página no abre desde otro PC pero sí desde el servidor → el firewall de la red bloquea los puertos 80/443: pídelo a TI.

---

## Parte 13. Respaldos de la base de datos

**Manual (HeidiSQL):** conectarte → clic derecho en `biomedictrack` → **Exportar base de datos como SQL** → marcar *Crear* en base de datos y tablas, *Datos: Insertar* → guardar en `C:\BiomedicTrack\backups`.

**Automático todos los días:** usa el script ya incluido:

1. **Programador de tareas** (`taskschd.msc`) → **Crear tarea…**
2. General: nombre `BiomedicTrack - Respaldo BD`, **Ejecutar tanto si el usuario inició sesión como si no**, **Ejecutar con los privilegios más altos**, usuario `SYSTEM`.
3. Desencadenadores: **Diariamente**, 2:00 a. m.
4. Acciones: Programa `powershell.exe`, Argumentos:
   `-NoProfile -ExecutionPolicy Bypass -File "C:\BiomedicTrack\app\deploy\windows\05-respaldo.ps1"`

Copia los respaldos **fuera del servidor** de vez en cuando (WinSCP o carpeta de red de TI).

---

## Actualizar a una nueva versión (manual)

PowerShell (admin):

```powershell
cd C:\BiomedicTrack\app
git pull
cd backend
.venv\Scripts\python -m pip install -r requirements.txt
.venv\Scripts\python -m alembic upgrade head
cd ..\frontend
npm ci
$env:VITE_API_URL = "/api"
npm run build
Copy-Item C:\BiomedicTrack\config\web.config dist\web.config
icacls dist /grant "IIS_IUSRS:(OI)(CI)RX" /grant "IUSR:(OI)(CI)RX"
Restart-Service BiomedicTrackAPI
```

Haz un respaldo **antes** de actualizar.

---

## Comandos útiles

```powershell
Get-Service BiomedicTrackAPI                     # ¿está corriendo?
Restart-Service BiomedicTrackAPI                 # reiniciar (p. ej. tras editar el .env)
Get-Content C:\BiomedicTrack\logs\backend.log -Tail 50 -Wait   # log en vivo (Ctrl+C para salir)
iisreset                                         # reiniciar IIS
```
