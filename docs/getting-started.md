# Getting started

The image is published as `drumsergio/genieacs-sim-container` on Docker Hub for `linux/amd64` and `linux/arm64`. It requires only a reachable TR-069 ACS.

## With the included Compose stack

This repository includes [docker-compose.yml](../docker-compose.yml), which starts MongoDB, GenieACS, and the simulator on one Docker network:

```bash
docker compose up -d
```

Override simulator settings with environment variables:

```bash
SIM_PROCESSES=5 SIM_DATA_MODEL=tr181 docker compose up -d
```

Open http://localhost:3000 to see the simulated devices under Devices after their first inform. Stop the stack with `docker compose down`, or add `-v` to delete MongoDB data.

## With genieacs-container

[genieacs-container](https://github.com/GeiserX/genieacs-container) defines `genieacs-sim` behind its `testing` profile:

```bash
curl -fsSLO https://raw.githubusercontent.com/GeiserX/genieacs-container/main/docker-compose.yml
docker compose --profile testing up -d
```

The simulator waits for GenieACS to become healthy, then connects to `http://genieacs:7547/`. Check that it started:

- `docker logs genieacs-sim` prints `Simulator 000000 started`.
- The GenieACS UI at http://localhost:3000 lists device `000000` under Devices.

Stop it with `docker compose --profile testing down`.

## Standalone against any ACS

Configure the simulator with environment variables:

```bash
docker run -d --name genieacs-sim \
  -e ACS_URL=http://acs.example.com:7547/ \
  -e SIM_PROCESSES=1 \
  drumsergio/genieacs-sim-container:1.1.0
```

You can also pass `genieacs-sim` flags directly after the image name:

```bash
docker run -d --name genieacs-sim \
  drumsergio/genieacs-sim-container:1.1.0 \
  -u http://acs.example.com:7547/ -p 5
```

Use the CWMP URL of your ACS (port `7547` on GenieACS). If the ACS runs in Docker on the same host, attach the simulator to its network with `--network <network>` and use the container or service name as the host.

See [Usage](usage.md) for all environment variables, CLI flags, and data model options.
