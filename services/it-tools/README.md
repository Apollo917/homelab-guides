# IT-TOOLS

A collection of handy online tools for developers — includes converters, encoders, formatters, generators, and more, all
in a clean self-hosted web UI

> **Note:** this guide assumes the [Traefik](../traefik) reverse proxy is already up and running — the provided
> configuration does not publish any ports, so without Traefik IT-TOOLS will not be accessible

## Setup

1. Create the IT-TOOLS root directory
    - `mkdir ~/docker/it-tools`
2. Move the contents of the [resources](resources) directory into the IT-TOOLS root directory
3. Set [compose.yml](resources/compose.yml) file property values
    - **<DOMAIN_NAME>**: the base domain name (e.g. example.com) — IT-TOOLS will be accessible at tools.<DOMAIN_NAME>
    - **<HOST_NAME>**: the host name of your Swarm node
4. Navigate to the IT-TOOLS root directory and launch the IT-TOOLS service
    - `docker stack deploy -c compose.yml tools`
5. Check that the IT-TOOLS service is up and running
    - `docker service ls`
6. Check the IT-TOOLS Docker service logs for errors
    - `docker service logs tools_app`
7. Open `https://tools.<DOMAIN_NAME>` in your browser

## Materials

- [Repository](https://github.com/CorentinTh/it-tools?tab=readme-ov-file)
- [Docker Hub](https://hub.docker.com/r/corentinth/it-tools)
