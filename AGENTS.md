## Agent skills

### Repo phase

Current milestone is the **auth API** with **Warehouse.StockEngine** host wiring (shared MariaDB): start with [`README.md`](./README.md), [`GLOSSARY-MAP.md`](./GLOSSARY-MAP.md) (auth in [`GLOSSARY.md`](./GLOSSARY.md)), [`docs/adr/0001-identity-mariadb-rotating-refresh.md`](./docs/adr/0001-identity-mariadb-rotating-refresh.md), and [`docs/adr/0003-shared-mariadb-wms-nuget.md`](./docs/adr/0003-shared-mariadb-wms-nuget.md). Host registration types are named on the glossary map. Warehouse HTTP routes and in-repo Dapper inventory work apply only when those modules exist here; WMS schema and engine types ship via NuGet.

### Ticket truth

When implementing a GitHub issue, resolve acceptance criteria in this order: **child issue body** → **parent** (`Part of #n` in the body) → **relevant ADRs** → **README** operational sections. If they conflict, parent + ADRs + README win; comment on the issue before large refactors.

### Issue tracker

GitHub Issues on `rvduuren/StockEngine.Api` (via `gh` CLI). See `docs/agents/issue-tracker.md`.

### Triage labels

Five canonical triage roles; label strings match role names on GitHub. See `docs/agents/triage-labels.md`.

### Domain docs

[`GLOSSARY-MAP.md`](./GLOSSARY-MAP.md) at the repo root (auth `GLOSSARY.md` here; warehouse glossary in **Warehouse.StockEngine**). System ADRs in `docs/adr/`. See `docs/agents/domain.md`.
