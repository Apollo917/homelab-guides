# Ubuntu Server 26.04 – Docker Installation

## Installation

The preferred way to install Docker on Ubuntu is via the **official Docker apt repository**. Follow
the [Install Docker using the apt repository](https://docs.docker.com/engine/install/ubuntu/#install-using-the-repository)
guide from Docker's official documentation

**Why this approach:**

- **Up-to-date packages** — Docker's apt repo always ships the latest stable releases. Ubuntu's own `docker.io` package
  only receives bug-fix and security updates within a release series, so it trails the latest Docker version
- **Seamless upgrades** — once the repo is configured, `apt upgrade` keeps Docker up to date like any other system
  package, with no manual reinstallation needed
- **Official support** — packages are built, signed, and maintained by Docker Inc., ensuring they match the official
  documentation and release notes
- **Timely security patches** — critical CVEs are patched in Docker's repo before they reach distro mirrors
- **Avoids the convenience script in production** — the `get.docker.com` script is fine for testing but not recommended
  for production servers as it offers less control and is harder to audit

## Post-Installation

After installing Docker, follow
the [Linux post-installation steps for Docker Engine](https://docs.docker.com/engine/install/linux-postinstall/).
These steps are not required for Docker to work, but are essential for a usable and stable setup:

- **Running Docker without `sudo`** — by default only `root` can run Docker commands. Adding your user to the `docker`
  group removes that friction
    - > ⚠️ **Security note:** membership in the `docker` group is equivalent to `root` access — any process running as
      > your user can use Docker to take full control of the host. Only add trusted users to this group
- **Starting Docker on boot** — on Ubuntu, the Docker packages enable the `docker` and `containerd` services
  automatically, so this step can be skipped. It is only needed on distributions that do not enable services on
  install

## Docker Hub Login (Optional)

Logging in to Docker Hub is optional. It raises the image pull rate limits compared to anonymous pulls and gives access
to your private repositories. Use a **personal access token** instead of your account password — it can be limited to
read-only access and revoked at any time without changing the password

1. Create a Docker Hub account or log in to an existing one at [Docker Hub](https://hub.docker.com)
2. Create a personal access token
    - Open your account **Settings** → **Personal access tokens** → **Generate new token**
    - Set a description (e.g. the server name) and an expiration date
    - Choose **Read-only** access if the server only pulls images, or **Read & Write** if it also pushes them
    - Copy the token right away — it is shown only once
3. On the server, start the login
    - `docker login -u <DOCKER_HUB_USERNAME>`
    - Do not pass the token with the `-p` flag, it would end up in the shell history
4. At the `Password:` prompt, paste the personal access token
    - The input is hidden, so nothing appears while pasting
5. Check that the login succeeded
    - The command should print `Login Succeeded`

> **Note:** the credentials are saved in `~/.docker/config.json` of the user who ran the command, so a login done with
> `sudo docker login` is not visible to `docker` commands run without `sudo`, and vice versa. On Ubuntu Server the file
> stores them unencrypted (base64-encoded only), which is another reason to use a read-only token

> **Note:** to let the other Swarm nodes pull private images, deploy the stack with
> `docker stack deploy --with-registry-auth -c <COMPOSE_FILE> <STACK_NAME>`

## Docker Swarm Initialization

**Docker Swarm** is Docker's built-in container orchestration mode. It turns a group of Docker hosts into a single
cluster — called a **swarm** — with one or more **manager** nodes that schedule workloads and **worker** nodes that run
them. Services defined in a Compose file are distributed across the swarm, and Swarm handles restarts, scaling, and
rolling updates automatically

Key concepts:

- **Manager node** — controls the swarm, schedules services, and maintains cluster state; the node you run
  `docker stack deploy` from
- **Worker node** — joins the swarm and runs assigned containers; has no scheduling authority
- **Service** — the Swarm equivalent of a Compose service; defines the image, replicas, and placement constraints
- **Stack** — a group of related services deployed together from a Compose file via `docker stack deploy`

### Swarm Initialization

1. Initialize the swarm on the manager node
    - `docker swarm init --advertise-addr <HOST_IP>`
    - This outputs a `docker swarm join` command with a token — save it to add worker nodes later
2. Verify the swarm is active
    - `docker node ls`
3. (Optional) Retrieve the join token later if needed
    - `docker swarm join-token worker`

> **Note:** a single-node swarm (manager only) is valid and useful — you still get Swarm-only features like
> `docker stack deploy`, configs, and secrets without needing multiple hosts

> **Note:** if UFW is enabled (see [Basic Security Setup](../basic-security-setup)) and the swarm has more than one
> node, allow the Swarm ports:
>
> - `sudo ufw allow 2377/tcp` — cluster management; open it **only on manager nodes**, because workers connect to
>   managers on this port and do not listen on it themselves (open it on a worker only if you plan to promote it to a
>   manager)
> - `sudo ufw allow 7946` — communication between nodes (TCP and UDP); open on every node
> - `sudo ufw allow 4789/udp` — overlay network traffic; open on every node
>
> These rules accept traffic from any source. If the server is reachable from outside your home network, restrict them
> to your nodes' subnet, e.g. `sudo ufw allow from <SUBNET_CIDR> to any port 7946`

### Tips

#### Labeling nodes

Labels are key/value metadata attached to a node, used to control where services are scheduled
via placement constraints in your Compose file

- Add a label to a node
    - `docker node update --label-add <KEY>=<VALUE> <NODE_NAME>`
- View labels on a node
    - `docker node inspect <NODE_NAME> --format '{{ .Spec.Labels }}'`

## Materials

### Docs

- [Docker](https://www.docker.com)
- [Docker docs](https://www.docker.com/get-started/)

### Articles

- [Install Docker using the apt repository](https://docs.docker.com/engine/install/ubuntu/#install-using-the-repository)
- [Linux post-installation steps for Docker Engine](https://docs.docker.com/engine/install/linux-postinstall/)
- [Create and manage Docker Hub personal access tokens](https://docs.docker.com/security/for-developers/access-tokens/)