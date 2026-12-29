# Adminer

**Adminer** is a lightweight, single-file database management tool with a web UI. It supports PostgreSQL, MySQL,
MariaDB, SQLite, and more, and lets you browse tables, run SQL queries, and import or export data

> **Note:** this guide assumes the [Traefik](../traefik) reverse proxy is already up and running — the provided
> configuration does not publish any ports, so without Traefik Adminer will not be accessible, and it reaches databases
> through the `databases` overlay network

## Setup

1. Create the Adminer root directory
    - `mkdir ~/docker/adminer`
2. Move the contents of the [resources](./resources) directory into the Adminer root directory
3. Set the list of servers in the [login-servers-config.php](./resources/plugins/login-servers-config.php) file
    - **<POSTGRES_STACK_NAME>**: the name of the stack the database was deployed with (`docker stack ls`) — the server
      host is the Swarm service name, e.g. `postgres_db`
    - To add a server, add one more line to the list; to remove a server, delete its line
4. Make the plugin config file readable by the Adminer container. The container runs as the non-root `adminer` user,
   which is neither the owner of the file nor a member of its group, so the file must be readable by others
    - `chmod 644 ~/docker/adminer/plugins/login-servers-config.php`
5. Set [compose.yml](./resources/compose.yml) file property values
    - **<DOMAIN_NAME>**: the base domain name (e.g. example.com) — Adminer will be accessible at
      adminer.<DOMAIN_NAME>
    - **<HOST_NAME>**: the host name of your Swarm node — the service is pinned to it because the plugin config file
      is a local bind mount
    - (Optional) **<GROUP_NAME>**: the Homepage group the Adminer tile is placed in — use a group name from your
      Homepage configuration; if Homepage has no such group, it is created automatically with the default Homepage
      settings. Remove the Homepage labels if you do not use Homepage
6. Navigate to the Adminer root directory and launch the Adminer service
    - `docker stack deploy -c compose.yml adminer`
7. Check that the Adminer service is up and running
    - `docker service ls`
8. Check the Adminer Docker service logs for errors
    - `docker service logs adminer_app`
9. Open `https://adminer.<DOMAIN_NAME>` in your browser
    - Select the server from the dropdown and log in with the database credentials, e.g. the `postgres` user and the
      password stored in the `postgres_pwd` secret

### Plugins

The plugins are enabled in the `ADMINER_PLUGINS` property of [compose.yml](./resources/compose.yml)

- `tables-filter`: adds a search field above the list of tables
- `edit-foreign`: shows foreign key columns as dropdowns when editing a row
- `dump-json`: adds JSON as an export format
- `login-servers`: replaces the server field on the login page with a dropdown of predefined servers and rejects any
  other server. It requires configuration, so it is not listed in `ADMINER_PLUGINS`. The plugin itself is already
  bundled with the Adminer image — the [login-servers-config.php](./resources/plugins/login-servers-config.php) file is
  only its configuration (the list of servers), which is mounted into the container so that Adminer loads the plugin with
  these settings

## Materials

- [Adminer Website](https://www.adminer.org/)
- [Adminer Docker Hub](https://hub.docker.com/_/adminer/)
- [Adminer Plugins](https://www.adminer.org/en/plugins/)
