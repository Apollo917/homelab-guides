# Traefik

Traefik is a modern reverse proxy and load balancer designed for cloud-native applications and containerized
environments.

It automatically routes incoming HTTP/HTTPS requests to the appropriate backend services based on configuration rules
such as domain names, paths, or ports. Traefik integrates well with platforms like Docker and Kubernetes, allowing it
to dynamically discover services and update routing without manual reconfiguration.

In addition, Traefik can handle TLS/SSL termination, automatically obtain and renew certificates (for example from
Let’s Encrypt), and provide features such as load balancing, middleware support, and request monitoring.

## Setup

1. Issue a [Cloudflare API token](https://dash.cloudflare.com/profile/api-tokens) for your domain with the following
   permissions
    - **Zone:Read, DNS:Edit**
2. Create a Docker overlay network for Traefik
    - `docker network create --driver overlay --attachable reverse-proxy`
3. Create the file `cf_token` with the Cloudflare API token as its content
    - Safer, as the value stays out of the shell history, and special characters (e.g. `$`, `!`, `"`) need no escaping
4. Create the Docker secret from the file
    - `cat cf_token | docker secret create traefik_cf_dns_api_token -`
5. Remove the temporary file
    - `rm cf_token`
6. Create the Traefik root directory
    - `mkdir -p ~/docker/traefik`
7. Move the contents of the [resources](./resources) directory into the Traefik root directory
8. Set [compose.yml](./resources/compose.yml) file property values
    - **<DOMAIN_NAME>**: the base domain name (e.g. example.com) — used to route traffic and issue TLS certificates for
      services under this domain. Traefik will be accessible at traefik.<DOMAIN_NAME>
    - **<GROUP_NAME>**: the Homepage group the Traefik tile is placed in — use a group name from your Homepage
      configuration; if Homepage has no such group, it is created automatically with the default Homepage settings.
      Remove the Homepage labels if you do not use Homepage
9. Update the `<CLOUDFLARE_ACCOUNT_EMAIL_ADDRESS>` value in the [traefik.yml](./resources/configs/traefik.yml) file
10. Adjust the Traefik configuration if needed
    - Traefik Docker image version
    - [Traefik static config](./resources/configs/traefik.yml)
    - [Traefik dynamic configs](./resources/configs/dynamic)
11. Install the `htpasswd` utility
    - `sudo apt install apache2-utils`
12. Generate and set a password for Basic Auth
    - `htpasswd -nB <USERNAME>`
    - Replace `<LOGIN_PASSWORD>` with the generated value in
      the [default dynamic config](./resources/configs/dynamic/_default.yml) file
13. Set the correct permissions for **acme.json** (Let's Encrypt requires this file to have restricted permissions —
    Traefik will fail to start without it)
    - `chmod 600 ~/docker/traefik/certs/acme.json`
14. Navigate to the Traefik root Docker directory and launch the Traefik service
    - `docker stack deploy -c compose.yml traefik`
15. Check Traefik Docker service logs
    - `docker service logs traefik_proxy`
16. If the Traefik Docker service logs contain no errors, switch Let’s Encrypt from **staging** to **production** in
    the [traefik.yml](./resources/configs/traefik.yml) file
    - Comment out `caServer: https://acme-staging-v02.api.letsencrypt.org/directory` and uncomment
      `caServer: https://acme-v02.api.letsencrypt.org/directory`
17. Empty the `~/docker/traefik/certs/acme.json` file so that the staging certificates are replaced with production
    ones
18. Restart the Traefik Docker service
    - `docker service update --force traefik_proxy`
19. Verify the deployment
    - Check the service is running: `docker service ls`
    - Open `https://traefik.<DOMAIN_NAME>` in your browser
    - **Note:** a DNS record must point `*.<DOMAIN_NAME>` to the IP address of the node where Traefik is running (e.g.
      in your local DNS server or in Cloudflare)

## Materials

- [Docker Hub](https://hub.docker.com/_/traefik)

### Docs

- [Traefik](https://traefik.io/)
- [Traefik docs](https://doc.traefik.io/traefik/)
- [Traefik Swarm Setup](https://doc.traefik.io/traefik/setup/swarm/)

### Articles

- [Traefik Portainer SSL](https://github.com/techno-tim/techno-tim.github.io/tree/master/reference_files/traefik-portainer-ssl/traefik)

### YouTube

- [Put Wildcard Certificates and SSL on EVERYTHING - Traefik Tutorial](https://youtu.be/liV3c9m_OX8)
- [Is this the BEST Reverse Proxy for Docker? // Traefik Tutorial](https://youtu.be/wLrmmh1eI94)
- [How to Install and Setup Traefik with Cloudflare Using Your Own Domain](https://youtu.be/b83S_N1kkJM)
