# IT-TOOLS

A collection of handy online tools for developers — includes converters, encoders, formatters, generators, and more, all
in a clean self-hosted web UI

> **Note:** this guide assumes the [Traefik](../traefik) reverse proxy is already up and running — the provided
> configuration does not publish any ports, so without Traefik IT-TOOLS will not be accessible

> **Note:** the original [IT-Tools](https://github.com/CorentinTh/it-tools) project by CorentinTh is no longer
> maintained — as of the end of 2026, it has not received updates for about two years. This guide focuses on the
> [community-maintained fork](https://github.com/sharevb/it-tools) by sharevb, which is actively supported and carries
> the project forward

## Setup

1. Create the IT-TOOLS root directory
    - `mkdir ~/docker/it-tools`
2. Move the contents of the [resources](./resources) directory into the IT-TOOLS root directory
3. Set [compose.yml](./resources/compose.yml) file property values
    - **<DOMAIN_NAME>**: the base domain name (e.g. example.com) — IT-TOOLS will be accessible at tools.<DOMAIN_NAME>
    - **<HOST_NAME>**: the host name of your Swarm node
    - **<GROUP_NAME>**: the Homepage group the IT-TOOLS tile is placed in — use a group name from your Homepage
      configuration; if Homepage has no such group, it is created automatically with the default Homepage settings.
      Remove the Homepage labels if you do not use Homepage
4. Navigate to the IT-TOOLS root directory and launch the IT-TOOLS service
    - `docker stack deploy -c compose.yml tools`
5. Check that the IT-TOOLS service is up and running
    - `docker service ls`
6. Check the IT-TOOLS Docker service logs for errors
    - `docker service logs tools_app`
7. Open `https://tools.<DOMAIN_NAME>` in your browser

## Materials

- sharevb IT-Tools
    - [sharevb IT-Tools Repository](https://github.com/sharevb/it-tools)
    - [sharevb IT-Tools Docker Hub](https://hub.docker.com/r/sharevb/it-tools/tags)
- CorentinTh IT-Tools (not maintained)
    - [CorentinTh IT-Tools Repository](https://github.com/CorentinTh/it-tools?tab=readme-ov-file)
    - [CorentinTh IT-Tools Docker Hub](https://hub.docker.com/r/corentinth/it-tools)
