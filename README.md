# PostgreSQL 17 + Extensions (Immich, Dawarich, Adventurelog, Paperless-NGX)

This folder contains everything needed to build a PostgreSQL 17 image with the required extensions for **Immich**, **Dawarich**, **Adventurelog**, and **Paperless-NGX**. It starts from the PostgreSQL image Immich maintains and adds PostGIS. Extension versions are pinned, and the build stops if one does not match.

---

## 📂 Folder Structure

```
postgres-vchord-postgis-17/      # Build context
├── Dockerfile                   # Main image build file
├── init-extensions.sql          # Enables extensions in a brand-new database
├── check-extensions.sh          # Checks extension versions during the build
└── README.md                    # This file
```

The image contains no database. Keep your data in a volume or folder outside the container.

---

## 🛠 Included Extensions (Pinned)

| Extension      | Purpose                                                   | Version (Pinned) |
|----------------|-----------------------------------------------------------|------------------:|
| `PostgreSQL`   | Database server                                           | `17.12`           |
| `pgvector`     | Vector search (used by Immich AI features)                | `0.8.7`           |
| `vchord`       | VectorChord indexing (for Immich + vector search)         | `1.5.0`           |
| `PostGIS`      | Geospatial queries (used by Dawarich / AdventureLog)      | `3.7.1`           |
| `pg_trgm`      | Trigram text search (postgres contrib)                    | (built into contrib) |
| `unaccent`     | Normalizes text for searching                             | (built into contrib) |
| `earthdistance`| Distance utilities                                        | (built into contrib) |
| `pgcrypto`     | Cryptographic functions                                   | (built into contrib) |
| `uuid-ossp`    | UUID generation                                           | (built into contrib) |
| `hstore`       | Key/value store inside Postgres                           | (built into contrib) |

> **Note:** PostgreSQL follows the base image, so a later rebuild can bring a newer 17.x. The PostgreSQL package site keeps only the newest few PostGIS versions. If the build says the PostGIS version was not found, set `POSTGIS_VERSION` in the `Dockerfile` to a current one.

---

## 🚀 How to Build & Run (Docker Compose)

1. **Build the image** from this folder:
   ```bash
   docker build -t postgres-vchord-postgis:17 .
   ```

2. **Use it in a `compose.yaml`:**
   ```yaml
   services:
     postgres:
       image: postgres-vchord-postgis:17
       container_name: postgres
       restart: unless-stopped
       shm_size: 128mb
       environment:
         POSTGRES_USER: ${POSTGRES_USER}
         POSTGRES_PASSWORD: ${POSTGRES_PASSWORD}
         POSTGRES_DB: ${POSTGRES_DB}
       volumes:
         - ./data:/var/lib/postgresql/data
   ```
   Then start it with `docker compose up -d`. The image reserves 512 MB for `shared_buffers`, so if you set a memory limit, leave room above that.

   If the data folder already has a database, follow **Upgrading an existing database** below first.

3. **Verify installed extensions** (after container starts):
   ```bash
   docker exec postgres sh -c 'psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -c "\dx"'
   ```

4. **Check Postgres logs**:
   ```bash
   docker logs postgres
   ```

If you use a tool that updates containers automatically, leave this one out, so the database is only replaced when you choose.

---

## ⬆️ Upgrading an existing database

For a PostgreSQL 17 data folder with older minor or extension versions. It cannot be used for a data folder from another major version, such as 16 or 18.

In the commands below, `postgres` is the container name. Replace anything in `<angle brackets>`.

1. Build the new image, and check that you have a recent, working database dump.
2. Stop every app that uses the database, then stop PostgreSQL.
3. Copy the data folder. **This copy is the way back.**
   ```bash
   sudo cp -a <data-folder> <data-folder>-before-upgrade
   ```
4. Switch to the new image and start PostgreSQL only. Check its log for errors.
5. Update PostGIS in each database that uses it, such as the ones for Dawarich and AdventureLog:
   ```bash
   docker exec postgres sh -c 'psql -U "$POSTGRES_USER" -d <database> -c "SELECT postgis_extensions_upgrade();"'
   ```
6. If you use Immich, start only Immich. It updates VectorChord and rebuilds its search indexes, which can take a while. If its log says it lacks permission, run this and restart Immich:
   ```bash
   docker exec postgres sh -c 'psql -U "$POSTGRES_USER" -d <immich-database> -c "ALTER EXTENSION vchord UPDATE;"'
   ```
7. When Immich has finished, stop it and rebuild the indexes, as several 17.x release notes advise:
   ```bash
   docker exec postgres sh -c 'reindexdb -U "$POSTGRES_USER" --all'
   ```
8. Start the apps one at a time and check each one, including maps and search.

**To go back:** stop the apps and PostgreSQL, move the upgraded data folder aside, put the copy in its place, and switch back to the old image. Anything added after the upgrade is lost. Do not run the old image on the upgraded data.

Delete the copy only after everything has worked for a while.

---

## 📋 How the version check works

- `check-extensions.sh` runs while the image is being built and compares the extension versions in the image with the ones pinned in the `Dockerfile`:
  - `pgvector` (extension `vector`) — **0.8.7**
  - `vchord` (extension `vchord`) — **1.5.0**
  - `postgis` (extension `postgis`) — **3.7.1**

If an extension is missing or its version does not match, the build fails, so a wrong image never reaches the database.

---

## 🧹 Maintenance & Upgrades

- To bump versions, edit `Dockerfile` and change the pinned tags/packaging, then rebuild under a new tag. The base image tag and the `ARG` versions must match.
- **Back up** your DB before making major changes:
  ```bash
  docker exec postgres sh -c 'pg_dumpall -U "$POSTGRES_USER"' > backup.sql
  ```

---

## ⚠️ Troubleshooting

- If the build fails, read the build log. A version error from `check-extensions.sh` means the `ARG` values do not match the base image.
- To see the extension versions a database is using (a database keeps its old version until the extension is updated in it):
  ```bash
  docker exec postgres sh -c 'psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -c "SELECT extname, extversion FROM pg_extension;"'
  ```

---

**Pinned versions:** PostgreSQL 17 (17.12 when written) · pgvector 0.8.7 · vchord 1.5.0 · PostGIS 3.7.1  
**Last Updated:** 2026-12-27
