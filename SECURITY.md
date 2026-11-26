# Security Policy

**Repository:** `stratum-spring`  
**Security Operations:** security@isora.com.co  
**General Contact:** contact@isora.com.co  
**Revision:** 3.1.0  
**Status:** Production  

---

## 1. Supported Versions

| Version | Supported |
| --- | --- |
| 3.1.x | :white_check_mark: |
| <= 3.0.x | :x: (Migrate to 3.1.x — 3 exclusive modes & prefix-scoped Valkey ACLs) |

---

## 2. Reporting a Vulnerability

Report security issues to **security@isora.com.co**. Disclosures are reviewed on a voluntary, best-effort basis (community open-source project; no commercial SLA).  
**Do not open public GitHub issues for security vulnerabilities.**

---

## 3. Hardening Controls & Scope (v3.1.0)

1. **Immutable Runtime (`read_only: true`):** All services (`app-*`, `postgres`, `valkey`) run with `read_only: true` root filesystems and constrained `tmpfs` mounts (`/tmp` with `nosuid,nodev` and `exec` only on `app-*` for embedded Tomcat workdir).
2. **Unprivileged User Execution:** Application containers run as `spring:spring` (**UID/GID `1000`**), Valkey runs as `valkey` (**`999:1000`**), with `cap_drop: [ALL]` and `no-new-privileges:true`.
3. **Minimal Surface Exposure:** Spring Boot Actuator exposes **only `/actuator/health`** (liveness/readiness probes) with `show-details: never`. `RootController` (`/`) never leaks JVM vendor/version details or credentials.
4. **Valkey 8.1 Least-Privilege ACLs & PostgreSQL SCRAM-SHA-256:** Dedicated `valkey` loads `/tmp/users.acl` (`0600`) with `user default off`, `user healthcheck -@all +ping` (`VALKEY_HEALTHCHECK_PASSWORD != CACHE_PASSWORD`), and `<CACHE_USER>` scoped to `~${CACHE_PREFIX}* &${CACHE_PREFIX}*` disabling `ACL`, `CONFIG`, `MODULE`, `DEBUG`, `SHUTDOWN`, `SAVE`, `BGSAVE`, `BGREWRITEAOF`, `REPLICAOF`, `SLAVEOF`, and `KEYS`. Dedicated `postgres` enforces `password_encryption=scram-sha-256`.
5. **Zero Public Ports & Network Isolation:** `0.0.0.0` and `::` bindings are prohibited; only `--profile test` exposes `127.0.0.1:${APP_LOCAL_PORT:-8080}:8080`. Dedicated engines reside exclusively on `app_internal` (`internal: true`, `enable_ipv6: false`).
6. **Shared Responsibility:** When running `delegated` mode, peer applications of the same organization share `stratum_${TENANT_ORG}_internal`; deploy `--profile isolated` when isolated persistence engines per application are required.
7. **Supply Chain & Licenses:** Images are pinned without `:latest`, monitored via Renovate, and scanned with Actionlint, Hadolint, Gitleaks, and Trivy. See [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md).
