# Zot

**Zot** is a lightweight, open-source container image registry built on the OCI standards and shipped as a single
binary. In a homelab, it gives you a private place to store the images you build yourself, without relying on Docker Hub
or another external registry. It also comes with a web UI for browsing images and can scan them for known
vulnerabilities

> **Note:** this guide assumes the [Traefik](../traefik) reverse proxy is already up and running — the provided
> configuration does not publish any ports, so without Traefik Zot will not be accessible

> **Note:** if you set up Traefik earlier, make sure that the `private-https` entrypoint in your `traefik.yml` has the
> same `readTimeout` and `allowEncodedSlash` values as the
> [Traefik static config](../traefik/resources/configs/traefik.yml) — otherwise pushing large images and opening some
> pages of the web UI may fail

> **Tip:** Zot can also work as a pull-through cache for public registries such as Docker Hub: it keeps a local copy of
> the images your nodes pull through it, which speeds up repeated pulls and helps you avoid rate limits. This guide
> uses Zot only as a registry for your own images and does not configure the cache — see the
> [mirroring docs](https://zotregistry.dev/v2.1.24/articles/mirroring/) if you need it

## Setup

### 1. Review the users and their permissions

Zot has no user management in the web UI: users and passwords come from an `htpasswd` file, and permissions are set in
[config.json](./resources/config/config.json). The provided configuration defines three users and gives no access
without a login, except for the [metrics](#7-check-the-metrics)

| User     | Used by                  | `read` | `create` | `update` | `delete` |
|----------|--------------------------|--------|----------|----------|----------|
| `admin`  | You, in the UI and CLI   | Yes    | Yes      | Yes      | Yes      |
| `runner` | CI jobs that push images | Yes    | Yes      | Yes      | No       |
| `deploy` | Servers that pull images | Yes    | No       | No       | No       |

- **read**: list and pull images
- **create**: push new images and tags
- **update**: overwrite existing tags (e.g. `latest`)
- **delete**: delete images

The actions do not include each other, so every rule lists all the actions it allows. The rules live in two places under
`accessControl`:

- **repositories**: rules for the repositories that match a pattern, where `**` matches all of them. If several patterns
  match a repository, only the longest one applies
- **adminPolicy**: rules that apply to every repository, no matter which pattern matches

### 2. Review the image retention rules

Without retention rules, Zot keeps every pushed tag until you delete it. The rules under `storage` → `retention` in
[config.json](./resources/config/config.json) clean up old images automatically, separately in each repository

- The `latest` tag is always kept
- A release tag (e.g. `v1`, `v1.2`, `v1.2.0`) is kept if it is among the 10 most recently pushed or the 10 most
  recently pulled release tags
- Any other tag is kept if it is among the 10 most recently pushed or the 10 most recently pulled of the other tags
- Release tags and other tags are counted separately, so frequent development builds do not push out the releases
- Tags that do not meet these rules are deleted
- Images left without a tag (e.g. after `latest` is overwritten) are deleted once they are older than 24 hours

Adjust the rules to your needs before the deployment

- **mostRecentlyPushedCount**, **mostRecentlyPulledCount**: how many tags to keep. A tag is kept if it meets at least
  one of the two rules
- **patterns**: regular expressions for the tag names. The first matching entry in `keepTags` applies, and an entry
  without counts keeps all its tags. Pre-release tags (e.g. `v1.2.0-rc1`) and tags without the `v` prefix (e.g.
  `1.2.0`) do not match the release pattern, so they are counted with the other tags
- **delay**: how old an untagged image must be before it is deleted
- **dryRun**: set it to `true` to only log what would be deleted — useful if the registry already contains images

> **Warning:** once `keepTags` has at least one entry, tags that match none of the patterns are deleted, so keep the
> `.*` entry as the last one

### 3. Set up a users secret

1. Install the `htpasswd` utility
    - `sudo apt install apache2-utils`
2. Create the file `users` with the `admin` user, and enter a password when prompted
    - `htpasswd -cB users admin`
    - Safer, as the value stays out of the shell history, and special characters (e.g. `$`, `!`, `"`) need no escaping
3. Add the `runner` user to the file
    - `htpasswd -B users runner`
    - Do not use the `-c` flag here — it overwrites the file
4. Add the `deploy` user to the file
    - `htpasswd -B users deploy`
5. Save all three passwords in a password manager or another safe place
    - The file contains only hashes, so the passwords cannot be recovered from it later
6. Create the Docker secret from the file
    - `cat users | docker secret create zot_htpasswd -`
7. Remove the temporary file
    - `rm users`

### 4. Deploy Zot

1. Create the Zot root directory
    - `mkdir -p ~/docker/zot`
2. Move the contents of the [resources](./resources) directory into the Zot root directory
3. Remove the `.gitkeep` placeholder file from the `data` directory so that it is empty on the first start
    - `rm ~/docker/zot/data/.gitkeep`
4. Set [compose.yml](./resources/compose.yml) file property values
    - **<DOMAIN_NAME>**: the base domain name (e.g. example.com) — Zot will be accessible at registry.<DOMAIN_NAME>
    - **<UID>**: the ID of the user that will own the Zot files (`id -u`)
    - **<GID>**: the ID of the group that will own the Zot files (`id -g`)
    - **<HOST_NAME>**: the hostname of the Swarm node that stores the Zot files (`docker node ls`) — Zot is pinned to
      this node because its data lives in a local directory
    - **<GROUP_NAME>**: the Homepage group the Zot tile is placed in — use a group name from your Homepage
      configuration; if Homepage has no such group, it is created automatically with the default Homepage settings.
      Remove the Homepage labels if you do not use Homepage
5. If the node has an ARM CPU, change the binary name in the `healthcheck` section of
   [compose.yml](./resources/compose.yml) to `zot-linux-arm64`
6. Navigate to the Zot root directory and launch the Zot stack
    - `docker stack deploy -c compose.yml zot`
7. Check that the Zot service is up and running
    - `docker service ls`
8. Check the Zot Docker service logs for errors
    - `docker service logs zot_app`
9. Open `https://registry.<DOMAIN_NAME>` in your browser and sign in as `admin`

### 5. Check the vulnerability scanning

Zot scans the stored images in the background with the built-in [Trivy](https://github.com/aquasecurity/trivy) scanner,
so no extra service is needed. It only reports the vulnerabilities it finds and does not block pushing or pulling the
affected images

1. Check that Zot has started downloading the vulnerability database
    - `docker service logs zot_app 2>&1 | grep cve-db`
    - The node needs internet access to `ghcr.io`. The database is stored in the `data/_trivy` directory
2. Push a test image to the registry, if it is still empty
    - Sign in to the registry: `docker login -u admin registry.<DOMAIN_NAME>`
    - Pull a small public image: `docker pull alpine:latest`
    - Tag it for your registry: `docker tag alpine:latest registry.<DOMAIN_NAME>/alpine:latest`
    - Push it: `docker push registry.<DOMAIN_NAME>/alpine:latest`
3. Open the image in the web UI and check the **Vulnerabilities** tab
    - The results may take a while to appear, as the database has to be downloaded first
4. (Optional) Change how often the database is updated
    - Set `updateInterval` in the `cve` section of [config.json](./resources/config/config.json) — the default value
      in this guide is `24h`, and the minimum is `2h`
    - Restart the service to apply the change: `docker service update --force zot_app`

### 6. Tag and deploy your images

This flow uses three environments: pull request builds go to dev, and only released versions go to stage and prod

| Build        | Tag                           | Deployed to    | Reference in `compose.yml`               |
|--------------|-------------------------------|----------------|------------------------------------------|
| Pull request | `pr-<PR_NUMBER>-<COMMIT_SHA>` | Dev            | Tag only                                 |
| Release      | `v<MAJOR>.<MINOR>.<PATCH>`    | Stage and prod | Tag and digest: `v1.2.3@sha256:<DIGEST>` |

- **Pull request tag** (e.g. `pr-42-5eb18d8`): shows the pull request and the commit the image was built from. The
  commit SHA gives every build its own tag, so a new build does not overwrite the previous one
- **Release tag** (e.g. `v1.2.3`): the human-readable version, the same as the Git tag of the release
- **Digest** (`sha256:<DIGEST>`): calculated automatically from the image content. A tag can be moved to another image,
  while a digest always points to the same one, so stage and prod are guaranteed to run the identical image

#### Push the images

The images are built by CI jobs, e.g. on a [GitHub self-hosted runner](../../guides/other/github-self-hosted-runner),
and pushed as the `runner` user. GitHub-hosted runners cannot reach a registry that is available only in your private
network

1. Save the password of the `runner` user as a GitHub Actions secret
    - In the GitHub repository, open **Settings** → **Secrets and variables** → **Actions** and create the
      `ZOT_RUNNER_PASSWORD` repository secret
2. Add a step that signs in to the registry to your workflow

    ```yaml
    - name: Sign in to the registry
      uses: docker/login-action@v4
      with:
        registry: registry.<DOMAIN_NAME>
        username: runner
        password: ${{ secrets.ZOT_RUNNER_PASSWORD }}
    ```

3. Tag the pull request builds with the pull request number and the commit SHA
    - Example of a GitHub Actions step. Use the tag in the next steps as `${{ steps.tag.outputs.value }}`

      ```yaml
      - name: Set the image tag
        id: tag
        env:
          PR_NUMBER: ${{ github.event.pull_request.number }}
          # Do not use github.sha here: for pull requests, it is the SHA of a temporary merge commit
          COMMIT_SHA: ${{ github.event.pull_request.head.sha }}
        run: echo "value=pr-${PR_NUMBER}-${COMMIT_SHA::7}" >> "$GITHUB_OUTPUT"
      ```

    - Set `ref: ${{ github.event.pull_request.head.sha }}` for the `actions/checkout` step. By default, it checks out
      the pull request merged with the target branch, so the image would not match the commit in its tag

4. Tag the release builds with the version from the Git tag (e.g. `v1.2.3`)
    - In a workflow triggered by a Git tag, the version is available as `${{ github.ref_name }}`
    - Build each release only once, and never push a different image under an existing version tag
5. Add a step that builds and pushes the image
    - For the release builds, replace `${{ steps.tag.outputs.value }}` with `${{ github.ref_name }}`

      ```yaml
      - name: Build and push the image
        uses: docker/build-push-action@v7
        with:
          context: .
          push: true
          tags: registry.<DOMAIN_NAME>/<IMAGE_NAME>:${{ steps.tag.outputs.value }}
      ```

> **Warning:** if the repository is public, do not run pull requests from forks on a self-hosted runner — they can
> execute any code inside your network

#### Deploy the images

1. Sign in to the registry on a Swarm manager node as the `deploy` user
    - `docker login -u deploy registry.<DOMAIN_NAME>`
2. Deploy the pull request image to dev
    - Set the image in `compose.yml`: `image: registry.<DOMAIN_NAME>/<IMAGE_NAME>:pr-<PR_NUMBER>-<COMMIT_SHA>`
    - Deploy the stack: `docker stack deploy --with-registry-auth -c compose.yml <STACK_NAME>`
    - The `--with-registry-auth` flag passes the registry login to the Swarm nodes, so that they can pull the image
3. Merge the pull request and release a new version
4. Get the digest of the released image
    - `docker buildx imagetools inspect registry.<DOMAIN_NAME>/<IMAGE_NAME>:v1.2.3`
    - In GitHub Actions, it is also available as the `digest` output of `docker/build-push-action`
5. Deploy the released image to stage with the same command as for dev
    - Set the image in `compose.yml`: `image: registry.<DOMAIN_NAME>/<IMAGE_NAME>:v1.2.3@sha256:<DIGEST>`
    - Docker uses only the digest and ignores the tag, so always update both of them together
6. Test the release on stage
    - If it has a bug, fix it and release the next version (e.g. `v1.2.4`) — prod skips the broken one
7. Deploy the same tag and digest to prod
    - Do not rebuild the image: a new build can contain newer dependencies that were not tested on stage

> **Note:** the [retention rules](#2-review-the-image-retention-rules) also apply to the deployed images. Pull request
> tags are counted separately from the release tags, so they do not push out the releases. An image that has lost all
> its tags is deleted after 24 hours, even if it is deployed by digest

### 7. Check the metrics

Zot exposes metrics in the Prometheus format at `/metrics`, including the storage used by each repository, the number of
pushes and pulls, and the results of the image cleanup

1. Open `https://registry.<DOMAIN_NAME>/metrics` in your browser and check that the list of metrics is displayed
2. (Optional) Add Zot to your monitoring system
    - The scrape target is `zot_app:5000` for services in the `reverse-proxy` network
    - Do not set a username and password for the scrape — Zot rejects them unless the user is listed in the `metrics`
      section described below

> **Note:** the metrics are readable without a login, so that a monitoring system can collect them without a password.
> They do not give access to the images, but they show the repository names and sizes to anyone who can reach Zot. To
> require a login, replace `"anonymousPolicy": ["read"]` with `"users": ["<USERNAME>"]` in the `accessControl` →
> `metrics` section of [config.json](./resources/config/config.json)

### 8. Change a password or add a user

Docker secrets cannot be edited, so to change the users, you need to recreate the secret. Zot is unavailable until it is
deployed again, but the stored images are not affected

1. If you add a new user, add its permissions to `accessControl` in [config.json](./resources/config/config.json)
    - Without a matching rule, the user can sign in but has no access to the images
2. Create the `users` file again with **all** the users, as described in
   [Set up a users secret](#3-set-up-a-users-secret), but do not create the Docker secret yet
    - Enter the current passwords for the users that do not change
3. Remove the Zot stack
    - `docker stack rm zot`
4. Remove the old secret
    - `docker secret rm zot_htpasswd`
    - If Docker reports that the secret is in use, wait a few seconds for the stack to stop and try again
5. Create the new secret from the file
    - `cat users | docker secret create zot_htpasswd -`
6. Remove the temporary file
    - `rm users`
7. Navigate to the Zot root directory and launch the Zot stack
    - `docker stack deploy -c compose.yml zot`
8. Check that the Zot service is up and running
    - `docker service ls`
9. Check the Zot Docker service logs for errors
    - `docker service logs zot_app`
10. Update the changed password everywhere it is used
    - **runner**: the `ZOT_RUNNER_PASSWORD` secret in GitHub
    - **deploy**: run `docker login -u deploy registry.<DOMAIN_NAME>` on the Swarm manager node again, then redeploy
      your services with the `--with-registry-auth` flag, as the Swarm nodes keep using the old password until then

## Materials

- [Zot Website](https://zotregistry.dev/v2.1.24/)
- [Zot Docs](https://zotregistry.dev/v2.1.24/general/whats-new/)
- [Zot GitHub Repo](https://github.com/project-zot/zot)