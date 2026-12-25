# ADR-0003: Shared MariaDB with Warehouse.StockEngine NuGet

## Status

Accepted

## Context

StockEngine.Api signs users in with ASP.NET Core Identity on MariaDB (ADR-0001). Warehouse inventory and workflows ship in **Warehouse.StockEngine** NuGet packages (Dapper, embedded SQL migrations). Operators need **one** database connection (`ConnectionStrings:Default`) holding both auth and WMS tables. The Api host must apply schema from both worlds without duplicating WMS DDL or introducing a second persistence model for warehouse tables.

## Decision

- Use a **single MariaDB database** for Identity and WMS; both use **`ConnectionStrings:Default`**.
- **Auth schema**: **EF Core** + **`ApplicationDbContext`** + Oracle **`MySql.EntityFrameworkCore`**, with **`MariaDbMySqlHistoryRepository`** per ADR-0001. Migration history lives in **`__EFMigrationsHistory`**.
- **WMS schema**: **No** WMS **DbContext** or EF migrations in StockEngine.Api. Apply DDL via the library’s **`IDatabaseMigrator`** (embedded SQL in **Warehouse.StockEngine.MariaDb**). Migration history lives in **`schema_migrations`**.
- **Startup order** in **`PrepareDatabaseAsync`**: (1) **`ApplicationDbContext.Database.MigrateAsync()`**, (2) **`IDatabaseMigrator.MigrateAsync()`**. If either fails, startup fails. **Development** always runs both. Outside Development, **`Database:ApplyMigrationsOnStartup`** gates **both** migrators (same flag; no separate WMS switch).
- **DI**: Register **`AddMariaDbStockEngine`** with the same connection string factory as Identity so future endpoints can resolve **`IStockEngine`** without reconfiguration.
- **Packages**: Reference **Warehouse.StockEngine.Core** and **Warehouse.StockEngine.MariaDb** at the **same version**; upgrade **Core** and **MariaDb** together (lockstep).
- **Audit identity on stock commands (v1 convention)**: When warehouse APIs record who performed an action, persist **`user_id`** as an opaque string (typically **`ApplicationUser.Id.ToString()`** from the JWT). **No** foreign key from WMS tables to Identity **`AspNetUsers`** in this phase—auth and inventory schemas stay loosely coupled at the database layer.

## Consequences

- Deploy and local runbooks must account for **two** migration systems; **`dotnet ef database update`** alone does **not** apply WMS schema.
- WMS DDL changes ship in **Warehouse.StockEngine.MariaDb** releases; Api bumps that package (with **Core**) to pick up new SQL.
- Integration tests and Development hosts prove both histories exist (**`__EFMigrationsHistory`** and **`schema_migrations`**) on the shared database.
- Future warehouse HTTP endpoints can share MariaDB and JWT identity without merging EF models into the WMS library.

## Alternatives considered

- **WMS EF DbContext in Api**: rejected; duplicates schema ownership and drifts from the library’s embedded SQL migrator.
- **Separate databases for auth and WMS**: rejected for v1; operators would manage two connections and cross-db concerns without benefit at current scale.
- **FK from WMS `user_id` to Identity**: rejected for v1; opaque string keeps packages independent and matches audit columns in shipped WMS SQL.
