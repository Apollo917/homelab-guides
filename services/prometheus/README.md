# Prometheus

**Prometheus** is an open-source monitoring and alerting toolkit that scrapes metrics from the `/metrics` HTTP endpoints
of your services at regular intervals and stores them in a built-in time-series database (TSDB). Its pull-based model
needs no agent on the targets, and its query language (PromQL) makes the data easy to explore. Nearly every modern
service, from databases to Kubernetes, exposes metrics in the Prometheus format, and it pairs naturally with Grafana for
dashboards and Alertmanager for notifications

> **Note:** this guide assumes the [Traefik](../traefik) reverse proxy is already up and running — the provided
> configuration does not publish any ports, so without Traefik Prometheus will not be accessible. The service is pinned
> to a single Swarm node, so deploy it on the same node that runs Traefik and your other services behind the proxy

## Setup

1. Create the Prometheus root directory
    - `mkdir -p ~/docker/prometheus`
2. Move the contents of the [resources](./resources) directory into the Prometheus root directory
3. Remove the `.gitkeep` placeholder file from the `data` directory so that it is empty on the first start
    - `rm ~/docker/prometheus/data/.gitkeep`
4. Set [compose.yml](./resources/compose.yml) file property values
    - **<UID>**: the system user ID under which Prometheus will run — run `id -u` to get the current user's ID
    - **<GID>**: the system group ID under which Prometheus will run — run `id -g` to get the current user's group ID
    - **<DOMAIN_NAME>**: the base domain name (e.g. example.com) — Prometheus will be accessible at
      prometheus.<DOMAIN_NAME>
    - **<HOST_NAME>**: the host name of your Swarm node — the service is pinned to it because its config and data live
      in local directories
    - **<GROUP_NAME>**: the Homepage group the Prometheus tile is placed in — use a group name from your Homepage
      configuration; if Homepage has no such group, it is created automatically with the default Homepage settings.
      Remove the Homepage labels if you do not use Homepage
    - (Optional) **--storage.tsdb.retention.time**: how long Prometheus retains time-series data, set in the `command`
      (e.g. 15d)
5. Adjust the Prometheus configuration if needed
    - The [prometheus.yml](./resources/config/prometheus.yml) scrape config
    - **Note:**
        - The current [prometheus.yml](./resources/config/prometheus.yml) config uses
          the [DNS discovery approach](https://prometheus.io/docs/prometheus/latest/configuration/configuration/#dns_sd_config);
          adjust it to your needs with
          other [service discovery methods](https://prometheus.io/docs/prometheus/latest/configuration/configuration/)
          configs
        - The scrape jobs are examples — replace `node-exporter.exporters.example.com` with your own DNS name or
          remove the job, otherwise its target will be reported as down. The `traefik` job works only if the metrics are
          enabled in the [Traefik static config](../traefik/resources/configs/traefik.yml)
        - Prometheus does not pick up changes to
          [prometheus.yml](./resources/config/prometheus.yml) on its own — after editing it on a running service,
          restart the service: `docker service update --force prometheus_app`. Changes to the DNS records
          themselves do not need a restart
    - **Tip:** with DNS discovery, you can add multiple A records under a single DNS name (e.g.
      `node-exporter.exporters.example.com` pointing to several hosts) — Prometheus will resolve all of them and
      scrape each one automatically
6. Navigate to the Prometheus root directory and launch the Prometheus service
    - `docker stack deploy -c compose.yml prometheus`
7. Check that the Prometheus service is up and running
    - `docker service ls`
8. Check the Prometheus Docker service logs for errors
    - `docker service logs prometheus_app`
9. Open `https://prometheus.<DOMAIN_NAME>` in your browser
    - Open the targets page under the **Status** menu and check that the configured targets are **UP**

## Materials

- [Prometheus Website](https://prometheus.io/)
- [Prometheus Docs](https://prometheus.io/docs/introduction/overview/)
- [Prometheus Docker Hub](https://hub.docker.com/r/prom/prometheus)
- [Server Monitoring // Prometheus and Grafana Tutorial](https://youtu.be/9TJx7QTrTyo)
