# StockEngine.Api

.NET 10 minimal API with JWT sign-in, rotating refresh tokens, role-based authorization, and Swagger in Development.

## Prerequisites

- [.NET 10 SDK](https://dotnet.microsoft.com/download)
- Docker (for local MariaDB)
- GitHub credentials for **Warehouse.StockEngine** NuGet packages (see below)

### Warehouse.StockEngine NuGet packages

This solution references **Warehouse.StockEngine.Core** and **Warehouse.StockEngine.MariaDb** (same version, currently **0.1.0**) from the [rvduuren GitHub Packages](https://github.com/users/rvduuren/packages) feed. The committed [`nuget.config`](./nuget.config) names that feed; it does **not** store passwords or PATs.

For local `dotnet restore`, add the feed to your user or machine NuGet config with a [personal access token](https://github.com/settings/tokens) that includes **`read:packages`**. If the **StockEngine** package repository is private, also grant **`repo`**.

```bash
dotnet nuget add source https://nuget.pkg.github.com/rvduuren/index.json \
  --name rvduuren-github \
  --username YOUR_GITHUB_USERNAME \
  --password YOUR_GITHUB_PAT \
  --store-password-in-clear-text
```

Always upgrade **Core** and **MariaDb** to the same package version.

## Run locally

```bash
docker compose up -d
dotnet tool restore
dotnet ef database update --project src/StockEngine.Api
dotnet run --project src/StockEngine.Api
```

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

In **Development**, the API applies EF Core migrations and seeds dev users on startup (or use `dotnet ef database update` before `dotnet run` as above).

Outside Development, migrations do **not** run on startup unless `Database:ApplyMigrationsOnStartup` is `true` (environment variable `Database__ApplyMigrationsOnStartup=true`). Otherwise apply schema at deploy time with `dotnet ef database update`. Dev seeding never runs outside Development.

## Tests

```bash
dotnet test StockEngine.slnx
```

The suite includes integration tests that start **MariaDB 11.4 via Testcontainers**. **Docker** must be available locally and in CI (GitHub Actions on `ubuntu-latest` runs the full suite). Unit tests (`TokenHasher`, `RefreshToken`) do not require Docker.

Domain vocabulary: [`GLOSSARY.md`](./GLOSSARY.md). Auth stack: [`docs/adr/0001-identity-mariadb-rotating-refresh.md`](./docs/adr/0001-identity-mariadb-rotating-refresh.md). Admin provisioning: [`docs/adr/0002-admin-provisioning.md`](./docs/adr/0002-admin-provisioning.md).