# Homepage

**Homepage** is a highly customizable, self-hosted dashboard that serves as a single start page for your homelab. It
provides quick access to your services and bookmarks, and can display live status and statistics through integrations
with Docker and many popular self-hosted applications

> **Note:** this guide assumes the [Traefik](../traefik) reverse proxy is already up and running — the provided
> configuration does not publish any ports, so without Traefik Homepage will not be accessible

## Setup

1. Create the Homepage root directory
    - `mkdir -p ~/docker/homepage`
2. Move the contents of the [resources](./resources) directory into the Homepage root directory
3. Set [compose.yml](./resources/compose.yml) file property values
    - **<DOMAIN_NAME>**: the base domain name (e.g. example.com) — Homepage will be accessible at
      homepage.<DOMAIN_NAME>
    - **<UID>**: the ID of the user that owns the `config` directory (`id -u`)
    - **<GID>**: the ID of the group that owns the `config` directory (`id -g`)
4. Navigate to the Homepage root directory and launch the Homepage stack
    - `docker stack deploy -c compose.yml homepage`
5. Check that the Homepage services are up and running
    - `docker service ls`
6. Check the Homepage Docker service logs for errors
    - `docker service logs homepage_app`
    - `docker service logs homepage_dockerproxy`
7. Open `https://homepage.<DOMAIN_NAME>` in your browser

## Materials

- [Homepage Website](https://gethomepage.dev/)
- [Homepage GitHub Repository](https://github.com/gethomepage/homepage)
- [Homepage Docker Hub](https://hub.docker.com/r/gethomepage/homepage)
- [Homepage Settings Docs](https://gethomepage.dev/configs/settings/)
- [Homepage supported icons](https://dashboardicons.com/)
