# NCIA UGRC — Universal Governance, Risk & Compliance

**Version**: v0.10.0-rc1 · **Date**: 2026-05-12 · **Origin**: response to
NATO Communications and Information Agency RFI-07119-GRC.

> **Production-readiness disclaimer.** This release is **rc1** — suitable
> for stakeholder demos, internal pilots and security review. It is **not**
> certified for NCIA-grade air-gapped production deployment. See
> "Production-readiness checklist" below for the gaps that must be closed
> before general rollout.

---

## Table of contents

1. [What it is](#1-what-it-is)
2. [Architecture overview](#2-architecture-overview)
3. [Quick start (laptop, Windows 10/11)](#3-quick-start-laptop-windows-1011)
4. [Tutorial — from zero to first report](#4-tutorial--from-zero-to-first-report)
5. [User manual](#5-user-manual)
6. [Administration manual](#6-administration-manual)
7. [Packaging & distribution](#7-packaging--distribution)
8. [Production-readiness checklist](#8-production-readiness-checklist)
9. [Troubleshooting](#9-troubleshooting)
10. [Appendix — environment variables](#10-appendix--environment-variables)

---

## 1. What it is

A GRC (Governance, Risk & Compliance) tool answering NATO RFI-07119-GRC.
Implements:

- **Risk** — v008 risk math ported verbatim (`compute_risk(vuln, state)`),
  supplier risk, TTP residual, dependency-graph impact propagation.
- **Compliance** — OSCAL 1.1.2 native I/O (catalogue, profile, SSP,
  component-definition, assessment-plan, assessment-results, POA&M), six
  bundled frameworks (NIST CSF 2.0, NIST 800-53 sample, ISO 27001:2022,
  ENS, CSA CCM, NATO AC/322), live status aggregation, cross-walk via
  `EvidenceLink`.
- **Ingest** — CSV (assets / vulns / safeguards / suppliers), STIX 2.1,
  CycloneDX + SPDX SBOMs, REST connector with allow-list.
- **IAM** — RBAC + JWT bearer + TOTP MFA, OIDC RS256, SAML 2.0 with real
  XML-DSig signature verification, Entra ID directory sync.
- **Reporting** — Excel (openpyxl), Word (python-docx), PDF (WeasyPrint —
  503 fallback when GTK natives absent), offline LanguageTool, APScheduler
  for cron'd snapshots.
- **RegOps** — GitOps policy sync, OPA result ingestion, drift webhooks,
  remediation runbooks with allow-listed dispatcher, in-process Rego
  evaluation via `opa eval` subprocess.
- **Air-gap** — Helm chart with NetworkPolicy + digest-pinned values;
  ed25519-signed patch bundles (build on Internet side, verify + apply on
  air-gap side); SAML/OIDC against intra-enclave IdPs.
- **Workflow** — N-step sign-off chains with threaded comments per target
  object (Evidence, Policy, OSCAL artefact, …).
- **Observability** — `/api/v1/posture` non-secret operational snapshot,
  Helm-chart drift detection with remediation runbook pointers, in-memory
  EventBus + Server-Sent Events.

**Test coverage**: 501 backend (pytest) + 102 frontend (vitest) = 603 green.
**RFI coverage**: 62 items `[x]` + 6 `[~]` = 68 of 87 (78 %) addressed by
code; remaining 19 are mostly commercial / training narrative items.

## 2. Architecture overview

```
+----------------------+        +-------------------------+        +----------------+
|  Operator's browser  |  HTTP  |   FastAPI (uvicorn)     |  SQL   |   PostgreSQL   |
|  Vite SPA :5173      |<------>|   :8010 — /api/v1/*     |<------>|   16 + asyncpg |
+----------------------+        |                         |        +----------------+
                                |   services/ — pure-Python:
                                |     risk · ingest · compliance ·
                                |     iam · oscal · regops · airgap ·
                                |     reporting · scheduling · ...
                                |
                                |   Air-gap discipline:
                                |     no httpx/requests/urllib.request
                                |     at module load (static scan).
                                +-------------------------+
```

- **Backend**: Python 3.12+, FastAPI ~0.115, Pydantic v2.12, SQLAlchemy
  2.0 async (asyncpg for Postgres, aiosqlite for dev / tests), Alembic
  (9 migrations, 0001 → 0014).
- **Frontend**: React 18.3, Vite 5.4, TypeScript 5.6 strict, react-router-
  dom 6.27, Vitest 2.1, hand-written 6 KB CSS (no Tailwind / MUI).
- **DB**: PostgreSQL 16 in production (`postgresql+asyncpg://…`); SQLite
  on a laptop (`sqlite+aiosqlite:///./data/ncia_ugrc.db`).
- **Deployment**: Docker Compose for dev, Helm chart for prod K8s
  (`deploy/helm/ncia-ugrc/`) with three values overlays: dev, air-gap, HA.

## 3. Quick start (laptop, Windows 10/11)

### Prerequisites

- **Python 3.12 or 3.13 (3.14 also works)** — install from
  [python.org](https://www.python.org/downloads/windows/) with the
  "Add Python to PATH" checkbox ticked.
- **Node.js 20 LTS or newer** — install from
  [nodejs.org](https://nodejs.org/).
- **Git** (optional, for cloning) — install from
  [git-scm.com](https://git-scm.com/).
- About 2 GB of disk for the venv + npm cache.

### Build

Open `cmd.exe` in the project directory and run:

```
build.cmd
```

The script:

1. Verifies Python + Node are on `PATH`.
2. Creates `.venv` and installs backend deps from `pyproject.toml`.
3. Runs the full backend regression (~7-15 min on a cold laptop).
4. Installs frontend deps, runs `tsc --noEmit` and `vitest`.
5. Builds the frontend production bundle (`frontend/dist/`).
6. Stages a distributable under `.\dist\`.

Expected output: `=== BUILD OK ===` and a `dist/` folder.

### Run

```
run.cmd
```

The script:

1. Activates the venv.
2. Creates `./data/` and points `UGRC_DB_URL` at a local SQLite file.
3. **Bootstraps a security-admin user** (idempotent) — defaults to
   username `admin` / password `ChangeMe!2026`. Override with the
   `UGRC_BOOTSTRAP_USERNAME` / `UGRC_BOOTSTRAP_PASSWORD` env vars before
   running `run.cmd`.
4. Starts the backend on `http://localhost:8010/` in a new console window.
5. Starts the Vite dev server on `http://localhost:5173/` (proxies `/api`
   → `:8010`) in a second console window.
6. Opens the default browser at `http://localhost:5173/`.

Log in with `admin` / `ChangeMe!2026` (change it via the SPA after first
login). The bootstrap script never lowers an existing user's privileges,
so it's safe to re-run.

## 4. Tutorial — from zero to first report

This walk-through assumes you've already run `build.cmd` and `run.cmd`.

### 4.1 Sign in

The browser opens at the **Login** page.

- Username: `admin`
- Password: `ChangeMe!2026`
- Leave the SSO panel collapsed.
- Click **Sign in**.

You land on the **Dashboard**. Because the DB is empty, every KPI is 0.

### 4.2 Load bundled frameworks

In the top nav, click **Compliance**. The framework table is empty.
Open a separate terminal:

```
curl -X POST -H "Authorization: Bearer <your token>" ^
  http://localhost:8010/api/v1/compliance/load-bundled
```

To get the token: in the browser DevTools (F12 → Application → Local
Storage → `http://localhost:5173` → key `ugrc.token`). Or use the
[`/docs`](http://localhost:8010/docs) Swagger UI which knows how to do the
login flow.

Refresh the Compliance page. You now see six frameworks:

- `nist-csf-2.0` — NIST Cybersecurity Framework 2.0
- `nist-800-53-r5-sample` — selected SP 800-53 r5 controls
- `iso-27001-2022-sample`
- `ens` — Esquema Nacional de Seguridad
- `csa-ccm-v4-sample`
- `nato-ac322-d0030-rev6-sample`

Click any framework to inspect its controls.

### 4.3 Ingest a sample CSV

Save the following as `assets.csv` in your home folder:

```
id,name,type,tier,classification,c,i,a,business,owner,cmdb,description
AS-CROWN,Crown DB,db,Critical,NATO SECRET,5,5,5,10,ops,cmdb-1,Tenant DB
AS-IDP,IdP,iam,Critical,NATO RESTRICTED,5,5,5,9,ops,idp-1,Tenant IdP
```

Upload via Swagger (http://localhost:8010/docs) → `POST /api/v1/ingest/csv/assets`
with the file. Or with curl:

```
curl -X POST -H "Authorization: Bearer <token>" ^
  -F "file=@assets.csv" ^
  http://localhost:8010/api/v1/ingest/csv/assets
```

Back in the SPA, **Wartrust** and **Enclave** pages now show the assets.

### 4.4 Generate the first report

Click **Reports** in the top nav. You see six download links:

- Risk summary — Excel / Word / PDF
- Compliance summary — Excel / Word / PDF

Click **Compliance summary (Excel)**. The browser downloads
`compliance-summary.xlsx` listing all six frameworks with coverage 0 % (no
evidence yet).

PDF returns HTTP 503 with a clear message on this laptop because
WeasyPrint can't load GTK natives — that's expected; the air-gap image
bundles them and PDF works there.

### 4.5 Create evidence and see coverage move

Go to **Evidence**, fill the form:

- Evidence ID: `EV-001`
- Title: `MFA enrolment policy`
- Status: `REAL`
- STANAG: `NATO RESTRICTED`
- Reality: `90`
- Framework: `nist-csf-2.0`
- Control: pick `PR.AA-04`

Click **Create evidence**. The **Live control status** table for the
selected framework refreshes (Server-Sent Events fire) and `PR.AA-04`
flips to `SATISFIED`.

Re-download the compliance report — coverage on `nist-csf-2.0` is now
non-zero.

### 4.6 Enrol MFA

Click **MFA setup** in the top nav.

1. Press **Generate enrollment secret**. The screen reveals an
   `otpauth://…` URI and the raw secret.
2. Scan the URI with Google Authenticator / 1Password / Aegis or paste the
   raw secret manually.
3. Type the 6-digit code from your authenticator.
4. Press **Verify and enrol**.

Next time you sign in, the Login form will demand the TOTP code after the
password.

### 4.7 Start a sign-off workflow

The default `admin` account has `*:*` perms. To exercise the workflow:

1. Use **IAM admin** to create two more users (e.g. `analyst` and `officer`).
2. Bind `analyst` to `risk-analyst` and `officer` to `compliance-officer`.
3. Hit `POST /api/v1/workflows` (via `/docs`) with a body like:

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

Log out and back in as `analyst`. Open **Workflows** and click the chain.
Approve step 0. The chain advances. Log in as `officer`, approve step 1 →
chain finalises as `approved`. Add comments along the way — they thread.

## 5. User manual

### 5.1 Login page (`/login`)

- **Username + Password**: local accounts, validated against PBKDF2-HMAC-
  SHA256 (600 000 iterations) hashes.
- **MFA code field** appears only if the user has TOTP enrolled. The
  server returns HTTP 401 `{"detail": {"reason": "mfa_required"}}` to ask
  for it.
- **Federated SSO**: two collapsible panels — **OIDC ID token** and
  **SAML response**. Paste the IdP-issued artefact, click *Sign in via…*.
  The backend's `OIDCProvider` (RS256+JWKS) and `SAMLProvider` (signxml
  XML-DSig with allow-listed trusted certs) validate, auto-provision the
  federated user, and mint a local JWT.

After login the SPA reads your permission set and redirects:

| Permission profile                       | Landing route   |
|------------------------------------------|-----------------|
| `*:*` (security-admin)                   | `/dashboard`    |
| `risk:create` (risk-analyst)             | `/risk`         |
| `compliance:create` + `evidence:create`  | `/compliance`   |
| `ingest:create` (operator)               | `/alerts`       |
| `*:read` only (auditor)                  | `/reports`      |
| otherwise                                | `/dashboard`    |

### 5.2 Dashboard (`/dashboard`)

Six KPI cards (Assets / Vulnerabilities / Mean residual risk / Control
coverage % / Evidence / Suppliers) + active-alert banners. A `● live`
badge appears in the header whenever a Server-Sent Event arrives
(`kpi_changed`, `alert_raised`, `evidence_changed`) and triggers a
re-fetch.

Below: **Saved dashboards** (RFI §58/§59). Type a name, click **Save** or
**Save as default**. The default flag is unique per user.

Operator-action buttons (gated by `kpi:create` / `alert:create`):

- **Take KPI snapshot** — POST `/api/v1/kpis/snapshot`.
- **Run alert scan** — POST `/api/v1/alerts/scan`.

### 5.3 Risk Engine (`/risk`)

Read-only KPI view filtered to risk-relevant fields. Future drag-and-drop
risk-formula editor will land here.

### 5.4 Compliance (`/compliance`)

Lists every Framework + on click renders its Controls with live status
(SATISFIED / PARTIAL / NOT_SATISFIED) computed from EvidenceLink weights.

### 5.5 Evidence (`/evidence`)

Form (gated by `evidence:create`) for new Evidence rows. Below the form:
**Live control status** table — re-fetches automatically on the
`evidence_changed` SSE topic.

### 5.6 Alerts (`/alerts`)

Active-vs-all toggle. Each AlertBanner shows severity, target, threshold
vs current value. Alerts are produced by F8a's scanner (expiration of
safeguard/evidence, high residual risk, low control coverage, high
supplier risk, drift detected — F14b adds the last one).

### 5.7 Reports (`/reports`)

Six download links: Risk & Compliance × Excel, Word, PDF. PDF returns 503
with a message when WeasyPrint's GTK natives are missing.

### 5.8 Wartrust / Enclave / ACPV

Read-only operational pages (v008 parity). Wartrust shows suppliers +
drift events + TTPs. Enclave rolls assets by STANAG classification. ACPV
is the Asset/Control/Policy/Vulnerability heatmap.

### 5.9 Evidence WS / OSCAL WS / Self-comp

- **Evidence Workspace** — Control-status overlay per framework.
- **OSCAL Workspace** — Download catalogue / SSP / POA&M (append
  `?format=xml` for the OSCAL XML serialisation).
- **Self-compliance** — Platform health: KPI rollup + open alerts.

### 5.10 Templates (`/templates`)

Reusable templates of four kinds: `threat`, `asset-group`,
`control-bundle`, `safeguard-set`. **Load bundled** seeds 4 defaults. Each
template's payload is opaque JSON. The materialise form differs by kind:

- `asset-group` — `id_prefix` + `classification`.
- `control-bundle` — `framework_id`.
- `safeguard-set` — `status_default`.
- `threat` — no params.

Press **Materialise** to expand the template into concrete rows.

### 5.11 Workflows (`/workflows`)

Sign-off chains over any target object. List view filterable by status.
Detail view: ordered steps table (approve/reject buttons appear only on
the current pending step and only for users with `workflow:decide`) +
threaded comment view + composer.

### 5.12 IAM admin (`/iam`)

Security-admin-only (gated by `user:read` + `role:read` at the page level
and `role:create` / `user:create` at the control level).

- **Seed bundled roles** — populates the 6 canonical roles.
- **New user…** — collapsible form: id / username / email / full_name /
  password / NATO clearance / initial roles.
- **Per-user role checkbox grid** — set / unset role bindings, then
  click **Apply** to POST `/api/v1/iam/role-bindings`.

### 5.13 MFA setup (`/mfa/enroll`)

Two-step TOTP enrolment. Any signed-in user can self-enrol.

### 5.14 Configuration (`/configuration`)

Three sections:

- **Session** — your username / id / permission list.
- **Deployment posture** — `/api/v1/posture` snapshot: version, air-gap
  mode, JWT TTL, MFA drift window, webhook posture, OPA binary path,
  air-gap public key configured (bool), SAML trusted-cert count.
- **Chart drift (N)** — diff against the bundled `values-airgap.yaml`
  recommended posture (RFI §4.2 air-gap discipline). Each drift row
  shows recommended vs actual, severity (critical / warning / info),
  rationale, and a remediation hint (`Set UGRC_…` + `See docs/adr/…`).
- **Applied air-gap bundles** — audit log of every patch bundle accepted
  by `POST /api/v1/airgap/apply-bundle`.

## 6. Administration manual

### 6.1 First-run bootstrap

`run.cmd` calls `scripts/bootstrap_admin.py` automatically. To bootstrap
manually:

```
.venv\Scripts\activate.bat
set UGRC_BOOTSTRAP_USERNAME=admin
set UGRC_BOOTSTRAP_PASSWORD=ChooseSomethingStrong
set UGRC_BOOTSTRAP_CLEARANCE=NATO SECRET
python scripts\bootstrap_admin.py
```

Idempotent: if the user exists, nothing changes. The script seeds the
six bundled roles before binding `security-admin` to the new user.

### 6.2 User + role management

Through the SPA (`/iam`) or directly:

- `POST /api/v1/iam/seed-roles` — populate the bundled roles.
- `POST /api/v1/iam/users` — create a user.
- `POST /api/v1/iam/role-bindings` — bind a user to one or more roles
  (replaces any prior bindings on first call).
- `POST /api/v1/iam/entra/sync` — pull groups from Microsoft Graph (F5b)
  and map onto local roles.

The 6 bundled roles:

| Role               | Headline                                              |
|--------------------|-------------------------------------------------------|
| `security-admin`   | `*:*` — everything                                    |
| `risk-analyst`     | risk compute + evidence write + workflow comment      |
| `compliance-officer` | frameworks/policies/templates/workflows full access |
| `auditor`          | `*:read` — read everything, write nothing            |
| `operator`         | ingest + assets/vulns/safeguards/suppliers + air-gap apply + regops |
| `viewer`           | narrow read-only                                      |

### 6.3 Air-gap signed-bundle workflow

**Internet side** (operator's regular workstation):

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

**Air-gap side** (carry the bundle on USB / kiosk):

```
python scripts\apply_patch_bundle.py \
  --bundle ncia-patch.tar.gz \
  --base-url https://ugrc.airgap.internal.invalid \
  --token "$NCIA_OPERATOR_TOKEN"
```

The platform's `applier` verifies the ed25519 signature, re-hashes every
payload file against the manifest, and refuses replays via the
`AirgapBundle.bundle_id` UNIQUE constraint.

### 6.4 Backups

- **SQLite (laptop / dev)**: stop the backend, copy `data/ncia_ugrc.db*`
  (the WAL and SHM files belong with the .db). Resume.
- **Postgres (prod)**: standard `pg_dump`. Patroni operator handles
  failover; backups are an operator concern, not ours.

### 6.5 Log rotation

uvicorn writes to stdout. In dev, redirect with `> ugrc.log 2>&1`. In K8s,
let the cluster's logging stack pick it up.

### 6.6 SAML / OIDC wiring

Settings (env vars with `UGRC_` prefix):

- `UGRC_SAML_TRUSTED_CERT_PEMS` — JSON-encoded list of PEMs.
- `UGRC_SAML_ALLOW_LEGACY_SHA1` — `true` to accept RSA-SHA1 (avoid).

OIDC and SAML providers are constructed at app startup from
`app.state.{oidc_provider, saml_provider}`. Wire your real IdP by
extending `backend/app/main.py`'s lifespan with a `discover_idps()` call
that reads from the IdP metadata. See `docs/adr/ADR-007-saml-xmldsig.md`
for the design.

### 6.7 Scheduled jobs (F8c)

```
set UGRC_KPI_SNAPSHOT_CRON=0 * * * *
set UGRC_ALERT_SCAN_CRON=*/15 * * * *
run.cmd
```

Empty = disabled. APScheduler starts in the FastAPI lifespan when at
least one cron string is set, and shuts down cleanly on app stop.

### 6.8 PDF rendering

WeasyPrint needs cairo, pango, gobject. On Windows laptops without GTK
the PDF endpoints return HTTP 503 with a clear message. To enable PDF
output on Windows for testing:

1. Install MSYS2 (https://www.msys2.org/) → it bundles GTK.
2. Add `C:\msys64\mingw64\bin` to your PATH.
3. Restart `run.cmd`.

In the production container image, install GTK with `apt-get install -y
libpango-1.0-0 libcairo2 libgdk-pixbuf2.0-0` (Debian / Ubuntu base).

### 6.9 Spell-check (LanguageTool)

Set `UGRC_LANGUAGETOOL_JAR` to point to the JAR; install a JRE; install
`pip install language_tool_python`. The endpoint returns 503 with a clear
message if any of the three are missing.

## 7. Packaging & distribution

The `dist/` folder produced by `build.cmd` contains:

```
dist/
├── backend/        # Python source tree, ready to import
├── frontend/       # Vite production bundle (index.html + assets/*)
├── scripts/        # bootstrap_admin.py + patch-bundle CLI
├── deploy/         # docker-compose + Helm chart
├── pyproject.toml
└── run.cmd
```

Ways to distribute:

1. **Zip the dist folder** — Drop on a Windows laptop, install the venv
   with `pip install -e .` + `pip install -r requirements.txt` (export
   one if you want a pinned set), run `run.cmd`.
2. **Docker image** — `docker compose -f docker-compose.yaml up -d`.
   The compose file already wires Postgres + backend + frontend (Vite
   in dev mode).
3. **Helm chart** — `helm install ncia-ugrc deploy/helm/ncia-ugrc/
   -f values-airgap.yaml -f values-ha.yaml --set-string
   postgres.externalUrl="postgresql+asyncpg://…"`. Air-gap operators
   replace the digest placeholder in `values-airgap.yaml::image.tag`.
4. **Standalone Windows EXE via PyInstaller** (advanced):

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

The resulting `dist\ncia-ugrc-server.exe` runs uvicorn with the bundled
frontend served from `frontend/dist/`. WeasyPrint is intentionally
excluded — the EXE is not a substitute for the air-gap container image.

## 8. Production-readiness checklist

| Item                                                | Status   | Blocking? |
|-----------------------------------------------------|----------|-----------|
| Tests (501 backend + 102 frontend = 603 green)      | ✅       | —         |
| Air-gap static scan (no httpx imports anywhere)     | ✅       | —         |
| STANAG 4774 labels enforced at every write          | ✅       | —         |
| 9-migration Alembic chain (0001 → 0014)             | ✅       | —         |
| SAML XML-DSig signature verification                | ✅       | —         |
| ed25519 signed patch bundle pipeline                | ✅       | —         |
| Helm chart + air-gap overlay + HA values            | ✅       | —         |
| OSCAL JSON-Schema strict validation                 | ✅       | —         |
| Drift detection vs bundled values-airgap.yaml       | ✅       | —         |
| **Rotated production secrets**                      | ❌       | **YES**   |
| **Digest-pinned production images**                 | ❌       | **YES**   |
| **Patroni Postgres + ADR-003 partitioning live**    | ❌       | **YES** (for >1 M assets) |
| **NCIA certification / pen-test**                   | ❌       | **YES**   |
| **GTK natives bundled into runtime image (PDF)**    | ⚠️       | If §55 PDF required |
| **LanguageTool JAR + JRE bundled (spell-check)**    | ⚠️       | If §48 required |
| **Rich-text report editor** (RFI §48 part 2)        | ❌       | If §48 required (external tool OK) |
| **License activation flow** (RFI §7)                | ❌       | If §7 required |
| **Vendor CLI grcctl** (RFI §3.2)                    | ❌       | Curl + Swagger UI cover it |
| **Streaming risk + on-prem LLM** (§2.1, §2.3)       | ❌       | Out-of-scope for rc1 |
| **Patroni operator install runbook**                | 📄       | Vendor chart, operator-owned |
| **Backups + restore drill**                         | 📄       | Operator-owned |

Legend: ✅ done, ⚠️ partial (operator-bundled), ❌ open, 📄 documented but
not executed.

## 9. Troubleshooting

| Symptom                                          | Likely cause                                      | Fix                                  |
|--------------------------------------------------|---------------------------------------------------|--------------------------------------|
| `build.cmd` fails at `pip install -e .`          | Python <3.12                                       | Install Python 3.12+                 |
| `build.cmd` fails at `npm install`               | Node <20                                           | Install Node 20 LTS                  |
| `run.cmd` says ".venv not found"                 | You ran `run.cmd` before `build.cmd`               | Run `build.cmd` first                |
| Login returns 401 with no MFA prompt             | Wrong password OR DB recreated since bootstrap     | Re-run `scripts/bootstrap_admin.py`  |
| PDF download → 503                               | WeasyPrint's GTK natives not on `PATH`             | Use Excel/Word, or install MSYS2 GTK |
| Spell-check → 503                                | LanguageTool JAR / JRE not installed               | Install `language_tool_python` + JRE |
| `/healthz` works but SPA shows blank page        | Vite dev server didn't start                       | Check the "NCIA UGRC frontend" window for errors |
| Browser console: `ECONNREFUSED /api/...`         | Backend not yet booted                             | Wait ~5 s and refresh                |
| `database disk image is malformed`               | SQLite WAL was killed mid-write                    | Delete `data/ncia_ugrc.db*`, re-bootstrap |

## 10. Appendix — environment variables

All settings carry the `UGRC_` prefix and load from `.env` if present.

| Variable                          | Default                                       | Purpose                                  |
|-----------------------------------|-----------------------------------------------|------------------------------------------|
| `UGRC_DB_URL`                     | `sqlite+aiosqlite:///./data/ncia_ugrc.db`     | SQLAlchemy async URL                     |
| `UGRC_AIRGAP_MODE`                | `true`                                        | Reject non-allow-listed egress           |
| `UGRC_LOG_LEVEL`                  | `INFO`                                        |                                          |
| `UGRC_AI_ENABLED`                 | `false`                                       | F1 AI-derived adjustment toggle          |
| `UGRC_JWT_SECRET`                 | dev placeholder                               | HS256 signing secret (rotate in prod)    |
| `UGRC_JWT_TTL_SECONDS`            | `3600`                                        | Access-token lifetime                    |
| `UGRC_MFA_DRIFT_STEPS`            | `1`                                           | TOTP clock-skew window (30-s steps)      |
| `UGRC_WEBHOOK_ALLOW_LIST`         | `[]`                                          | Runbook-dispatcher allow-list URLs       |
| `UGRC_WEBHOOK_FETCHER_ENABLED`    | `false`                                       | Master toggle for outbound webhook posts |
| `UGRC_OPA_BINARY`                 | `opa`                                         | Path to `opa eval` binary                |
| `UGRC_AIRGAP_PUBLIC_KEY_PEM`      | `""`                                          | ed25519 public key for inbound bundles   |
| `UGRC_SAML_TRUSTED_CERT_PEMS`     | `[]`                                          | Trusted IdP signing certs (PEM list)     |
| `UGRC_SAML_ALLOW_LEGACY_SHA1`     | `false`                                       | Accept legacy SHA-1 SAML (avoid)         |
| `UGRC_KPI_SNAPSHOT_CRON`          | `""`                                          | APScheduler cron — empty = disabled      |
| `UGRC_ALERT_SCAN_CRON`            | `""`                                          | APScheduler cron — empty = disabled      |
| `UGRC_BOOTSTRAP_USERNAME`         | (none — required for `bootstrap_admin.py`)    | First-run admin username                 |
| `UGRC_BOOTSTRAP_PASSWORD`         | (none — required for `bootstrap_admin.py`)    | First-run admin password                 |
| `UGRC_BOOTSTRAP_CLEARANCE`        | `NATO RESTRICTED`                             | First-run admin STANAG clearance         |

— end —
