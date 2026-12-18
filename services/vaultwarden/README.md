# Vaultwarden

**Vaultwarden** is an unofficial, lightweight implementation of the Bitwarden server API, written in Rust. It works as
a drop-in backend for the official Bitwarden clients (browser extensions, mobile and desktop apps) and supports most
Bitwarden features, including organizations, collections, TOTP, attachments, and the web vault. It lets you keep full
control over your password vault data without running the resource-heavy official server stack

> **Note:** this guide assumes the [Traefik](../traefik) reverse proxy is already up and running — the provided
> configuration does not publish any ports, so without Traefik Vaultwarden will not be accessible, and it reaches the
> database through the `databases` overlay network

## Setup

### 1. Create a database and a user for Vaultwarden

Connect to your database server as an administrator using the client of your choice and run the commands for your
database. Replace `<DB_USER>`, `<DB_PASSWORD>`, and `<DB_NAME>` with your own values and reuse them in the connection
URL in the next step

#### PostgreSQL

- Create the user with a password: `CREATE USER <DB_USER> WITH PASSWORD '<DB_PASSWORD>';`
- Create the database: `CREATE DATABASE <DB_NAME>;`
- Make the user the owner of the database: `ALTER DATABASE <DB_NAME> OWNER TO <DB_USER>;`

#### MySQL and MariaDB

- Create the user with a password: `CREATE USER '<DB_USER>'@'%' IDENTIFIED BY '<DB_PASSWORD>';`
- Create the database: `CREATE DATABASE <DB_NAME> CHARACTER SET utf8mb4;`
- Give the user full access to the database: `GRANT ALL PRIVILEGES ON <DB_NAME>.* TO '<DB_USER>'@'%';`
    - MySQL and MariaDB have no database owner, so granting all privileges on the database is the equivalent
    - `'%'` allows the user to connect from any host, which is needed because the connection comes from another
      container

### 2. Set up a database connection URL secret

Vaultwarden persists its data (user accounts, encrypted vault items, folders, collections, organizations, and devices)
in a database, so it needs a database connection URL

1. Create the file `db_url` with the connection URL as its content
    - **NOTE: URL-encode the database password to prevent errors**
    - PostgreSQL URL format: `postgresql://<DB_USER>:<DB_PASSWORD>@<DB_HOST>[:<DB_PORT>]/<DB_NAME>`
    - MySQL URL format: `mysql://<DB_USER>:<DB_PASSWORD>@<DB_HOST>[:<DB_PORT>]/<DB_NAME>`
    - MariaDB URL format: `mariadb://<DB_USER>:<DB_PASSWORD>@<DB_HOST>[:<DB_PORT>]/<DB_NAME>`
    - **<DB_HOST>**: the full name of the database service in the `databases` network (e.g. `postgres_db`)
    - **<DB_PORT>**: optional — omit it to use the default port of your database
2. Create the Docker secret from the file
    - `cat db_url | docker secret create vaultwarden_db_url -`

### 3. Set up an admin token secret

The admin token is the password for the Vaultwarden admin page (`/admin`), where you manage users, organizations, and
server settings. Without it, the page is disabled, so create it as a secret and store only its Argon2 hash

1. Install `argon2`
2. Generate the hash of your admin password and copy the output
    - `echo -n '<ADMIN_PASSWORD>' | argon2 "$(openssl rand -base64 32)" -e -id -k 65540 -t 3 -p 4`
    - Save the password in a password manager — you need it to sign in to the admin page, and it cannot be recovered
      from the hash
3. Create the file `token` with the generated hash as its content
    - the secret is created from a file to preserve the `$` characters, which would otherwise be replaced
4. Create the Docker secret from the file
    - `cat token | docker secret create vaultwarden_admin_token -`
5. NOTE: you can check the Swarm secret value after deploying the stack
    - get the Docker container name: `docker ps`
    - execute `docker exec -it <DOCKER_CONTAINER_NAME> cat /run/secrets/vaultwarden_admin_token`

### 4. Deploy Vaultwarden

1. Create the Vaultwarden root directory
    - `mkdir -p ~/docker/vaultwarden`
2. Move the contents of the [resources](./resources) directory into the Vaultwarden root directory
3. Remove the `.gitkeep` placeholder file from the `data` directory so that it is empty on the first start
    - `rm ~/docker/vaultwarden/data/.gitkeep`
4. Set [compose.yml](./resources/compose.yml) file property values
    - **<DOMAIN_NAME>**: the base domain name (e.g. example.com) — Vaultwarden will be accessible at
      pwd.<DOMAIN_NAME>
    - **<UID>**: the ID of the user that will own the Vaultwarden files (`id -u`)
    - **<GID>**: the ID of the group that will own the Vaultwarden files (`id -g`)
    - **<HOST_NAME>**: the hostname of the Swarm node that stores the Vaultwarden files (`docker node ls`) —
      Vaultwarden is pinned to this node because its data lives in a local directory
    - **<EMAIL_1>,<EMAIL_2>**: the email addresses of the users allowed to create organizations — leave the value empty
      to allow all users
    - **<GROUP_NAME>**: the Homepage group the Vaultwarden tile is placed in — remove the Homepage labels if you do not
      use Homepage
5. Navigate to the Vaultwarden root directory and launch the Vaultwarden stack
    - `docker stack deploy -c compose.yml vaultwarden`
6. Check that the Vaultwarden service is up and running
    - `docker service ls`
7. Check the Vaultwarden Docker service logs for errors
    - `docker service logs vaultwarden_app`
8. Open `https://pwd.<DOMAIN_NAME>` in your browser
9. Open `https://pwd.<DOMAIN_NAME>/admin` and sign in with the plain password you hashed in step 3
    - Sign-ups are disabled in `compose.yml`, so create your users by inviting them from the admin page

## Materials

- [Vaultwarden GitHub](https://github.com/dani-garcia/vaultwarden)
- [Vaultwarden Docker Hub](https://hub.docker.com/r/vaultwarden/server)
- [Vaultwarden Wiki](https://github.com/dani-garcia/vaultwarden/wiki)
- [Vaultwarden Configuration Template](https://github.com/dani-garcia/vaultwarden/blob/main/.env.template)
