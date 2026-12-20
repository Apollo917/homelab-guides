# Arcane

**Arcane** is a modern, lightweight web UI for managing Docker. It lets you handle containers, images, networks,
volumes, Compose projects, and Docker Swarm stacks from one place, and includes image update checks, automatic updates,
vulnerability scans, and GitOps sync. It can also manage other Docker hosts through remote agents

> **Note:** this guide assumes the [Traefik](../traefik) reverse proxy is already up and running — the provided
> configuration does not publish any ports, so without Traefik Arcane will not be accessible

## Setup

1. Generate an encryption key and copy the output
    - `docker run --rm ghcr.io/getarcaneapp/manager:v3 /app/arcane generate secret`
2. Create the file `encryption_key` with the generated key as its content
    - Safer, as the value stays out of the shell history, and special characters (e.g. `$`, `!`, `"`) need no escaping
3. Create the Docker secret from the file
    - `cat encryption_key | docker secret create arcane_encryption_key -`
4. Remove the temporary file
    - `rm encryption_key`
5. Create the Arcane root directory
    - `mkdir -p ~/docker/arcane`
6. Move the contents of the [resources](./resources) directory into the Arcane root directory
7. Remove the `.gitkeep` placeholder file from the `data` directory so that it is empty on the first start
    - `rm ~/docker/arcane/data/.gitkeep`
8. Set [compose.yml](./resources/compose.yml) file property values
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
    - **<GROUP_NAME>**: the Homepage group the Arcane tile is placed in — use a group name from your Homepage
      configuration; if Homepage has no such group, it is created automatically with the default Homepage settings.
      Remove the Homepage labels if you do not use Homepage
9. Navigate to the Arcane root directory and launch the Arcane stack
    - `docker stack deploy -c compose.yml arcane`
10. Check that the Arcane service is up and running
    - `docker service ls`
11. Check the Arcane Docker service logs for errors
    - `docker service logs arcane_app`
12. Open `https://arcane.<DOMAIN_NAME>` in your browser
13. Sign in as `arcane` with the generated password
    - Arcane generates the password on first start and writes it to `data/initial-admin-password` in the Arcane root
      directory
    - Arcane asks you to set a new password after the first sign-in

## Docker Hub Registry (Optional)

Adding your Docker Hub account to Arcane raises the image pull rate limits compared to anonymous pulls, which helps when
Arcane checks for image updates and pulls images. Arcane only needs to pull images, so use a read-only personal access
token. The same token steps for the server CLI are described in the
[Docker installation guide](../../guides/ubuntu-server-26-04/docker-installation)

1. Create a Docker Hub account or log in to an existing one at [Docker Hub](https://hub.docker.com)
2. Copy your Docker Hub username
3. Create a read-only personal access token for Arcane
    - Open your account **Settings** → **Personal access tokens** → **Generate new token**
    - Set a description (e.g. `arcane`) and an expiration date
    - Choose **Read-only** access
    - Copy the token right away — it is shown only once
4. In Arcane, open the **Images** tab in the left sidebar
5. Open the **Registries** section
6. Click **Add Registry**
7. Fill in the registry details
    - **URL**: `docker.io`
    - **Username**: your Docker Hub username from step 2
    - **Token**: the personal access token from step 3
8. Save the registry and check that it appears in the registries list

## Materials

- [Arcane Website](https://getarcane.app/)
- [Arcane Docs](https://getarcane.app/docs)