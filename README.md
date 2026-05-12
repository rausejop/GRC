# NCIA UGRC — v010 (RFI-07119-GRC)

COTS Governance, Risk and Compliance tool for the NATO Communications and Information Agency. Air-gap-ready, OSCAL-aware, RegOps-driven.

## Stack (pivot from v009)

| Layer        | Choice                                              |
|--------------|-----------------------------------------------------|
| Backend      | Python 3.12+ (forward-compat 3.14) · FastAPI        |
| Validation   | Pydantic v2 (strict)                                |
| ORM          | SQLAlchemy 2.x (async)                              |
| DB           | PostgreSQL 16 — full ownership / direct access      |
| Frontend     | TypeScript + React (Vite) — clientless web          |
| Deployment   | Docker Compose (dev) → Helm/Kubernetes (prod)       |
| Air-gap      | All images pre-pulled; no runtime egress            |

The pivot rationale and prior-build freeze policy are in `docs/adr/ADR-001-stack-pivot.md`.

## Methodology (harness-first, spec-driven)

1. **Phase 1 — Requirements Scanning.** RFI mapped item-by-item in `requirements_traceability_matrix.md`.
2. **Phase 2 — Harness Engineering.** `harness/` defines the executable contract before any business logic is written. The Risk Calculation harness (RFI Part I §27–35) is the first deliverable.
3. **Phase 3 — Spec-Driven Development.** Every feature gets a `specs/<feature>.spec.md` (inputs, outputs, NATO constraints) before implementation.
4. **Phase 4 — Artifact Storage.** ADRs in `docs/adr/`, env templates in `.dev/`, schemas in `docs/schemas/`. All session-resumable.

## Layout

```
NCIA_GRC_v010/
├── README.md
├── project_plan.md
├── requirements_traceability_matrix.md
├── pyproject.toml
├── docker-compose.yaml
├── .dev/
│   └── .env.example
├── docs/
│   ├── adr/
│   │   ├── ADR-001-stack-pivot.md
│   │   └── ADR-002-spec-driven-and-harness-first.md
│   └── schemas/                 (JSON Schemas — Phase 3+)
├── specs/
│   ├── README.md
│   └── F1_risk_calculation.spec.md
├── harness/
│   ├── README.md
│   ├── conftest.py
│   ├── contracts/
│   │   └── risk_contract.py     (target API — implementation pending)
│   ├── fixtures/
│   │   └── risk_scenarios.json
│   └── test_risk_calculation.py (RFI Part I §27–35)
└── backend/                      (Phase F1 implementation lands here)
```

## Quick start

```powershell
cd NCIA_GRC_v010
python -m venv .venv
.venv\Scripts\Activate.ps1
pip install -e ".[dev]"

# run the harness — risk_contract is unimplemented, so RFI tests collect as xfail/skip
pytest harness/ -v

# bring up the stack (postgres + backend skeleton)
docker compose --env-file .dev/.env.example up -d
```

## Constraints (binding)

- **No outbound HTTP at runtime.** All assets vendored or pre-pulled.
- **PostgreSQL ownership.** Schema and data fully exportable; no proprietary lock-in.
- **OSCAL native.** Catalogues, profiles, component definitions, SSPs (Part II §1.1, §3.3).
- **STANAG 4774/4778 labelling enforced** on every NATO information object (RFI Part I §47).
- **Scalability target.** 1–5 M assets, 1–5 K controls (RFI Part I §61).
- **Frozen prior builds.** `old/NCIA_GRC_Lite_v00*.html` and `NCIA_GRC_v009/` are read-only references — never edited.
