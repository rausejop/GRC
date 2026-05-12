# Project Plan — NCIA UGRC v010

Feature-by-feature roadmap for RFI-07119-GRC. Each feature owns: a `.spec.md` (Phase 3), one or more harness tests (Phase 2), and a backend implementation. Order is critical-path: Risk Calculation (F1) ships first because it's the load-bearing engine the RFI prioritises (questions §27–35) and every downstream module depends on its output shape.

## Critical path

```
F0 (workspace bootstrap)
  └─► F1 risk calculation engine (RFI 27-35, 46, 2.2)
        ├─► F2 ingest pipelines      (RFI 13-20, 2.4, 2.5)
        ├─► F3 compliance frameworks (RFI 21-26, 1.1, 1.5)
        └─► F4 supplier / TTP        (RFI 33, 36)
              └─► F7 STANAG labelling (RFI 47)
                    └─► F8 reports & KPIs (RFI 48-55, 50, 51)
                          └─► F9 workflow & sign-off (RFI 56)
                                └─► F10 UI dashboards (RFI 57-60)
F5 IAM (RFI 37-41, 1.4)         ◄─ parallel, blocks UI security
F6 customization (RFI 42-46)    ◄─ parallel, blocks F2/F3 final form
F11 scalability tests (RFI 61)  ◄─ runs against F1+F2 once stable
F12 OSCAL (RFI 1.1-1.3, 3.3, 3.6) ◄─ parallel, depends on F3
F13 cloud-risk extras (RFI 2.1, 2.3, 2.5)
F14 compliance-as-code (RFI 3.1-3.6)
F15 air-gap deploy & HA (RFI 9-12, 4.1-4.4)
```

## F0 — Workspace bootstrap (this delivery)

- `requirements_traceability_matrix.md` covering 69 + 26 RFI items.
- `project_plan.md` (this file).
- `pyproject.toml` with pinned stack.
- `docker-compose.yaml` (PostgreSQL 16 + backend + frontend dev).
- `harness/` first contract test (Risk Calculation, RFI §27–35).
- `docs/adr/ADR-001-stack-pivot.md` recording v009→v010.
- `docs/adr/ADR-002-spec-driven-and-harness-first.md`.
- `specs/F1_risk_calculation.spec.md`.
- `.dev/.env.example`.

## F1 — Risk Calculation (RFI Part I §27–35, §46; Part II §2.2)

**Goal.** Two-component risk model: `risk = f(asset_value, residual_cyber_risk)`. Real-time recalculation, editable formula, dependency-aware, AI-disable-able, supplier-isolated, TTP-aware.

**Deliverables.**
- `backend/app/services/risk/engine.py` — `compute_risk(vuln, state) → RiskResult`.
- `backend/app/services/risk/formula.py` — pluggable weighted formula (default: cvss 0.4, epss 0.2, likelihood 0.15, impact 0.15, dependency 0.1).
- `backend/app/services/risk/dependencies.py` — graph traversal for `assetValue` propagation, capped at +30%.
- `backend/app/services/risk/safeguards.py` — coverage aggregation (Implemented=1.0, Partial=0.5, else=0).
- `backend/app/services/risk/ttp.py` — TTP→safeguard residual exposure.
- `backend/app/services/risk/suppliers.py` — `supplier_risk(sup) → 0..10`.
- `backend/app/services/risk/decisions.py` — ranking of vulns by `w_cvss*cvss + w_epss*epss + w_av*assetValue`.
- Methodology selector (MAGERIT / NIST RMF / COSO ERM / FAIR / NIST AI RMF) — strategy pattern.
- API: `POST /api/v1/risk/compute` (single vuln), `GET /api/v1/risk/heatmap` (full state).
- DB tables: `assets`, `vulnerabilities`, `safeguards`, `ttp_map`, `suppliers`, `risk_formula`, `risk_results` (denormalised cache).

**Acceptance gate.** All 9 tests in `harness/test_risk_calculation.py` green; <50 ms compute time per vuln @ N=10 000 vulns.

## F2 — Asset / Threat / Vulnerability ingestion (RFI Part I §13–20; Part II §2.4, §2.5)

**Goal.** API + connectors + flat-file CSV. STIX 2.1 for threats, CVSS+EPSS+KEV for vulns, CMDB-shaped assets, SBOM (CycloneDX, SPDX) for supply chain.

**Deliverables.**
- Pluggable `IngestSource` interface.
- Built-in adapters: REST connector, CSV importer, STIX 2.1 bundle parser, CycloneDX 1.5 parser, SPDX 2.3 parser.
- Idempotency keys per source × external ID.
- `POST /api/v1/ingest/{source}/run` endpoint.
- Air-gap: connector outbound URL allow-list checked on every run.

## F3 — Compliance frameworks (RFI Part I §21–26; Part II §1.5)

**Goal.** Catalog + profile model. Bundled: NIST CSF 2.0, NIST 800-53 r5, ISO 27001:2022, ENS, CSA CCM v4. Custom catalogue creation. NATO directives bundled (AC/322-D/0048-REV3, 0030-REV6, (2021)0032 REV1, (2019)0038 INV).

**Deliverables.**
- OSCAL catalogue / profile loader.
- Cross-walk graph between catalogues (a single evidence record can satisfy controls in N catalogues — RFI §3.6).
- Live-status reducer: control status = aggregate(safeguards.status, evidence.status, last_test).

## F4 — Supplier / TTP scoring (RFI §33, §36)

- Supplier model with criticality, CVE count, SBOM-verified flag, years active.
- TTP model (MITRE ATT&CK alignment) with mitigation→safeguard mapping.
- `supplier_risk` and `ttp_residual` exposed as standalone APIs *and* fed into `compute_risk`.

## F5 — IAM (RFI §37–41; Part II §1.4)

- RBAC matrix (roles × actions × resource scopes).
- AAA via OIDC + SAML 2.0; SSO with one or more IdPs (Entra ID, Keycloak, ADFS).
- MFA enforced per role; MFA bypass disable-able only by `Security Admin`.
- Identity federation across separated security domains (RFI §57 + §40).

## F6 — Customization (RFI §42–45)

- Custom field schema (Pydantic `ConfigDict(extra='allow')` validated against per-tenant JSON Schema).
- Asset graph: essential vs supporting; `dependsOn` directed edges; environment tag (cloud / on-prem).
- Interconnection objects (CIS↔CIS) with their own controls and residual risk (RFI §45).

## F7 — STANAG labelling (RFI §47)

- Every information object carries a STANAG 4774 label and an ADatP-4778 binding.
- Label is part of the Pydantic base model; persistence rejects rows without a valid label.
- Reports embed labels in headers/footers (also drives RFI §55 & §49).

## F8 — Reports & KPIs (RFI §48–55, §50, §51)

- Templates: Word (`docxtpl`), Excel (`openpyxl`), PDF (WeasyPrint).
- Spell/grammar via offline LanguageTool (RFI §48 — must be air-gap-capable).
- KPI catalogue (e.g. control-coverage %, mean residual risk, expiring safeguards).
- Threshold-driven alerts (30 / 60-day expiration warnings → email/webhook in air-gap or in-app banner).

## F9 — Workflow & sign-off (RFI §56)

- Document versioning (PostgreSQL temporal tables).
- Threaded comments per object (`comment_thread` table, polymorphic FK).
- Formal sign-off: digital signature + clearance-gated approver chain.

## F10 — UI dashboards (RFI §57–60)

- React + Vite; clientless web (no plugin / no Java).
- Per-role dashboard sets, configurable widget grid.
- Real-time refresh via WebSocket / SSE on `risk_results` change events.

## F11 — Scalability validation (RFI §61)

- Load harness with synthetic 5 M assets / 5 K controls / 100 K vulns.
- Compute-risk latency p95 ≤ 50 ms / vuln; heat-map render ≤ 2 s.
- DB partitioning by asset class + time-window for `risk_results`.

## F12 — OSCAL native I/O (RFI §1.1–1.3, §3.3, §3.6)

- OSCAL 1.1.2: catalogue, profile, component-definition, SSP, assessment-plan, assessment-results.
- Validation against NIST OSCAL JSON Schema on import.
- Round-trip fidelity test: import → DB → export ⇒ byte-stable for the canonicalised form.

## F13 — Cloud-risk extras (RFI §2.1, §2.3, §2.5)

- Streaming risk via Kafka or Redis Streams (configurable, defaults to Postgres LISTEN/NOTIFY in minimal deploys).
- Local LLM inference (Ollama / llama.cpp) with disable switch (RFI §31).
- SBOM-driven supplier vulnerability scoring (joins F2 + F4).

## F14 — Compliance-as-code (RFI §3.1–3.6)

- API-first evidence (RFI §3.1): every check accepts evidence via REST upload.
- `grcctl` CLI (RFI §3.2).
- OPA/Rego ingestion for external policy checks (RFI §3.5).
- Webhook-driven auto-remediation (RFI §3.4).
- GitOps loop for policy sync (RFI §1.3).

## F15 — Deployment, air-gap, HA (RFI §9–12; Part II §4.1–4.4)

- Docker Compose (dev) → Helm chart (prod, AKS/EKS).
- Local license server image (RFI §10).
- One-way sync agent (Internet → air-gap), packet-level allow-list (RFI §12).
- Active-active PostgreSQL via Patroni; backend N+1 deployment behind load balancer.
- Manual patching workflow with cryptographic-signed bundles (RFI §11).

## Quality gates (per feature, before marking done)

| Gate | How |
|---|---|
| Spec exists | `specs/F<N>_*.spec.md` committed |
| Harness exists | `harness/test_<feature>.py` references the spec |
| Tests green | `pytest harness/ -k <feature>` ⇒ 0 failures |
| Type-clean | `pyright backend/` ⇒ 0 errors |
| Lint clean | `ruff check` ⇒ 0 errors |
| Schema published | OpenAPI delta in `docs/schemas/` |
| ADR if architectural | `docs/adr/ADR-NNN-*.md` if a binding decision was made |
| Air-gap re-verified | `pytest harness/test_no_egress.py` still green |

## Out of scope (this build)

- Mobile native apps. Clientless web (RFI §57) only.
- Embedded LLM training. Inference only (RFI §2.3, §31).
- Hardware HSM integration. Software KMS targeted; HSM left as F-future.
