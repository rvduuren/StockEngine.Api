# Glossary map

StockEngine spans this HTTP API repository and the **Warehouse.StockEngine** library. Use the glossary for the context you are working in; do not mix auth vocabulary into warehouse specs (or the reverse).

| Context | Glossary | Covers |
| -------- | -------- | ------ |
| **StockEngine API** (this repo) | [`GLOSSARY.md`](./GLOSSARY.md) | Sign-in, access and refresh tokens, roles, provisioned users |
| **Warehouse.StockEngine** (NuGet / library repo) | [GLOSSARY.md on rvduuren/StockEngine](https://github.com/rvduuren/StockEngine/blob/main/GLOSSARY.md) | Master data, stock locations, inventory mutations, inbound/outbound workflows |

System-wide persistence and migration choices for the shared database are in [`docs/adr/0003-shared-mariadb-wms-nuget.md`](./docs/adr/0003-shared-mariadb-wms-nuget.md).
