<p align="center">
  <img src="https://raw.githubusercontent.com/GeiserX/genieacs-sim-container/main/docs/images/banner.svg" alt="genieacs-sim-container" width="900"/>
</p>

<h1 align="center">genieacs-sim-container</h1>

<p align="center">
  <a href="https://github.com/GeiserX/genieacs-sim-container/releases"><img src="https://img.shields.io/github/v/release/GeiserX/genieacs-sim-container" alt="Release"></a>
  <a href="https://github.com/GeiserX/genieacs-sim-container/blob/main/LICENSE"><img src="https://img.shields.io/github/license/GeiserX/genieacs-sim-container" alt="License"></a>
  <a href="https://hub.docker.com/r/drumsergio/genieacs-sim-container"><img src="https://img.shields.io/docker/pulls/drumsergio/genieacs-sim-container" alt="Docker Pulls"></a>
  <a href="https://owndata.club/projects/genieacs/"><img src="https://owndata.club/assets/badge/member.svg" alt="Member of OwnDataClub"></a>
</p>

A Docker image of the [GenieACS simulator](https://github.com/zaidka/genieacs-sim) for testing TR-069 and CWMP deployments without physical CPE hardware.

## Features

- Runs upstream `genieacs-sim` against any ACS URL, defaulting to `http://genieacs:7547/`.
- Configures device count, start delay, serial offset, and data model through environment variables or direct CLI flags.
- Includes built-in TR-098 (`tr098`) and TR-181 (`tr181`) sample data models, plus support for mounted CSV or JSON files.
- Runs as a non-root user (`node`, UID 1000) under `tini` for fast `SIGTERM` shutdowns.
- Multi-arch image for `linux/amd64` and `linux/arm64`.
- Ships as the `--profile testing` service in [genieacs-container](https://github.com/GeiserX/genieacs-container) and includes a standalone [docker-compose.yml](docker-compose.yml).

## Quick start

Run the full GenieACS stack with one simulated device using the included [docker-compose.yml](docker-compose.yml):

```bash
docker compose up -d
```

Or enable the simulator in [genieacs-container](https://github.com/GeiserX/genieacs-container):

```bash
curl -fsSLO https://raw.githubusercontent.com/GeiserX/genieacs-container/main/docker-compose.yml
docker compose --profile testing up -d
```

Open http://localhost:3000 to see device `000000` appear under Devices after its first inform.

To simulate 5 TR-181 devices against an existing ACS:

```bash
docker run -d --name genieacs-sim \
  -e ACS_URL=http://acs.example.com:7547/ \
  -e SIM_PROCESSES=5 \
  -e SIM_DATA_MODEL=tr181 \
  drumsergio/genieacs-sim-container:1.1.0
```

## Documentation

- [Getting started](docs/getting-started.md): Compose stacks and standalone runs against any ACS.
- [Usage](docs/usage.md): environment variables, CLI flags, built-in TR-098/TR-181 models, and custom data models.
- [Changelog](CHANGELOG.md): release history.
- [Tidy report](docs/tidy-report.md) and [User journeys](docs/user-journeys.md): audit and end-to-end verification records.

## Related projects

Part of the GenieACS family: [genieacs-container](https://github.com/GeiserX/genieacs-container), [genieacs-ansible](https://github.com/GeiserX/genieacs-ansible), [genieacs-mcp](https://github.com/GeiserX/genieacs-mcp), [genieacs-ha](https://github.com/GeiserX/genieacs-ha), [genieacs-services](https://github.com/GeiserX/genieacs-services). The full list is in [genieacs-container's related projects](https://github.com/GeiserX/genieacs-container/blob/main/docs/related.md).

## Useful tools & discounts

If you need somewhere to run the simulator next to a test ACS, these pair well with genieacs-sim-container:

- **[Hostinger VPS](https://www.hostinger.com/vps-hosting?REFERRALCODE=ZETQINFOOMAB)** — a Docker-ready Linux VPS to run the simulator beside a test ACS; **up to 20% off** your first 12+ month plan (code `ZETQINFOOMAB`).
- **[Railway](https://railway.com?referralCode=QfZlHJ)** — run the simulator image as a managed container, with no server to look after; **$20 credit** when you upgrade to a paid plan.
- **[CashPilot](https://github.com/GeiserX/CashPilot)** — another project by the same author: a self-hosted dashboard that puts idle homelab hardware to work.
- More tools and discounts across GeiserX projects: **[geiserx.github.io/referrals](https://geiserx.github.io/referrals/)**.

<sub>Some links above may be affiliate links — if you use them, the author may earn a small commission at no extra cost to you, which helps keep this project maintained. Direct support: [GitHub Sponsors](https://github.com/sponsors/geiserx) · [Buy Me a Coffee](https://www.buymeacoffee.com/geiser).</sub>

## License

Open-source use is licensed under [GPL-3.0-or-later](LICENSE).

**Commercial Licensing:** Want to embed or bundle this project inside a closed-source or proprietary product without GPL-3.0 copyleft obligations? Commercial licenses are available — contact [acsdesk@protonmail.com](mailto:acsdesk@protonmail.com).
