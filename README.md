# StockEngine.Api

.NET 10 minimal API with JWT sign-in, rotating refresh tokens, role-based authorization, and Swagger in Development.

## Prerequisites

- [.NET 10 SDK](https://dotnet.microsoft.com/download)
- Docker (for local MariaDB)
- GitHub credentials for **Warehouse.StockEngine** NuGet packages (see below)

### Warehouse.StockEngine NuGet packages

This solution references **Warehouse.StockEngine.Core** and **Warehouse.StockEngine.MariaDb** (same version, currently **0.1.0**) from the [rvduuren GitHub Packages](https://github.com/users/rvduuren/packages) feed. The committed [`nuget.config`](./nuget.config) names that feed; it does **not** store passwords or PATs.

For local `dotnet restore`, add the feed to your user or machine NuGet config with a [personal access token](https://github.com/settings/tokens) that includes **`read:packages`**. Use the same source key as the committed config: **`github`**. If the **StockEngine** package repository is private, also grant **`repo`**.

```bash
dotnet nuget add source https://nuget.pkg.github.com/rvduuren/index.json \
  --name github \
  --username YOUR_GITHUB_USERNAME \
  --password YOUR_GITHUB_PAT \
  --store-password-in-clear-text
```

The committed [`nuget.config`](./nuget.config) authenticates **`github`** from the **`NUGET_AUTH_TOKEN`** environment variable. CI authenticates that same feed with the GitHub Actions workflow token and **`packages: read`**. A restore that succeeds only because a laptop already has user-level feed credentials is not CI proof.

To prove restore the way CI does, set **`NUGET_AUTH_TOKEN`** and run:

```bash
bash scripts/restore-ci.sh
```

That check uses only the repository NuGet configuration, ignores user-level feed credentials, and does not treat a populated package cache as success.

Always upgrade **Core** and **MariaDb** to the same package version.

## Run locally

```bash
docker compose up -d
dotnet tool restore
dotnet run --project src/StockEngine.Api
```

In **Development**, the host applies **both** schema migrators on startup: Identity (**EF Core**) and WMS (**`IDatabaseMigrator`** from **Warehouse.StockEngine.MariaDb**). You do not need a separate WMS migrate step for day-to-day work.

Optional: apply Identity schema manually before the first run:

```bash
dotnet ef database update --project src/StockEngine.Api
```

That command updates **Identity only** (`__EFMigrationsHistory`). It does **not** apply WMS SQL migrations (`schema_migrations`). After it, still run the API once in Development (or enable startup migrations below) so WMS schema is applied.

Swagger UI: [http://localhost:5088/swagger](http://localhost:5088/swagger) (Development only).

## Development users

| Email                | Password    | Role             |
| -------------------- | ----------- | ---------------- |
| `admin@localhost`    | `Admin123!` | Admin            |
| `manager@localhost`  | `Manager123!` | WarehouseManager |
| `picker@localhost`   | `Picker123!` | Picker           |
| `packer@localhost`   | `Packer123!` | Packer           |

There is **no** public registration endpoint. In v1, only Admins provision accounts (see below).

### Admin user provisioning

| Method | Route | Auth | Description |
| ------ | ----- | ---- | ----------- |
| `POST` | `/api/admin/users` | Admin | Create user with `email`, `password`, and `roles[]` |
| `PUT` | `/api/admin/users/{id}/roles` | Admin | Replace the user's entire role set |

**Roles (v1):** `Admin`, `WarehouseManager`, `Picker`, `Packer`. `Admin` must be the only role when assigned; other users need at least one of `WarehouseManager`, `Picker`, or `Packer`.

Successful create returns `201` with `{ id, email, roles }` and `Location: /api/admin/users/{id}` (password is not echoed). Duplicate email → `409`.

Provisioned users sign in with `POST /auth/sign-in` using the password set by the Admin.

When an Admin changes a user's roles, **active refresh tokens** for that user are revoked. Access tokens already issued may still work until they expire (short JWT lifetime). See [`docs/adr/0002-admin-provisioning.md`](./docs/adr/0002-admin-provisioning.md).

**Out of scope for v1:** Admin password reset, user list/detail, delete/deactivate, email invites, and self-service registration.

## Auth flow

1. `POST /auth/sign-in` with `{ "email", "password" }` → access + refresh tokens.
2. Call protected routes with `Authorization: Bearer {accessToken}`.
3. `POST /auth/refresh` with `{ "refreshToken" }` when the access token expires (returns a **new** refresh token).
4. `POST /auth/sign-out` with `{ "refreshToken" }` to revoke the refresh token.

## Sample endpoints

| Route                    | Auth        |
| ------------------------ | ----------- |
| `GET /api/health`        | Anonymous   |
| `GET /api/me`            | Authenticated |
| `GET /api/admin/dashboard` | Admin role |

## Configuration

`src/StockEngine.Api/appsettings.json` holds the MariaDB connection string and JWT settings. Override `Jwt:SigningKey` via user secrets or environment variables before production.

### Database migrations

One MariaDB database hosts **Identity** tables and **WMS** tables. Two migration systems apply to **`ConnectionStrings:Default`** (see [`docs/adr/0003-shared-mariadb-wms-nuget.md`](./docs/adr/0003-shared-mariadb-wms-nuget.md)):

| System | Mechanism | History table |
| ------ | --------- | ------------- |
| Sign-in / Identity | EF Core `ApplicationDbContext` | `__EFMigrationsHistory` |
| Warehouse schema | Library **`IDatabaseMigrator`** (embedded SQL in **Warehouse.StockEngine.MariaDb**) | `schema_migrations` |

**Development** always runs Identity migrate, then WMS migrate, then dev user seeding.

Outside Development, **neither** migrator runs on startup unless `Database:ApplyMigrationsOnStartup` is `true` (environment variable `Database__ApplyMigrationsOnStartup=true`). That single flag gates **both** EF and WMS preparation—the same rule as Development, without seeding.

Deploy without startup migrations:

1. Apply **Identity**: `dotnet ef database update --project src/StockEngine.Api`
2. Apply **WMS**: run the API (or your deploy job) once with `Database__ApplyMigrationsOnStartup=true` so **`IDatabaseMigrator`** runs, or rely on your platform always setting that flag during rollout.

WMS DDL is **not** managed with `dotnet ef migrations` or `dotnet ef database update`; it ships only in the **Warehouse.StockEngine.MariaDb** package. When upgrading warehouse schema, bump **Warehouse.StockEngine.Core** and **Warehouse.StockEngine.MariaDb** to the **same** new version in `StockEngine.Api.csproj`, restore, and run both migrators again.

Dev seeding (provisioned users) never runs outside Development.

## Tests

```bash
dotnet test StockEngine.slnx
```

The suite includes integration tests that start **MariaDB 11.4 via Testcontainers**. **Docker** must be available locally and in CI (GitHub Actions on `ubuntu-latest` runs the full suite). Unit tests (`TokenHasher`, `RefreshToken`) do not require Docker.

Domain vocabulary: [`GLOSSARY-MAP.md`](./GLOSSARY-MAP.md) (auth in [`GLOSSARY.md`](./GLOSSARY.md); warehouse terms in the **Warehouse.StockEngine** glossary). Auth stack: [`docs/adr/0001-identity-mariadb-rotating-refresh.md`](./docs/adr/0001-identity-mariadb-rotating-refresh.md). Admin provisioning: [`docs/adr/0002-admin-provisioning.md`](./docs/adr/0002-admin-provisioning.md). Shared MariaDB + WMS NuGet: [`docs/adr/0003-shared-mariadb-wms-nuget.md`](./docs/adr/0003-shared-mariadb-wms-nuget.md).
