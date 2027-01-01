# Homelab Services Setup Guides

Setup guides for homelab services

## Services

- [Adminer](./adminer)
- [Arcane](./arcane)
- [Bind9](./bind9)
- [Homepage](./homepage)
- [IT-TOOLS](./it-tools)
- [nginx](./nginx)
- [PostgreSQL](./postgres)
- [Prometheus](./prometheus)
- [Traefik](./traefik)
- [Vaultwarden](./vaultwarden)
- [Zot](./zot)

## Contract

### Service Naming

Compose files in these guides use short, generic service names such as `app` or `dockerproxy`. Docker Swarm prefixes
each of them with the stack name, so the guides stay consistent without needing unique names per service:
`<STACK_NAME>_<SERVICE_NAME>` (e.g. `homepage_app`)

All guides follow one rule: whenever a service refers to a service from another stack, it uses the full
`<STACK_NAME>_<SERVICE_NAME>` name. This works because the stack names are fixed by the `docker stack deploy` command
in each guide — if you deploy under a different stack name, update the references accordingly

A short service name also resolves inside a network, but shared networks such as `reverse-proxy` can contain several
services with the same short name (e.g. `app`). In that case a short name may point to a different service than
intended, while a full name always points to exactly one
