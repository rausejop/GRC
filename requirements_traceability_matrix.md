# Requirements Traceability Matrix — RFI-07119-GRC

Source: `RFI-07119.pdf` (NCIA/ACQ/2026/07119, dated 7 May 2026, response due **29 May 2026 12:00 CET**).
Scope: every RFI question in Part I (1–69) and Part II (1.1–6.4) mapped to the v010 feature, the spec file that will own it, and the harness test that validates it.

Status legend: `[ ]` not started · `[~]` harness drafted · `[x]` implemented & green.

## Part I — General requirements

### Approval & Commercial (1–8)

| RFI | Domain | Question (short)                                                  | v010 Module          | Spec                              | Harness                          | Status |
|-----|--------|-------------------------------------------------------------------|----------------------|-----------------------------------|----------------------------------|--------|
| 1   | Cert   | Tool approved/certified by any NATO nation?                       | governance/registry  | F_compliance_evidence.spec.md     | test_compliance_evidence.py      | [ ]    |
| 2   | Comm   | Public-sector / defence references currently using COTS?          | (proposal narrative) | —                                 | —                                | [ ]    |
| 3   | Comm   | Procurement / licensing model (perpetual / subscription / scaling)| billing/license      | F_licensing.spec.md               | test_licensing.py                | [ ]    |
| 4   | Comm   | ROM 5-yr cost: 500 nominal / 200 concurrent / 1 M assets          | (proposal narrative) | —                                 | —                                | [ ]    |
| 5   | Comm   | ROM initial install / integration / O&M 5-yr                      | (proposal narrative) | —                                 | —                                | [ ]    |
| 6   | Comm   | ROM updates / upgrades / lifecycle / OS migration                 | (proposal narrative) | —                                 | —                                | [ ]    |
| 7   | Comm   | License activation works without Internet                         | billing/license      | F_licensing.spec.md               | test_offline_license.py          | [ ]    |
| 8   | Supp   | Customer support hours / TZ / 24×7                                | (SLA narrative)      | —                                 | —                                | [ ]    |

### Installation — air-gap (9–12)

| RFI | Subdomain         | Question                                                | v010 Module             | Spec                            | Harness                       | Status |
|-----|-------------------|---------------------------------------------------------|-------------------------|---------------------------------|-------------------------------|--------|
| 9   | Installation      | Install + use on-prem without active Internet           | deploy/helm + deploy/compose.airgap.yaml | F15_deploy.spec.md   | test_airgap_values_set_network_policy, test_helm_chart_required_files_present | [x]    |
| 10  | Installation      | Standalone air-gap (local license server, no egress)    | deploy/helm/networkpolicy | F15_deploy.spec.md            | test_airgap_values_set_network_policy, test_postgres_embedded_blocked_when_airgap_enabled | [~] (NetworkPolicy denies egress; license server is operational, out of code scope) |
| 11  | Installation      | Patches manual, no auto-push, no Internet               | services/airgap/{signing,bundle,applier} | F15b_airgap_patch_pipeline.spec.md | test_airgap_signing, test_airgap_bundle, test_airgap_applier | [x]    |
| 12  | Installation      | Two-instance one-way sync (Internet → air-gap)          | services/airgap/sync_agent + scripts/{build,apply}_patch_bundle.py | F15b_airgap_patch_pipeline.spec.md | test_airgap_sync_agent, test_airgap_applier | [x]    |

### Dynamic data inputs (13–20)

| RFI | Subdomain   | Question                                               | v010 Module             | Spec                          | Harness                       | Status |
|-----|-------------|--------------------------------------------------------|-------------------------|-------------------------------|-------------------------------|--------|
| 13  | Ingest      | API/connector ingestion, dynamic update                | ingest/connectors · api/v1/ingest | F2_ingest.spec.md             | test_rfi_13_rest_connector_allowlist, test_csv_assets_endpoint, test_stix_endpoint_persists_ttp_map | [x]    |
| 14  | Ingest      | Asset definition + criticality (CMDB / BMC Hellix)     | ingest/csv_importer     | F2_ingest.spec.md             | test_rfi_14_asset_classification_required | [x]    |
| 15  | Ingest      | Threats info                                           | ingest/stix             | F2_ingest.spec.md             | test_rfi_15_stix_bundle_threats | [x]    |
| 16  | Ingest      | Vulnerabilities info                                   | ingest/csv_importer     | F2_ingest.spec.md             | test_rfi_16_vulnerabilities_csv_parse | [x]    |
| 17  | Ingest      | Implementation of safeguards                           | ingest/csv_importer     | F2_ingest.spec.md             | test_rfi_17_safeguards_csv_parse | [x]    |
| 18  | Ingest      | Third-party / customer APIs                            | ingest/connectors · api/v1/ingest | F2_ingest.spec.md             | test_rfi_13_rest_connector_allowlist, test_stix_endpoint_persists_ttp_map | [x]    |
| 19  | Ingest      | Customizable APIs for data collection                  | ingest/base · api/v1/ingest | F2_ingest.spec.md             | test_rfi_19_idempotency_key_attached, test_csv_upload_is_idempotent | [x]    |
| 20  | Ingest      | Flat file (.csv) ingestion                             | ingest/csv_importer     | F2_ingest.spec.md             | test_rfi_20_assets_csv_parse  | [x]    |

### Security frameworks & policy compliance (21–26)

| RFI | Subdomain | Question                                                                                                | v010 Module          | Spec                          | Harness                     | Status |
|-----|-----------|---------------------------------------------------------------------------------------------------------|----------------------|-------------------------------|-----------------------------|--------|
| 21  | Frameworks| Compliance checks against frameworks                                                                    | compliance/* · api/v1/compliance | F3_compliance.spec.md | test_list_frameworks_endpoint, test_get_controls_endpoint | [x]    |
| 22  | Frameworks| NIST CSF / NIST 800-53                                                                                  | compliance/loader · data/frameworks/nist_*.json | F3_compliance.spec.md | test_load_oscal_nist_csf | [x] (sampled — full r5 baseline-moderate drop-in) |
| 23  | Frameworks| ISO 27001                                                                                               | compliance/loader · data/frameworks/iso_27001_2022.json | F3_compliance.spec.md | test_load_oscal_iso_27001 | [x] (sampled — full Annex A drop-in) |
| 24  | Frameworks| Other frameworks (ENS, CSA CCM, …)                                                                      | compliance/loader · data/frameworks/{ens,csa_ccm_v4}.json | F3_compliance.spec.md | test_load_bundled_registry_covers_six_frameworks | [x] (sampled) |
| 25  | Frameworks| Add custom regulatory requirements as safeguards (data-source or manual)                                | compliance/loader · api/v1/compliance | F3_compliance.spec.md | test_post_custom_catalogue_uploads | [x]    |
| 26  | NATO      | NATO directives integrated: AC/322-D/0048-REV3, 0030-REV6, (2021)0032 REV1, (2019)0038 (INV)            | compliance/loader · data/frameworks/ac322_*.json | F3_compliance.spec.md | test_load_custom_nato_directive | [~] (sampled AC/322-D/0030-REV6; other directives drop in as same shape) |
| 26b | Frameworks| "Live" policy compliance assessment (dynamic update)                                                    | compliance/aggregator | F3_compliance.spec.md | test_control_status_aggregator_*, test_evidence_added_changes_control_status_live | [x]    |

### Risk calculation (27–35) — **F1, first harness**

| RFI | Subdomain         | Question                                                                  | v010 Module           | Spec                              | Harness                          | Status |
|-----|-------------------|---------------------------------------------------------------------------|-----------------------|-----------------------------------|----------------------------------|--------|
| 27  | Risk Calculation  | Risk value updated dynamically / real-time on inputs                      | risk/engine           | F1_risk_calculation.spec.md       | test_rfi_27_realtime_recalc      | [x]    |
| 28  | Risk Calculation  | Asset dependencies → dynamic risk (k8s↔Docker, IaaS↔SaaS)                | risk/dependencies     | F1_risk_calculation.spec.md       | test_rfi_28_dependency_propagation | [x]  |
| 29  | Risk Calculation  | How is risk calculated and weighted                                       | risk/formula          | F1_risk_calculation.spec.md       | test_rfi_29_weighted_calculation | [x]    |
| 30  | Risk Calculation  | Formula editable / re-weightable                                          | risk/formula          | F1_risk_calculation.spec.md       | test_rfi_30_formula_editable     | [x]    |
| 31  | Risk Calculation  | If AI is implemented, can it be disabled                                  | risk/engine           | F1_risk_calculation.spec.md       | test_rfi_31_ai_can_be_disabled   | [x]    |
| 32  | Risk Calculation  | Third-party risks added & tracked individually                            | risk/suppliers        | F1_risk_calculation.spec.md       | test_rfi_32_supplier_isolated    | [x]    |
| 33  | Risk Calculation  | TTP→control mapping for residual risk                                     | risk/ttp              | F1_risk_calculation.spec.md       | test_rfi_33_ttp_residual         | [x]    |
| 34  | Risk Calculation  | Decision-driving on highest risk; criteria customizable                   | risk/decisions        | F1_risk_calculation.spec.md       | test_rfi_34_decision_ordering    | [x]    |
| 35  | Risk Calculation  | Two-component model: asset value × residual cyber risk                    | risk/engine           | F1_risk_calculation.spec.md       | test_rfi_35_two_component_model  | [x]    |

### Supply chain, AAA, customization (36–46)

| RFI | Subdomain   | Question                                                                                                                   | v010 Module       | Spec                              | Harness                       | Status |
|-----|-------------|----------------------------------------------------------------------------------------------------------------------------|-------------------|-----------------------------------|-------------------------------|--------|
| 36  | Risk        | Third-party / supplier scoring system, supply-chain                                                                        | risk/suppliers    | F1_risk_calculation.spec.md       | test_rfi_32_supplier_isolated | [x]    |
| 37  | AAA         | Access control (RBAC?)                                                                                                     | iam/rbac · api/v1/iam | F5_iam.spec.md                | test_rbac_*, test_seed_roles_creates_six_bundled_roles, test_user_create_requires_user_create_permission, test_role_binding_grants_permission_live | [x]    |
| 38  | AAA         | AAA implementation                                                                                                         | iam/auth · api/v1/auth | F5_iam.spec.md               | test_password_hash_*, test_jwt_*, test_login_*, test_me_*       | [x]    |
| 39  | AAA         | SSO with one or more IdPs                                                                                                  | iam/oidc · iam/saml · iam/xmldsig · api/v1/auth | F5_iam.spec.md (F5c)                    | test_oidc_*, test_saml_*, test_iam_xmldsig (signxml-based XML-DSig verification, ADR-007) | [x]    |
| 40  | AAA         | Cross-system integration / federation                                                                                      | iam/oidc · iam/saml · iam/entra | F5_iam.spec.md                    | test_oidc_*, test_saml_*, test_entra_*    | [x]    |
| 41  | AAA         | MFA capable                                                                                                                | iam/mfa · api/v1/auth | F5_iam.spec.md                | test_totp_*, test_login_requires_mfa_when_enrolled, test_mfa_enroll_flow | [x]    |
| 42  | Customize   | Tailoring of collected info / additional fields                                                                            | model/custom      | F_custom_model.spec.md            | test_custom_fields.py         | [ ]    |
| 43  | Customize   | Define essential vs supporting assets, dependency graph                                                                    | services/asset_graph · api/v1/asset-graph         | F13_asset_graph.spec.md           | test_asset_graph (15 tests covering build, cycle detection, BFS traversal, essential identification, impact propagation) | [x]    |
| 44  | Customize   | Cloud + on-prem mapping with environment-specific safeguards                                                               | services/asset_graph + asset_link.link_kind (network/api/data-plane/control-plane/share/trust/physical) | F13_asset_graph.spec.md | test_asset_graph + test_asset_links | [~] (link kinds model on/cloud paths; topology-aware safeguards still per-asset) |
| 45  | Customize   | Risk on interconnections (CIS↔CIS), specific controls/threats per link                                                     | services/asset_graph/links · db/models/asset_link · api/v1/asset-graph/links | F13_asset_graph.spec.md (F13b) | test_asset_links (16 tests covering CHECK constraints, cascade delete, per-link risk scoring, endpoint round-trip) | [x]    |
| 46  | Risk        | Methodology base: MAGERIT / NIST RMF / COSO ERM / FAIR / NIST AI RMF                                                       | risk/formula      | F1_risk_calculation.spec.md       | test_rfi_46_methodology_metadata | [x]    |

### NATO labelling, reporting, KPIs (47–55)

| RFI | Subdomain     | Question                                                                                                | v010 Module       | Spec                          | Harness                       | Status |
|-----|---------------|---------------------------------------------------------------------------------------------------------|-------------------|-------------------------------|-------------------------------|--------|
| 47  | NATO          | Confidentiality labelling per STANAG 4774 / ADatP-4778, maintained on create/modify                     | ingest/labels · db/models/asset | F2_ingest.spec.md             | test_rfi_14_asset_classification_required, test_asset_empty_classification_rejected, test_csv_with_bad_classification_returns_errors_not_persists | [~] (label enforced on ingest + DB CHECK; report headers/footers pending in F8) |
| 48  | Reporting     | Spelling/grammar checks, rich-text report editing                                                       | services/reporting/spellcheck · api/v1/reports/spell-check | F8_reporting.spec.md (F8c) | test_reporting_spellcheck (6 tests: missing-LT raises, fake-matcher normalises, endpoint round-trip / 503 / 422 / 401) | [~] (LanguageTool wired offline; jar staged by operator; rich-text editor still external) |
| 49  | Reporting     | Outputs from inputs, preserve format (URLs etc.)                                                        | reporting/{excel,word,pdf} · api/v1/reports | F8_reporting.spec.md (F8a+F8b+F8c) | test_reporting_api · test_reporting_word · test_reporting_pdf | [x] (Excel + Word + PDF all emit Evidence URL as-is; PDF endpoint returns 503 cleanly when native libs absent) |
| 50  | KPI           | Current KPIs/KRIs and customizability                                                                   | reporting/kpi · api/v1/kpis | F8_reporting.spec.md (F8a)    | test_reporting_kpi · test_reporting_api::test_kpi_endpoint_live | [x]    |
| 51  | KPI           | KPI/KRI alerts (e.g. 30/60-day expiration warnings)                                                     | reporting/alerts · api/v1/alerts · valid_until columns | F8_reporting.spec.md (F8a) | test_reporting_alerts | [x]    |
| 52  | Data res.     | On-prem data residency: tool library local vs cloud DC                                                  | deploy/storage    | F_airgap.spec.md              | test_data_residency.py        | [ ]    |
| 53  | UX            | Help / FAQ implementation breadth                                                                       | ui/help           | F_help.spec.md                | test_help_index.py            | [ ]    |
| 54  | Templates     | Reusable templates: threats, asset groups, IT building blocks                                           | services/templates · api/v1/templates · 4 bundled JSON templates | F16_template_library.spec.md  | test_templates (16 tests covering CHECK constraints, kind dispatcher, idempotent materialisation, bundled-load) | [x]    |
| 55  | Reporting     | Multiple report formats (Word, Excel, PDF), manual + automated, alert-on-threshold                      | reporting/{excel,word,pdf} · reporting/alerts · services/scheduling · api/v1/reports | F8_reporting.spec.md (F8a+F8b+F8c) | test_reporting_api · test_reporting_word · test_reporting_pdf · test_reporting_alerts · test_scheduler | [x]    |

### Workflow, UI, scalability, training (56–66)

| RFI | Subdomain     | Question                                                                                                | v010 Module       | Spec                          | Harness                       | Status |
|-----|---------------|---------------------------------------------------------------------------------------------------------|-------------------|-------------------------------|-------------------------------|--------|
| 56  | Workflow      | Doc versioning + threaded comments + sign-off / risk acceptance                                         | services/workflow · db/models/{workflow_chain,workflow_step,workflow_comment} · api/v1/workflows | F18_workflow_signoff.spec.md  | test_workflow (19 tests covering chain lifecycle, ordered approvals, reject short-circuit, threaded comments, cascade delete) | [x]    |
| 57  | UI            | Clientless web access from separated domains, identity federation                                       | frontend/ (Vite + React 18 + TypeScript SPA) · F5b federation | F10_ui.spec.md (F10a) | frontend vitest suite (api-client, components, pages) + F5b backend tests | [x]    |
| 58  | UI            | Dashboard configurable per data scope and access role                                                   | api/v1/dashboards · frontend/src/landing.ts · SavedDashboards | F10_ui.spec.md (F10c)         | test_dashboards_api · landing.test · saved-dashboards.test    | [x]    |
| 59  | UI            | Multiple configurable dashboards                                                                        | api/v1/dashboards · frontend/components/SavedDashboards       | F10_ui.spec.md (F10c)         | test_dashboards_api::test_set_default_unsets_other_defaults   | [x]    |
| 60  | UI            | Real-time dashboard refresh                                                                             | services/events · api/v1/events · frontend/hooks/useEventStream | F10_ui.spec.md (F10b) | test_events_bus · test_events_api · frontend useEventStream.test | [x]    |
| 61  | Scale         | Compute scaling for 1–5 M assets, 1–5 K controls                                                        | services/scale (synthetic generator + benchmark) · ADR-003 partitioning | F11_scalability.spec.md (F11a) | test_scale (p95 = 1.83 ms vs 50 ms target, 27× headroom on aiosqlite; F11b validates on Postgres) | [x]    |
| 62  | Training      | Manuals & docs (install / customize / admin / use)                                                      | docs/manuals      | F_training.spec.md            | —                             | [ ]    |
| 63  | Training      | In-person training for install + pre-recorded for admin & use                                           | training/program  | F_training.spec.md            | —                             | [ ]    |
| 64  | Support       | Working hours vs 24×7                                                                                   | (SLA narrative)   | —                             | —                             | [ ]    |
| 65  | Support       | NATO-nation-only personnel for technical support                                                        | (HR narrative)    | —                             | —                             | [ ]    |
| 66  | Support       | NATO security clearance level of personnel                                                              | (HR narrative)    | —                             | —                             | [ ]    |

### Free-form (67–69)

| RFI | Section            | Item                                                          | Treatment                       |
|-----|--------------------|---------------------------------------------------------------|---------------------------------|
| 67  | Additional features| Extra capabilities not addressed above                        | proposal addendum               |
| 68  | Feedback           | Improvements to RFI                                           | proposal addendum               |
| 69  | Concerns           | Risks / barriers / mitigation                                 | proposal addendum               |

## Part II — Cloud-specific requirements

### 1. Governance

| RFI  | Domain     | Subdomain                       | Question                                                          | v010 Module           | Spec                          | Harness                       | Status |
|------|------------|---------------------------------|-------------------------------------------------------------------|-----------------------|-------------------------------|-------------------------------|--------|
| 1.1  | Standards  | NIST OSCAL Framework Portability| Native OSCAL for catalogues + profiles export                     | oscal/{exporter,profile,canonical} · api/v1/oscal | F12_oscal.spec.md | test_catalogue_export_emits_oscal_shape, test_catalogue_export_round_trip_structural, test_profile_generation_subset_of_controls | [x]    |
| 1.2  | Governance | Digital TPRM                    | Ingest vendor OSCAL component definition                          | oscal/component_definition · api/v1/oscal | F12_oscal.spec.md | test_component_definition_ingest_extracts_control_ids, test_component_definition_round_trip_persisted | [x]    |
| 1.3  | Governance | Policy Sync                     | GitOps workflow for policies                                      | services/regops/gitops · api/v1/regops/gitops/sync | F14_regops.spec.md (F14a) | test_regops_gitops (sync pulls via injected fetcher, air-gap blocks without fetcher) | [x]    |
| 1.4  | Governance | Identity Mapping                | RBAC synced with Entra ID                                         | iam/entra · api/v1/iam | F5_iam.spec.md                | test_entra_sync_*, test_entra_sync_endpoint_admin_only, test_entra_sync_maps_groups_to_roles | [x]    |
| 1.5  | Standards  | CSA CCM                         | CSA Cloud Controls Matrix support                                 | compliance/loader · data/frameworks/csa_ccm_v4.json | F3_compliance.spec.md | test_load_bundled_registry_covers_six_frameworks | [x] (sampled) |

### 2. Risk

| RFI  | Subdomain                  | Question                                                          | v010 Module          | Spec                          | Harness                       | Status |
|------|----------------------------|-------------------------------------------------------------------|----------------------|-------------------------------|-------------------------------|--------|
| 2.1  | Continuous Monitoring      | Live vulnerability telemetry → risk score                         | risk/streaming       | F_streaming_risk.spec.md      | test_streaming_risk.py        | [ ]    |
| 2.2  | Impact Analysis            | Graph-based control inheritance                                   | services/asset_graph + services/asset_graph/links + services/risk | F1_risk_calculation.spec.md + F13_asset_graph.spec.md | test_asset_graph + test_asset_links (15+16 tests, transitive impact + per-link interconnect risk) | [x]    |
| 2.3  | AI/ML Assessment           | AI/ML for suggestions, on-prem/private LLM                        | ai/local             | F_ai.spec.md                  | test_local_llm_inference.py   | [ ]    |
| 2.4  | Threat Model Link          | Ingest threat models via API                                      | ingest/stix          | F2_ingest.spec.md             | test_rfi_24_stix_vulnerabilities | [x]    |
| 2.5  | Software Bill of Materials | Ingest SBOM (CycloneDX/SPDX) for supply-chain risk                | ingest/sbom          | F2_ingest.spec.md             | test_rfi_25_cyclonedx_components, test_rfi_25_spdx_packages, test_rfi_25_supplier_dedup | [x]    |

### 3. Compliance

| RFI  | Subdomain          | Question                                                          | v010 Module          | Spec                          | Harness                       | Status |
|------|--------------------|-------------------------------------------------------------------|----------------------|-------------------------------|-------------------------------|--------|
| 3.1  | API-First Evidence | Every check satisfied via API-driven evidence upload              | api/v1/compliance (POST /evidence) · F10c EvidencePage SPA | F3_compliance.spec.md | test_compliance (POST evidence + crosswalk via REST; the SPA is a thin wrapper, the API is canonical) | [x]    |
| 3.2  | CLI for Engineers  | Vendor CLI for developers                                         | cli/grcctl           | F_cli.spec.md                 | test_cli_smoke.py             | [ ]    |
| 3.3  | Digital SSP        | Real-time System Security Plan generation (OSCAL SSP)             | oscal/ssp · api/v1/oscal | F12_oscal.spec.md         | test_ssp_generation_multi_framework, test_ssp_includes_classification_high_water_mark | [x]    |
| 3.4  | Auto-Remediation   | Webhook-triggered remediation on drift                            | regops/{webhooks,runbooks,dispatcher} | F14_regops.spec.md   | test_regops_runbooks, test_regops_dispatch        | [x]    |
| 3.5  | OPA / Rego         | OPA Rego policy check ingestion + display + in-process evaluation | regops/{opa,opa_subprocess} | F14_regops.spec.md     | test_regops_opa, test_regops_opa_subprocess       | [x]    |
| 3.6  | Multi-framework    | Cross-walk one evidence record to many frameworks                 | api/v1/compliance · db/models/evidence_link | F3_compliance.spec.md | test_post_evidence_crosswalk | [x]    |

### 4. Deployment & Architecture

| RFI  | Subdomain         | Question                                                          | v010 Module          | Spec                          | Harness                       | Status |
|------|-------------------|-------------------------------------------------------------------|----------------------|-------------------------------|-------------------------------|--------|
| 4.1  | Self-Hosting / PaaS| Helm/Containers on internal Kubernetes (AKS/EKS)                 | deploy/helm/ncia-ugrc | F15_deploy.spec.md           | test_helm_chart_required_files_present, test_helm_chart_yaml_files_parse, test_helm_template_renders_dev_values | [x]    |
| 4.2  | Air-Gap Capability| Function entirely without outbound Internet                       | ingest/connectors · deploy/helm/networkpolicy + compose.airgap.yaml | F2_ingest.spec.md · F15_deploy.spec.md | test_rfi_13_rest_connector_no_http_import, test_backend_source_has_no_outbound_http_imports, test_backend_source_has_no_top_level_egress_calls, test_airgap_values_set_network_policy | [x]    |
| 4.3  | Database Ownership| Full ownership + direct DB access                                 | db/* · alembic/ · deploy/helm | F2_ingest.spec.md · F15_deploy.spec.md | test_asset_persists_and_round_trips, test_full_pipeline_parity_with_canonical, test_postgres_embedded_blocked_when_airgap_enabled | [x] (chart parameterises external/patroni; Postgres-on-Postgres integration in F11b) |
| 4.4  | High Availability | Active-active clustering                                          | deploy/helm/values-ha.yaml | F15_deploy.spec.md      | test_ha_values_set_three_backend_replicas | [~] (backend/frontend HA + HPA; Patroni Postgres operator in F15b) |

### 5. Licensing & Cost / 6. Training & Support

| RFI  | Subdomain          | Question                                                | Treatment                |
|------|--------------------|---------------------------------------------------------|--------------------------|
| 5.1  | Unit of Measure    | Asset-based vs user-based                               | proposal narrative       |
| 5.2  | API Usage Fees     | Extra fees / rate limits for API calls                  | proposal narrative       |
| 5.3  | Price Protection   | Annual cap clause                                       | proposal narrative       |
| 5.4  | Exit Strategy      | Data portability clause                                 | proposal narrative       |
| 6.1  | Developer Support  | Engineering-level access                                | proposal narrative       |
| 6.2  | Certification Path | OSCAL architect / platform admin training              | proposal narrative       |
| 6.3  | SLA for Self-Hosted| SLA on connectivity bug fixes                           | proposal narrative       |
| 6.4  | Training Library   | Searchable Documentation-as-Code portal                 | docs/portal              |

## Cross-cutting controls (binding for every feature)

- **Air-gap.** All assets vendored in image, no runtime egress (RFI §9, §10, §11, §4.2).
- **DB ownership.** PostgreSQL schema published, exportable, no proprietary blob fields (RFI §4.3).
- **OSCAL native.** Catalogue/profile/component-definition/SSP I/O (RFI §1.1, §1.2, §3.3).
- **STANAG 4774/4778 labelling** present on every persisted information object (RFI §47).
- **No invented URLs.** Evidence with unverifiable source persisted as `status='SPECULATIVE'`, `reality≤30`.
- **NATO clearance gate** for support personnel (RFI §65, §66) — operational, not technical.
