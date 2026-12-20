# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Repository Purpose

A collection of practical homelab setup guides compiled from open-source materials (articles, videos, documentation).
Guides are cover containerized service setups (Docker / Docker Swarm) and will expand to OS-level services, Proxmox
setup, and other topics.

The target audience has basic Linux experience — familiarity with the terminal, common commands, and file system
structure can be assumed. Guides do not need to explain foundational concepts like what `sudo` does or how to use a
text editor.

## Conventions

- Config file comments are intentional — they explain parameters and warn about pitfalls (e.g., when to switch the
  Let's Encrypt `caServer` from staging to production). Preserve them.
- List items must not end with a period.
- Relative Markdown links to files or directories within the repo must start with `./` (or `../` when going up), never
  a bare path — e.g. `[compose.yml](./resources/compose.yml)`, not `[compose.yml](resources/compose.yml)`
- Package management commands: use `apt` in manual guide steps where applicable (e.g. `apt update`, `apt install`,
  `apt full-upgrade`); use `apt-get` only in automation scripts (Dockerfiles, cron jobs, CI, provisioning scripts)
  because `apt` has no stable CLI interface for scripting
- Docker secrets must be created from a temporary file, never by piping a literal value on the command line (e.g.
  `printf "<VALUE>" | docker secret create ...`). Use three separate steps, one action each:
    - Create the file `<FILE_NAME>` with the value as its content
    - Create the Docker secret from the file: `cat <FILE_NAME> | docker secret create <SECRET_NAME> -`
    - Remove the temporary file: `rm <FILE_NAME>`
- Under every "create the temporary file" step, add one short sub-bullet explaining why: it is safer because the value
  stays out of the shell history, and special characters (e.g. `$`, `!`, `"`) need no escaping

## Review Checklist

When adding or editing any file, check for:

### Security / Privacy

- **No real domain names** — use `{{ env "DOMAIN_NAME" }}` in config files or `<DOMAIN_NAME>` as a placeholder in `.env`
  templates and prose.
- **No API tokens, passwords, or secrets** — `.env` files must be templates with empty values or `<PLACEHOLDER>` style
  markers.
- **No public IP addresses** — private RFC 1918 addresses (`10.x.x.x`, `172.16–31.x.x`, `192.168.x.x`) are allowed,
  both as CIDR ranges and specific host addresses. Public (routable) IP addresses must never appear and should be
  replaced with a placeholder (e.g., `<SERVER_IP>`).
    - Exception: well-known public DNS resolver addresses (e.g., `1.1.1.1`, `8.8.8.8`) are allowed in config examples
- `acme.json` files must remain empty (0 bytes) — they are generated at runtime and must never be committed with
  content.
- **Author's public profile links** — the author's public GitHub, MakerWorld, and Printables profile URLs are allowed
  in guides and example configs (e.g., Homepage bookmarks). Do not flag or replace them with placeholders
    - `https://github.com/Apollo917`
    - `https://makerworld.com/en/@apollo917/upload`
    - `https://www.printables.com/@apollo917_4881357/models`

### Documentation Quality

- **Grammar and spelling** — guides are written in English; fix typos and grammatical errors.
- **Clarity** — steps should be unambiguous and self-contained. If a step requires prior knowledge or a prerequisite,
  call it out explicitly.
- **Placeholder consistency** — use `<SCREAMING_SNAKE_CASE>` for all user-supplied values in prose and `.env` templates.
- **Numbered steps** — setup guides use ordered lists; keep steps atomic (one action per step).
- **Internal links** — verify that all Markdown links pointing to other files or directories within the repo resolve to
  paths that actually exist.
- **Guide discoverability** — every guide must be linked from the root `README.md` (under "Repository structure") and
  from the `README.md` of its section directory, if such a file exists (e.g. `services/README.md`, `guides/README.md`).
  Keep the entries in the same order as the surrounding list (alphabetical where the list is alphabetical)
- **Traefik note in the intro** — a service runs behind the Traefik reverse proxy if its `compose.yml` has Traefik
  labels (`traefik.enable=true`) and publishes no ports. The intro section of such a guide (everything above `## Setup`)
  must contain a note in this form, using the service's own name:
    - `> **Note:** this guide assumes the [Traefik](../traefik) reverse proxy is already up and running — the provided
      configuration does not publish any ports, so without Traefik <SERVICE_NAME> will not be accessible`
    - If the service also joins other overlay networks (e.g. `databases`), mention them in the note
- **Browser verification step** — setup guides for services that expose a web UI, no matter how it is exposed (behind a
  reverse proxy such as Traefik, a published port, etc.), must include a step that tells the user to open the service
  URL in the browser to confirm it works, e.g. ``Open `https://<SUBDOMAIN>.<DOMAIN_NAME>` in your browser`` or
  ``Open `http://<HOST_IP>:<PORT>` in your browser``. Place it after the deployment and log-check steps, and make sure
  the URL matches how the service is actually exposed in its `compose.yml` (e.g. the Traefik router rule hostname or the
  published port). Services without a web UI (e.g. DNS servers) are exempt
- **Service health verification steps** — every setup guide must include steps that confirm the service is up and
  running, placed right after the deployment step (and before the browser verification step, if there is one). For
  Docker Swarm services, use the pattern from the Arcane guide:
    - Check that the service is up and running: `docker service ls`
    - Check the Docker service logs for errors: `docker service logs <STACK_NAME>_<SERVICE_NAME>` (one command per
      service if the stack has several)

  For OS-level services, use the equivalent checks (e.g. `systemctl status <SERVICE_NAME>` and
  `journalctl -u <SERVICE_NAME>`)
