# nginx

**nginx** is a fast, lightweight web server that can also work as a reverse proxy, load balancer, and content cache. In
this guide, it is used only as a web server for static files, such as a simple website or a directory with files to
download

> **Note:** this guide assumes the [Traefik](../traefik) reverse proxy is already up and running — the provided
> configuration does not publish any ports, so without Traefik nginx will not be accessible

## Setup

1. Create the nginx root directory
    - `mkdir -p ~/docker/nginx`
2. Move the contents of the [resources](./resources) directory into the nginx root directory
3. Place the static files you want to serve into the `html` directory
    - The directory contains a simple [index.html](./resources/html/index.html) page for checking that nginx works —
      replace it with your own, or remove it if you want to see the list of files instead
    - If a directory has no `index.html`, nginx shows a list of its files instead. To disable this, remove
      `autoindex on;` from [default.conf](./resources/config/default.conf)
4. Set [compose.yml](./resources/compose.yml) file property values
    - **<DOMAIN_NAME>**: the base domain name (e.g. example.com) — nginx will be accessible at nginx.<DOMAIN_NAME>
    - **<HOST_NAME>**: the hostname of the Swarm node that stores the nginx files (`docker node ls`) — nginx is pinned
      to this node because its config and static files live in local directories
    - **<GROUP_NAME>**: the Homepage group the nginx tile is placed in — use a group name from your Homepage
      configuration; if Homepage has no such group, it is created automatically with the default Homepage settings.
      Remove the Homepage labels if you do not use Homepage
5. Navigate to the nginx root directory and launch the nginx stack
    - `docker stack deploy -c compose.yml nginx`
6. Check that the nginx service is up and running
    - `docker service ls`
7. Check the nginx Docker service logs for errors
    - `docker service logs nginx_app`
8. Open `https://nginx.<DOMAIN_NAME>` in your browser

> **Tip:** changes in the `html` directory are visible right away, but after editing `default.conf` you need to restart
> the service: `docker service update --force nginx_app`

## Materials

- [nginx Website](https://nginx.org)
- [nginx Docs](https://nginx.org/en/docs/)
- [nginx Docker Hub](https://hub.docker.com/_/nginx)
