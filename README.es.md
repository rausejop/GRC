# NCIA UGRC — Universal Governance, Risk & Compliance

**Versión**: v0.10.0-rc1 · **Fecha**: 2026-05-12 · **Origen**: respuesta a
la NATO Communications and Information Agency RFI-07119-GRC.

> **Aviso sobre madurez para producción.** Esta entrega es **rc1** —
> adecuada para demos a stakeholders, pilotos internos y revisión de
> seguridad. **No** está certificada para despliegue NCIA-grade en enclave
> air-gapped de producción. Lee el "Checklist de madurez para producción"
> más abajo para los huecos que hay que cerrar antes de un rollout
> general.

---

## Índice

1. [Qué es](#1-qué-es)
2. [Arquitectura](#2-arquitectura)
3. [Arranque rápido (portátil Windows 10/11)](#3-arranque-rápido-portátil-windows-1011)
4. [Tutorial — de cero al primer informe](#4-tutorial--de-cero-al-primer-informe)
5. [Manual de usuario](#5-manual-de-usuario)
6. [Manual de administración](#6-manual-de-administración)
7. [Empaquetado y distribución](#7-empaquetado-y-distribución)
8. [Checklist de madurez para producción](#8-checklist-de-madurez-para-producción)
9. [Resolución de problemas](#9-resolución-de-problemas)
10. [Apéndice — variables de entorno](#10-apéndice--variables-de-entorno)

---

## 1. Qué es

Herramienta GRC (Governance, Risk & Compliance) que responde al RFI
NATO-07119-GRC. Implementa:

- **Riesgo** — matemática de v008 portada literalmente
  (`compute_risk(vuln, state)`), riesgo de proveedor, residual TTP,
  propagación de impacto por grafo de dependencias.
- **Cumplimiento** — I/O OSCAL 1.1.2 nativo (catalogue, profile, SSP,
  component-definition, assessment-plan, assessment-results, POA&M), seis
  frameworks empaquetados (NIST CSF 2.0, NIST 800-53 muestra, ISO
  27001:2022, ENS, CSA CCM, NATO AC/322), agregación de estado en vivo,
  cross-walk vía `EvidenceLink`.
- **Ingesta** — CSV (activos / vulns / safeguards / proveedores), STIX
  2.1, SBOMs CycloneDX + SPDX, conector REST con allow-list.
- **IAM** — RBAC + JWT bearer + MFA TOTP, OIDC RS256, SAML 2.0 con
  verificación real de XML-DSig, sincronización con Entra ID.
- **Informes** — Excel (openpyxl), Word (python-docx), PDF (WeasyPrint —
  503 si faltan las librerías GTK nativas), LanguageTool offline,
  APScheduler para snapshots cron.
- **RegOps** — sincronización GitOps de políticas, ingestión de
  resultados OPA, webhooks de drift, runbooks de remediación con
  dispatcher de allow-list, evaluación in-process de Rego vía subproceso
  `opa eval`.
- **Air-gap** — chart de Helm con NetworkPolicy + values con digest pin;
  bundles de parche firmados ed25519 (build en la cara Internet, verify +
  apply en la cara air-gap); SAML/OIDC contra IdPs intra-enclave.
- **Workflow** — cadenas de sign-off de N pasos con comentarios en hilo
  sobre cualquier objeto (Evidence, Policy, OSCAL, …).
- **Observabilidad** — `/api/v1/posture` snapshot sin secretos,
  detección de drift contra `values-airgap.yaml` con punteros a runbook,
  EventBus en memoria + Server-Sent Events.

**Cobertura de tests**: 501 backend (pytest) + 102 frontend (vitest) = 603
verdes. **Cobertura RFI**: 62 items `[x]` + 6 `[~]` = 68 de 87 (78 %)
atendidos por código; los 19 restantes son mayoritariamente narrativa
comercial / formación.

## 2. Arquitectura

```
+----------------------+        +-------------------------+        +----------------+
|  Navegador operador  |  HTTP  |   FastAPI (uvicorn)     |  SQL   |   PostgreSQL   |
|  SPA Vite :5173      |<------>|   :8010 — /api/v1/*     |<------>|   16 + asyncpg |
+----------------------+        |                         |        +----------------+
                                |   services/ — Python puro:
                                |     risk · ingest · compliance ·
                                |     iam · oscal · regops · airgap ·
                                |     reporting · scheduling · ...
                                |
                                |   Disciplina air-gap:
                                |     prohibido httpx/requests/urllib.request
                                |     en module-load (static scan).
                                +-------------------------+
```

- **Backend**: Python 3.12+, FastAPI ~0.115, Pydantic v2.12, SQLAlchemy
  2.0 async (asyncpg para Postgres, aiosqlite para dev / tests), Alembic
  (9 migraciones, 0001 → 0014).
- **Frontend**: React 18.3, Vite 5.4, TypeScript 5.6 strict, react-
  router-dom 6.27, Vitest 2.1, CSS escrito a mano 6 KB (sin Tailwind /
  Material UI).
- **DB**: PostgreSQL 16 en producción (`postgresql+asyncpg://…`); SQLite
  en portátil (`sqlite+aiosqlite:///./data/ncia_ugrc.db`).
- **Despliegue**: Docker Compose para dev, Helm chart para producción K8s
  (`deploy/helm/ncia-ugrc/`) con tres overlays: dev, air-gap, HA.

## 3. Arranque rápido (portátil Windows 10/11)

### Pre-requisitos

- **Python 3.12 o 3.13 (3.14 también vale)** — instala desde
  [python.org](https://www.python.org/downloads/windows/) marcando la
  casilla "Add Python to PATH".
- **Node.js 20 LTS o superior** — instala desde
  [nodejs.org](https://nodejs.org/).
- **Git** (opcional, para clonar) — desde
  [git-scm.com](https://git-scm.com/).
- Aproximadamente 2 GB de disco para el venv + caché npm.

### Compilar

Abre `cmd.exe` en la carpeta del proyecto y ejecuta:

```
build.cmd
```

El script:

1. Verifica que Python + Node estén en `PATH`.
2. Crea `.venv` e instala las dependencias backend desde `pyproject.toml`.
3. Lanza la regresión backend completa (~7-15 min en un portátil en frío).
4. Instala dependencias frontend, ejecuta `tsc --noEmit` y `vitest`.
5. Compila el bundle de producción frontend (`frontend/dist/`).
6. Genera un distribuible en `.\dist\`.

Salida esperada: `=== BUILD OK ===` y una carpeta `dist/`.

### Ejecutar

```
run.cmd
```

El script:

1. Activa el venv.
2. Crea `./data/` y apunta `UGRC_DB_URL` a un fichero SQLite local.
3. **Bootstrappea un usuario security-admin** (idempotente) — por defecto
   `admin` / `ChangeMe!2026`. Anúlalo con las variables
   `UGRC_BOOTSTRAP_USERNAME` / `UGRC_BOOTSTRAP_PASSWORD` antes de
   ejecutar `run.cmd`.
4. Arranca el backend en `http://localhost:8010/` en una nueva ventana.
5. Arranca el servidor dev de Vite en `http://localhost:5173/` (proxy
   `/api` → `:8010`) en una segunda ventana.
6. Abre el navegador en `http://localhost:5173/`.

Inicia sesión con `admin` / `ChangeMe!2026` (cámbialo desde la SPA tras
el primer login). El script de bootstrap nunca degrada privilegios de un
usuario existente, así que es seguro re-ejecutarlo.

## 4. Tutorial — de cero al primer informe

Este recorrido asume que ya has ejecutado `build.cmd` y `run.cmd`.

### 4.1 Inicia sesión

El navegador se abre en **Login**.

- Usuario: `admin`
- Contraseña: `ChangeMe!2026`
- Deja el panel SSO colapsado.
- Pulsa **Sign in**.

Aterrizas en el **Dashboard**. Como la base de datos está vacía, todos
los KPIs marcan 0.

### 4.2 Carga los frameworks empaquetados

En la barra superior pulsa **Compliance**. La tabla de frameworks está
vacía. Abre otro terminal:

```
curl -X POST -H "Authorization: Bearer <tu token>" ^
  http://localhost:8010/api/v1/compliance/load-bundled
```

Para obtener el token: DevTools del navegador (F12 → Application →
Local Storage → `http://localhost:5173` → clave `ugrc.token`). O usa la
UI Swagger en [`/docs`](http://localhost:8010/docs) que ya conoce el
flujo de login.

Refresca la página Compliance. Ahora ves seis frameworks:

- `nist-csf-2.0` — NIST Cybersecurity Framework 2.0
- `nist-800-53-r5-sample` — controles seleccionados de SP 800-53 r5
- `iso-27001-2022-sample`
- `ens` — Esquema Nacional de Seguridad
- `csa-ccm-v4-sample`
- `nato-ac322-d0030-rev6-sample`

Pulsa cualquiera para inspeccionar sus controles.

### 4.3 Ingesta un CSV de ejemplo

Guarda lo siguiente como `assets.csv`:

```
id,name,type,tier,classification,c,i,a,business,owner,cmdb,description
AS-CROWN,Crown DB,db,Critical,NATO SECRET,5,5,5,10,ops,cmdb-1,Tenant DB
AS-IDP,IdP,iam,Critical,NATO RESTRICTED,5,5,5,9,ops,idp-1,Tenant IdP
```

Sube vía Swagger (http://localhost:8010/docs) → `POST /api/v1/ingest/csv/assets`
con el fichero. O con curl:

```
curl -X POST -H "Authorization: Bearer <token>" ^
  -F "file=@assets.csv" ^
  http://localhost:8010/api/v1/ingest/csv/assets
```

De vuelta en la SPA, **Wartrust** y **Enclave** ya muestran los activos.

### 4.4 Genera el primer informe

Pulsa **Reports** en la barra superior. Verás seis enlaces:

- Risk summary — Excel / Word / PDF
- Compliance summary — Excel / Word / PDF

Pulsa **Compliance summary (Excel)**. El navegador descarga
`compliance-summary.xlsx` listando los seis frameworks con cobertura
0 % (todavía no hay evidencia).

PDF devuelve HTTP 503 con mensaje claro en este portátil porque
WeasyPrint no puede cargar las librerías GTK nativas — eso es esperado;
la imagen air-gap las incluye y allí el PDF funciona.

### 4.5 Crea evidencia y observa cómo se mueve la cobertura

Ve a **Evidence** y rellena el formulario:

- Evidence ID: `EV-001`
- Title: `MFA enrolment policy`
- Status: `REAL`
- STANAG: `NATO RESTRICTED`
- Reality: `90`
- Framework: `nist-csf-2.0`
- Control: elige `PR.AA-04`

Pulsa **Create evidence**. La tabla **Live control status** del framework
seleccionado se refresca (Server-Sent Events disparan) y `PR.AA-04` pasa
a `SATISFIED`.

Re-descarga el informe de cumplimiento — la cobertura en `nist-csf-2.0`
ya no es cero.

### 4.6 Activa MFA

Pulsa **MFA setup** en la barra superior.

1. Pulsa **Generate enrollment secret**. La pantalla revela una URI
   `otpauth://…` y el secreto en bruto.
2. Escanea la URI con Google Authenticator / 1Password / Aegis o pega
   manualmente el secreto.
3. Teclea el código de 6 dígitos de tu autenticador.
4. Pulsa **Verify and enrol**.

La próxima vez que inicies sesión, el login te pedirá el código TOTP tras
la contraseña.

### 4.7 Lanza un workflow de sign-off

El admin por defecto tiene permisos `*:*`. Para ejercitar el workflow:

1. Desde **IAM admin** crea dos usuarios más (p. ej. `analyst` y
   `officer`).
2. Bind `analyst` a `risk-analyst` y `officer` a `compliance-officer`.
3. Llama `POST /api/v1/workflows` (vía `/docs`) con un body como:

```json
{
  "target_kind": "evidence",
  "target_id": "EV-001",
  "title": "Approve EV-001",
  "nato_label": "NATO RESTRICTED",
  "steps": [
    {"required_role": "risk-analyst",       "assigned_to": "U-BOOT-analyst"},
    {"required_role": "compliance-officer", "assigned_to": "U-BOOT-officer"}
  ]
}
```

Cierra sesión y entra como `analyst`. Abre **Workflows** y pulsa la
cadena. Aprueba el paso 0. La cadena avanza. Entra como `officer`,
aprueba el paso 1 → la cadena se finaliza como `approved`. Añade
comentarios por el camino — quedan en hilo.

## 5. Manual de usuario

### 5.1 Login (`/login`)

- **Usuario + Contraseña**: cuentas locales validadas contra hashes
  PBKDF2-HMAC-SHA256 (600 000 iteraciones).
- **Campo MFA** aparece solo si el usuario tiene TOTP activado. El
  servidor responde HTTP 401 `{"detail": {"reason": "mfa_required"}}`
  para pedirlo.
- **SSO federado**: dos paneles plegables — **OIDC ID token** y **SAML
  response**. Pega el artefacto del IdP, pulsa *Sign in via…*. El
  backend (`OIDCProvider` con RS256+JWKS y `SAMLProvider` con XML-DSig
  via signxml y certs de confianza en allow-list) valida, auto-aprovisiona
  el usuario federado y emite un JWT local.

Tras el login la SPA lee tu permission set y redirige:

| Perfil de permisos                       | Ruta de aterrizaje |
|------------------------------------------|--------------------|
| `*:*` (security-admin)                   | `/dashboard`       |
| `risk:create` (risk-analyst)             | `/risk`            |
| `compliance:create` + `evidence:create`  | `/compliance`      |
| `ingest:create` (operator)               | `/alerts`          |
| solo `*:read` (auditor)                  | `/reports`         |
| en caso contrario                        | `/dashboard`       |

### 5.2 Dashboard (`/dashboard`)

Seis tarjetas KPI (Assets / Vulnerabilities / Mean residual risk /
Control coverage % / Evidence / Suppliers) + banners de alertas activas.
Aparece un badge `● live` cuando llega un Server-Sent Event
(`kpi_changed`, `alert_raised`, `evidence_changed`) y dispara un
re-fetch.

Debajo: **Saved dashboards** (RFI §58/§59). Teclea un nombre, pulsa
**Save** o **Save as default**. El flag de default es único por usuario.

Botones operador (gated por `kpi:create` / `alert:create`):

- **Take KPI snapshot** — POST `/api/v1/kpis/snapshot`.
- **Run alert scan** — POST `/api/v1/alerts/scan`.

### 5.3 Risk Engine (`/risk`)

Vista read-only filtrada a los KPIs relevantes para riesgo. Aquí
aterrizará el futuro editor drag-and-drop de fórmulas de riesgo.

### 5.4 Compliance (`/compliance`)

Lista cada Framework y al pulsar renderiza sus Controls con estado en
vivo (SATISFIED / PARTIAL / NOT_SATISFIED) calculado desde los pesos de
EvidenceLink.

### 5.5 Evidence (`/evidence`)

Formulario (gated por `evidence:create`) para nuevos Evidence. Debajo:
tabla **Live control status** — se refresca automáticamente con el SSE
`evidence_changed`.

### 5.6 Alerts (`/alerts`)

Toggle activas-vs-todas. Cada AlertBanner muestra severidad, target,
umbral vs valor actual. Las alertas las produce el scanner de F8a
(expiración de safeguard/evidence, residual alto, cobertura baja, riesgo
de proveedor alto, drift — F14b añade el último).

### 5.7 Reports (`/reports`)

Seis enlaces de descarga: Risk & Compliance × Excel, Word, PDF. El PDF
devuelve 503 con mensaje claro si faltan las librerías GTK de WeasyPrint.

### 5.8 Wartrust / Enclave / ACPV

Páginas operacionales read-only (paridad v008). Wartrust muestra
proveedores + eventos de drift + TTPs. Enclave agrupa activos por
clasificación STANAG. ACPV es el heatmap
Asset/Control/Policy/Vulnerability.

### 5.9 Evidence WS / OSCAL WS / Self-comp

- **Evidence Workspace** — Overlay de estado de control por framework.
- **OSCAL Workspace** — Descarga catalogue / SSP / POA&M (añade
  `?format=xml` para la serialización XML).
- **Self-compliance** — Salud de la plataforma: rollup KPI + alertas
  abiertas.

### 5.10 Templates (`/templates`)

Plantillas reutilizables de cuatro tipos: `threat`, `asset-group`,
`control-bundle`, `safeguard-set`. **Load bundled** siembra 4 por
defecto. El payload de cada plantilla es JSON opaco. El formulario de
materialización varía según el tipo:

- `asset-group` — `id_prefix` + `classification`.
- `control-bundle` — `framework_id`.
- `safeguard-set` — `status_default`.
- `threat` — sin params.

Pulsa **Materialise** para expandir la plantilla en filas concretas.

### 5.11 Workflows (`/workflows`)

Cadenas de sign-off sobre cualquier objeto. Vista lista filtrable por
estado. Vista detalle: tabla de pasos en orden (los botones approve/
reject aparecen solo en el paso pendiente actual y solo para usuarios
con `workflow:decide`) + vista de comentarios en hilo + composer.

### 5.12 IAM admin (`/iam`)

Solo security-admin (gated por `user:read` + `role:read` a nivel de
página y `role:create` / `user:create` a nivel de control).

- **Seed bundled roles** — siembra los 6 roles canónicos.
- **New user…** — formulario plegable: id / username / email / full_name
  / password / clearance STANAG / roles iniciales.
- **Cuadrícula de checkboxes por usuario** — marca/desmarca bindings de
  rol, pulsa **Apply** para POST `/api/v1/iam/role-bindings`.

### 5.13 MFA setup (`/mfa/enroll`)

Flujo TOTP en dos pasos. Cualquier usuario autenticado puede auto-
activarlo.

### 5.14 Configuration (`/configuration`)

Tres secciones:

- **Session** — tu username / id / lista de permisos.
- **Deployment posture** — snapshot de `/api/v1/posture`: versión, modo
  air-gap, TTL del JWT, ventana de drift MFA, posture de webhooks, ruta
  del binario OPA, public key air-gap configurada (bool), número de
  certs SAML de confianza.
- **Chart drift (N)** — diff frente al `values-airgap.yaml`
  recomendado (RFI §4.2 disciplina air-gap). Cada fila muestra
  recomendado vs actual, severidad (critical / warning / info),
  rationale, y una hint de remediación (`Set UGRC_…` + `See docs/adr/…`).
- **Applied air-gap bundles** — log de auditoría de cada bundle de
  parche aceptado vía `POST /api/v1/airgap/apply-bundle`.

## 6. Manual de administración

### 6.1 Bootstrap de primer arranque

`run.cmd` llama a `scripts/bootstrap_admin.py` automáticamente. Para
ejecutarlo manualmente:

```
.venv\Scripts\activate.bat
set UGRC_BOOTSTRAP_USERNAME=admin
set UGRC_BOOTSTRAP_PASSWORD=ElijaAlgoFuerte
set UGRC_BOOTSTRAP_CLEARANCE=NATO SECRET
python scripts\bootstrap_admin.py
```

Idempotente: si el usuario ya existe, no cambia nada. El script siembra
los 6 roles antes de bindear `security-admin` al usuario nuevo.

### 6.2 Gestión de usuarios + roles

Vía SPA (`/iam`) o directamente:

- `POST /api/v1/iam/seed-roles` — siembra los roles.
- `POST /api/v1/iam/users` — crea un usuario.
- `POST /api/v1/iam/role-bindings` — bind de usuario a uno o más roles
  (reemplaza bindings previos en la primera llamada).
- `POST /api/v1/iam/entra/sync` — pull de grupos desde Microsoft Graph
  (F5b) y mapeo a roles locales.

Los 6 roles:

| Rol                  | Resumen                                                |
|----------------------|--------------------------------------------------------|
| `security-admin`     | `*:*` — todo                                            |
| `risk-analyst`       | compute_risk + write evidence + workflow comment       |
| `compliance-officer` | acceso completo a frameworks/policies/templates/workflows |
| `auditor`            | `*:read` — solo lectura                                 |
| `operator`           | ingest + assets/vulns/safeguards/suppliers + air-gap apply + regops |
| `viewer`             | read-only estrecho                                      |

### 6.3 Workflow del bundle firmado air-gap

**Lado Internet** (workstation habitual del operador):

```
python scripts\build_patch_bundle.py \
  --manifest targets.yaml \
  --bundle-id 2026-05-15-mfa \
  --produced-by grc-internet-01 \
  --key signing_private.pem \
  --out ncia-patch.tar.gz
```

`targets.yaml`:

```yaml
allow_list:
  - https://updates.airgap.invalid/
targets:
  - logical_path: payload/frameworks/nist-csf-2.0.json
    url: https://updates.airgap.invalid/frameworks/nist-csf-2.0.json
    kind: framework
  - logical_path: payload/policies/p-mfa.rego
    url: https://updates.airgap.invalid/policies/p-mfa.rego
    kind: policy
```

**Lado air-gap** (lleva el bundle en USB / kiosco):

```
python scripts\apply_patch_bundle.py \
  --bundle ncia-patch.tar.gz \
  --base-url https://ugrc.airgap.internal.invalid \
  --token "$NCIA_OPERATOR_TOKEN"
```

El `applier` de la plataforma verifica la firma ed25519, re-hashea cada
fichero contra el manifest y rechaza replays vía el UNIQUE en
`AirgapBundle.bundle_id`.

### 6.4 Backups

- **SQLite (portátil / dev)**: para el backend, copia
  `data/ncia_ugrc.db*` (los ficheros WAL y SHM van con el .db).
  Reanuda.
- **Postgres (prod)**: `pg_dump` estándar. El operador Patroni gestiona
  failover; los backups son competencia del operador, no nuestra.

### 6.5 Rotación de logs

uvicorn escribe en stdout. En dev, redirige con `> ugrc.log 2>&1`. En
K8s, deja que el stack de logging del cluster los recoja.

### 6.6 Cableado SAML / OIDC

Settings (variables env con prefijo `UGRC_`):

- `UGRC_SAML_TRUSTED_CERT_PEMS` — lista JSON de PEMs.
- `UGRC_SAML_ALLOW_LEGACY_SHA1` — `true` para aceptar RSA-SHA1 (evita).

Los providers OIDC y SAML se construyen al arranque en
`app.state.{oidc_provider, saml_provider}`. Cablea tu IdP real
extendiendo el lifespan en `backend/app/main.py` con una llamada
`discover_idps()` que lea desde el metadata del IdP. Ver
`docs/adr/ADR-007-saml-xmldsig.md` para el diseño.

### 6.7 Jobs programados (F8c)

```
set UGRC_KPI_SNAPSHOT_CRON=0 * * * *
set UGRC_ALERT_SCAN_CRON=*/15 * * * *
run.cmd
```

Vacío = deshabilitado. APScheduler arranca en el lifespan de FastAPI
cuando hay al menos un cron configurado, y para limpiamente al apagar.

### 6.8 Renderizado PDF

WeasyPrint necesita cairo, pango, gobject. En portátiles Windows sin GTK
los endpoints PDF devuelven HTTP 503 con mensaje claro. Para habilitarlo
en Windows como prueba:

1. Instala MSYS2 (https://www.msys2.org/) → incluye GTK.
2. Añade `C:\msys64\mingw64\bin` a tu PATH.
3. Reinicia `run.cmd`.

En la imagen contenedor de producción, instala GTK con `apt-get install
-y libpango-1.0-0 libcairo2 libgdk-pixbuf2.0-0` (base Debian / Ubuntu).

### 6.9 Spell-check (LanguageTool)

Apunta `UGRC_LANGUAGETOOL_JAR` al JAR; instala un JRE; instala
`pip install language_tool_python`. El endpoint devuelve 503 con mensaje
claro si falta cualquiera de los tres.

## 7. Empaquetado y distribución

La carpeta `dist/` que produce `build.cmd` contiene:

```
dist/
├── backend/        # árbol Python listo para importar
├── frontend/       # bundle de producción Vite (index.html + assets/*)
├── scripts/        # bootstrap_admin.py + CLI de patch-bundle
├── deploy/         # docker-compose + chart Helm
├── pyproject.toml
└── run.cmd
```

Vías de distribución:

1. **Zip de la carpeta dist** — Suéltalo en un portátil Windows, instala
   el venv con `pip install -e .` + `pip install -r requirements.txt` (
   genera uno si quieres pinning), ejecuta `run.cmd`.
2. **Imagen Docker** — `docker compose -f docker-compose.yaml up -d`.
   El compose cablea Postgres + backend + frontend (Vite en modo dev).
3. **Chart Helm** — `helm install ncia-ugrc deploy/helm/ncia-ugrc/
   -f values-airgap.yaml -f values-ha.yaml --set-string
   postgres.externalUrl="postgresql+asyncpg://…"`. Los operadores air-
   gap reemplazan el placeholder de digest en
   `values-airgap.yaml::image.tag`.
4. **EXE Windows standalone vía PyInstaller** (avanzado):

```
pip install pyinstaller
pyinstaller --name ncia-ugrc-server ^
  --paths backend ^
  --hidden-import app.main ^
  --add-data "frontend/dist;frontend/dist" ^
  --add-data "backend/app/data;backend/app/data" ^
  --add-data "deploy;deploy" ^
  --collect-all signxml ^
  --collect-all cryptography ^
  --collect-all lxml ^
  -F backend\app\main.py
```

El `dist\ncia-ugrc-server.exe` resultante ejecuta uvicorn con el frontend
servido desde `frontend/dist/`. WeasyPrint queda intencionalmente
excluido — el EXE no sustituye a la imagen contenedor air-gap.

## 8. Checklist de madurez para producción

| Item                                                | Estado   | ¿Bloqueante? |
|-----------------------------------------------------|----------|--------------|
| Tests (501 backend + 102 frontend = 603 verdes)     | ✅       | —            |
| Static scan air-gap (no httpx en module-load)       | ✅       | —            |
| Etiquetas STANAG 4774 en cada write                 | ✅       | —            |
| Cadena Alembic 9 migraciones (0001 → 0014)          | ✅       | —            |
| Verificación XML-DSig real en SAML                  | ✅       | —            |
| Pipeline de bundle firmado ed25519                  | ✅       | —            |
| Chart Helm + overlays air-gap + HA                  | ✅       | —            |
| Validación strict JSON-Schema OSCAL                 | ✅       | —            |
| Detección drift vs values-airgap.yaml empaquetado   | ✅       | —            |
| **Secretos rotados en producción**                  | ❌       | **SÍ**       |
| **Imágenes de producción con digest-pin real**      | ❌       | **SÍ**       |
| **Patroni Postgres + particionamiento ADR-003 vivo**| ❌       | **SÍ** (>1 M assets) |
| **Certificación NCIA / pen-test**                   | ❌       | **SÍ**       |
| **GTK nativas empaquetadas en imagen (PDF)**        | ⚠️       | Si §55 PDF se exige |
| **JAR LanguageTool + JRE empaquetados (spell-check)** | ⚠️    | Si §48 se exige |
| **Editor rich-text de informes** (RFI §48 parte 2)  | ❌       | Si §48 se exige (herramienta externa OK) |
| **Flujo de activación de licencia** (RFI §7)        | ❌       | Si §7 se exige |
| **CLI vendor grcctl** (RFI §3.2)                    | ❌       | curl + Swagger lo cubren |
| **Streaming risk + LLM on-prem** (§2.1, §2.3)       | ❌       | Fuera de scope rc1 |
| **Runbook instalación operator Patroni**            | 📄       | Vendor chart, dueño operador |
| **Backups + drill de restore**                      | 📄       | Dueño operador |

Leyenda: ✅ hecho, ⚠️ parcial (operator-bundled), ❌ abierto, 📄
documentado pero no ejecutado.

## 9. Resolución de problemas

| Síntoma                                          | Causa probable                                    | Solución                              |
|--------------------------------------------------|---------------------------------------------------|---------------------------------------|
| `build.cmd` falla en `pip install -e .`          | Python <3.12                                       | Instala Python 3.12+                  |
| `build.cmd` falla en `npm install`               | Node <20                                           | Instala Node 20 LTS                   |
| `run.cmd` dice ".venv not found"                 | Ejecutaste `run.cmd` antes de `build.cmd`          | Lanza `build.cmd` primero             |
| Login devuelve 401 sin pedir MFA                 | Contraseña incorrecta O BD recreada tras bootstrap | Re-ejecuta `scripts/bootstrap_admin.py` |
| Descarga PDF → 503                               | Librerías GTK de WeasyPrint no en `PATH`           | Usa Excel/Word, o instala MSYS2 GTK   |
| Spell-check → 503                                | JAR LanguageTool / JRE no instalado                | Instala `language_tool_python` + JRE  |
| `/healthz` funciona pero SPA muestra página blanca | Servidor dev Vite no arrancó                     | Mira la ventana "NCIA UGRC frontend"  |
| Consola navegador: `ECONNREFUSED /api/...`       | Backend aún no booteado                            | Espera ~5 s y refresca                |
| `database disk image is malformed`               | WAL SQLite matado mid-write                        | Borra `data/ncia_ugrc.db*`, re-bootstrap |

## 10. Apéndice — variables de entorno

Todos los settings llevan prefijo `UGRC_` y cargan desde `.env` si
existe.

| Variable                          | Default                                       | Propósito                                |
|-----------------------------------|-----------------------------------------------|------------------------------------------|
| `UGRC_DB_URL`                     | `sqlite+aiosqlite:///./data/ncia_ugrc.db`     | URL async de SQLAlchemy                  |
| `UGRC_AIRGAP_MODE`                | `true`                                        | Rechaza egress no allow-listado          |
| `UGRC_LOG_LEVEL`                  | `INFO`                                        |                                          |
| `UGRC_AI_ENABLED`                 | `false`                                       | Toggle de ajuste AI-derivado de F1       |
| `UGRC_JWT_SECRET`                 | placeholder dev                               | Secreto HS256 (rotar en prod)            |
| `UGRC_JWT_TTL_SECONDS`            | `3600`                                        | Vida del access token                    |
| `UGRC_MFA_DRIFT_STEPS`            | `1`                                           | Ventana skew TOTP (pasos de 30 s)        |
| `UGRC_WEBHOOK_ALLOW_LIST`         | `[]`                                          | URLs de allow-list del dispatcher        |
| `UGRC_WEBHOOK_FETCHER_ENABLED`    | `false`                                       | Toggle maestro de webhooks salientes     |
| `UGRC_OPA_BINARY`                 | `opa`                                         | Ruta al binario `opa eval`               |
| `UGRC_AIRGAP_PUBLIC_KEY_PEM`      | `""`                                          | Public key ed25519 para bundles inbound  |
| `UGRC_SAML_TRUSTED_CERT_PEMS`     | `[]`                                          | Certs IdP de confianza (lista PEM)       |
| `UGRC_SAML_ALLOW_LEGACY_SHA1`     | `false`                                       | Aceptar SHA-1 legacy en SAML (evítalo)   |
| `UGRC_KPI_SNAPSHOT_CRON`          | `""`                                          | Cron APScheduler — vacío = deshabilitado |
| `UGRC_ALERT_SCAN_CRON`            | `""`                                          | Cron APScheduler — vacío = deshabilitado |
| `UGRC_BOOTSTRAP_USERNAME`         | (ninguno — requerido por `bootstrap_admin.py`)| Usuario admin de primer arranque         |
| `UGRC_BOOTSTRAP_PASSWORD`         | (ninguno — requerido por `bootstrap_admin.py`)| Contraseña admin de primer arranque      |
| `UGRC_BOOTSTRAP_CLEARANCE`        | `NATO RESTRICTED`                             | Clearance STANAG del admin inicial       |

— fin —
