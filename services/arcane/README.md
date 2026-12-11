# Arcane

**Arcane** is a modern, lightweight web UI for managing Docker. It lets you handle containers, images, networks,
volumes, Compose projects, and Docker Swarm stacks from one place, and includes image update checks, automatic updates,
vulnerability scans, and GitOps sync. It can also manage other Docker hosts through remote agents

> **Note:** this guide assumes the [Traefik](../traefik) reverse proxy is already up and running — the provided
> configuration does not publish any ports, so without Traefik Arcane will not be accessible

## Setup

1. Generate an encryption key and copy the output
    - `docker run --rm ghcr.io/getarcaneapp/manager:v3 /app/arcane generate secret`
2. Create the Docker secret from the generated key
    - `echo -n "<ENCRYPTION_KEY>" | docker secret create arcane_encryption_key -`
3. Create the Arcane root directory
    - `mkdir -p ~/docker/arcane`
4. Move the contents of the [resources](./resources) directory into the Arcane root directory
5. Remove the `.gitkeep` placeholder file from the `data` directory so that it is empty on the first start
    - `rm ~/docker/arcane/data/.gitkeep`
6. Set [compose.yml](./resources/compose.yml) file property values
    - **<DOMAIN_NAME>**: the base domain name (e.g. example.com) — Arcane will be accessible at
      arcane.<DOMAIN_NAME>
    - **<UID>**: the ID of the user that will own the Arcane files (`id -u`)
    - **<GID>**: the ID of the group that will own the Arcane files (`id -g`)
    - **<REVERSE_PROXY_CIDR>**: the subnet of the `reverse-proxy` network, which Traefik uses to reach Arcane — sets
      [ARCANE_TRUSTED_PROXIES](https://getarcane.app/docs/networking/reverse-proxy#trust-the-proxy-with-arcane_trusted_proxies),
      the proxy ranges from which Arcane trusts the real client IP (`X-Forwarded-For`)
        - `docker network inspect reverse-proxy --format '{{range .IPAM.Config}}{{.Subnet}}{{end}}'`
        - Several ranges can be listed, separated by commas; a single address must have a prefix length (e.g.
          `10.0.1.5/32`)
        - Do not use your whole LAN range — Arcane trusts the client IP sent by every address in this list
    - **<GROUP_NAME>**: the Homepage group the Arcane tile is placed in — remove the Homepage labels if you do not use
      Homepage
7. Navigate to the Arcane root directory and launch the Arcane stack
    - `docker stack deploy -c compose.yml arcane`
8. Check that the Arcane service is up and running
    - `docker service ls`
9. Check the Arcane Docker service logs for errors
    - `docker service logs arcane_app`
10. Open `https://arcane.<DOMAIN_NAME>` in your browser
11. Sign in as `arcane` with the generated password
    - Arcane generates the password on first start and writes it to `data/initial-admin-password` in the Arcane root
      directory
    - Arcane asks you to set a new password after the first sign-in

## Materials

- [Arcane Website](https://getarcane.app/)
- [Arcane Docs](https://getarcane.app/docs)