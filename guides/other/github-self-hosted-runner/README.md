# GitHub Self-Hosted Runner

A **self-hosted runner** is an agent that runs GitHub Actions workflow jobs on your own machine instead of a
GitHub-hosted one

Common reasons to use it:

- **Local network access** — jobs can deploy to homelab services directly, without opening any inbound ports, because
  the runner only makes outbound connections to GitHub
- **Your own hardware** — you decide how much CPU, RAM, and disk space jobs get, and can use a GPU or other devices
- **Persistent environment** — installed tools, Docker images, and build caches can be reused between runs

> **Note:** GitHub recommends using self-hosted runners only with private repositories. Anyone can fork a public
> repository and open a pull request that runs dangerous code on your machine

> **Note:** it is better to run the runner on a dedicated VM under a regular (non-root) user. Workflow code runs
> directly on the machine, and access to Docker effectively gives it root privileges, so a separate VM keeps a bad
> workflow away from your other services

## Setup

**Prerequisite:** Docker is installed on the machine; if it is not, follow the
[Docker installation guide](../../ubuntu-server-26-04/docker-installation) first

These steps add a runner to an organization; the setup for a single repository is similar

1. In the organization, go to `Settings > Actions > Runners > New runner > New self-hosted runner`
2. Choose your OS type and follow the instructions
    - The remaining steps are for Linux hosts that use systemd
3. Stop the runner if it is running in the terminal (`Ctrl+C`)
4. Install the runner as a service from the directory where it was installed
    - `sudo ./svc.sh install`
5. Start the service
    - `sudo ./svc.sh start`
6. Check that the service is up and running
    - `sudo ./svc.sh status`
7. Get the service name
    - `cat .service`
8. Check the service logs for errors
    - `sudo journalctl -u <SERVICE_NAME>`
9. Open `Settings > Actions > Runners` again and check that the runner status is `Idle`
10. Create the `.github/workflows/runner-test.yml` file in the default branch of one of your private repositories with
    the following content:

    ```yaml
    name: Runner test

    on: workflow_dispatch # Adds a button to start the workflow manually

    jobs:
      test:
        runs-on: self-hosted
        steps:
          - run: docker version
    ```

11. In that repository, go to `Actions > Runner test > Run workflow` and check that the job succeeds
    - If it fails with a Docker `permission denied` error, add the runner's user to the `docker` group with
      `sudo usermod -aG docker <USERNAME>`, restart the service with `sudo ./svc.sh stop` and `sudo ./svc.sh start`,
      and run the workflow again
12. Delete the `runner-test.yml` file, as it is no longer needed
13. (Debian/Ubuntu) Prevent `needrestart` from restarting the runner service after package upgrades, as this would
    interrupt a running job
    - `echo '$nrconf{override_rc}{qr(^actions\.runner\..+\.service$)} = 0;' | sudo tee /etc/needrestart/conf.d/actions_runner_services.conf`
14. Set up a weekly Docker cleanup, otherwise Docker images will gradually fill up the disk. Create the
    `/etc/cron.d/docker-prune` file with the following content:
    - `17 4 * * 0 root docker system prune -af --filter "until=168h"`

## Optional Steps

The runner works without these steps, but they are worth considering depending on your setup

### Limit repository access

By default, all private repositories in the organization can use the runner. A runner added to a single repository is
available only to that repository, so this section does not apply to it

1. In the organization, go to `Settings > Actions > Runner groups`
2. Open the group that contains the runner (`Default`, unless you chose another one during the installation)
3. Under `Repository access`, choose `Selected repositories`
4. Select the repositories that need the runner

### Restrict network access

A job can reach everything the runner's machine can reach, including other hosts in your local network. Set up the
firewall on your router or hypervisor rather than on the machine itself, because a job with Docker access can change the
local firewall rules. If you use the router, put the runner in a separate VLAN, because traffic within the same subnet
does not pass through the router

1. Allow outbound HTTPS connections (port `443`) to the internet, as the runner needs them to communicate with GitHub
2. Allow connections to your DNS server (port `53`)
3. Allow connections to the homelab hosts and ports your jobs deploy to
4. Block all other connections from the runner's machine to your local network

### Clean up the `_work` folder

The runner keeps checked-out repositories and build files in the `_work` folder, and the weekly Docker cleanup does not
touch it. This matters only if you have many or large repositories. Run the commands from the runner's directory

1. Check the folder size
    - `sudo du -sh _work`
2. If it takes up too much space, make sure the runner status is `Idle` in `Settings > Actions > Runners`
3. Stop the service
    - `sudo ./svc.sh stop`
4. Remove the folder of the repository you want to clean up
    - `sudo rm -rf _work/<REPOSITORY_NAME>`
    - The next job checks out the repository again, so its first run may take longer
5. Start the service
    - `sudo ./svc.sh start`

## Materials

- [Self-hosted runners reference](https://docs.github.com/en/actions/reference/runners/self-hosted-runners)
- [Adding self-hosted runners](https://docs.github.com/en/actions/how-tos/manage-runners/self-hosted-runners/add-runners)
- [Configuring the self-hosted runner application as a service](https://docs.github.com/en/actions/how-tos/manage-runners/self-hosted-runners/configure-the-application)
- [Managing access to self-hosted runners using groups](https://docs.github.com/en/actions/how-tos/manage-runners/self-hosted-runners/manage-access)
