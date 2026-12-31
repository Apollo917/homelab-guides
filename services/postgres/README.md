# PostgreSQL

**PostgreSQL** (or simply Postgres) is a free, open-source relational database system with over 30 years of active
development. It is known for its reliability, standards-compliant SQL, and rich feature set, including transactions,
JSON support, full-text search, and a large extension ecosystem

> **Note:** this guide sets up a single PostgreSQL instance on a single node — it is not a high-availability or
> replicated setup. The database files live in a local directory, so the service is pinned to one Swarm node and will
> not fail over if that node goes down. Services on other nodes can still reach PostgreSQL through the `databases`
> overlay network

> **Optimized disk (optional):** if PostgreSQL runs in a TrueNAS virtual machine, it is worth creating a dedicated Zvol
> optimized for it, with a block size that matches the 8 KiB PostgreSQL page size. Follow the
> [TrueNAS PostgreSQL disk setup guide](../../guides/truenas/postgresql-disk-setup-for-vm) before the first start, then
> replace `./data` with `/mnt/postgres/data` in the `volumes` section of [compose.yml](./resources/compose.yml)

## Setup

1. Create a Docker overlay network for databases
    - `docker network create --driver overlay --attachable databases`
    - Every service that needs PostgreSQL access (e.g. an application stack) must join this network — the database is
      deliberately not attached to the `reverse-proxy` network
2. Generate a password for the `postgres` superuser and copy the output
    - e.g. `openssl rand -hex 32`
3. Create the file `postgres_password` with the generated password as its content
    - Safer, as the value stays out of the shell history, and special characters (e.g. `$`, `!`, `"`) need no escaping
4. Create the Docker secret from the file
    - `cat postgres_password | docker secret create postgres_pwd -`
5. Remove the temporary file
    - `rm postgres_password`
6. Create the PostgreSQL root directory
    - `mkdir -p ~/docker/postgres`
7. Move the contents of the [resources](./resources) directory into the PostgreSQL root directory
8. Remove the `.gitkeep` placeholder file from the `data` directory so that it is empty on the first start
    - `rm ~/docker/postgres/data/.gitkeep`
9. (Optional) Make the current user the owner of a data directory
    - `sudo chown $(id -u):$(id -g) <DATA_DIR>`
10. Set [compose.yml](./resources/compose.yml) file property values
    - **<UID>**: the ID of the user that will own the PostgreSQL files (`id -u`)
    - **<GID>**: the ID of the group that will own the PostgreSQL files (`id -g`)
    - **<HOST_NAME>**: the hostname of the Swarm node that stores the database files (`docker node ls`) — PostgreSQL
      is pinned to this node because its data lives in a local directory
11. Navigate to the PostgreSQL root directory and launch the PostgreSQL stack
    - `docker stack deploy -c compose.yml postgres`
12. Check that the PostgreSQL service is up and running
    - `docker service ls`
13. Check the PostgreSQL Docker service logs for errors
    - `docker service logs postgres_db`
    - The first start should end with `database system is ready to accept connections`
14. Check that the container is healthy
    - Run this and the next step on the node set as `<HOST_NAME>` — `docker ps` and `docker exec` only see the
      containers of the local node
    - `docker ps --filter name=postgres_db`
    - The status should show `(healthy)`
15. Connect to the database and check the time zone, encoding, and locale settings
    - `docker exec -it $(docker ps -q --filter name=postgres_db) psql -U postgres`
    - `SHOW timezone;` should return `UTC`
    - `SELECT datname, pg_encoding_to_char(encoding) AS encoding, datlocprovider, datlocale FROM pg_database;` should
      show `UTF8`, the `i` (ICU) provider, and the `und` locale

## Create a User and a Database

Give every application its own user and database instead of sharing the `postgres` superuser. Replace `<DB_USER>`,
`<DB_PASSWORD>`, and `<DB_NAME>` with your own values

1. Connect to PostgreSQL as the `postgres` superuser in any way that is convenient for you
    - For example, using [Adminer](../adminer)
2. Create the user with a password
    - `CREATE USER <DB_USER> WITH PASSWORD '<DB_PASSWORD>';`
3. Create the database
    - `CREATE DATABASE <DB_NAME> TEMPLATE template0 ENCODING 'UTF8' LOCALE_PROVIDER icu ICU_LOCALE 'und';`
    - `UTF8` encoding stores any Unicode text, including Cyrillic, Greek, CJK, and emoji
    - The ICU `und` (root) locale is language-neutral and sorts Cyrillic and other non-Latin scripts correctly. It
      matches the cluster defaults set in [compose.yml](./resources/compose.yml)
    - `TEMPLATE template0` is required to set an encoding and locale that differ from the `template1` defaults
4. Make the user the owner of the database
    - `ALTER DATABASE <DB_NAME> OWNER TO <DB_USER>;`

## Materials

- [PostgreSQL Website](https://www.postgresql.org/)
- [PostgreSQL Docs](https://www.postgresql.org/docs/)
- [PostgreSQL Docker Hub](https://hub.docker.com/_/postgres)
