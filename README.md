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

A Docker image of the [GenieACS simulator](https://github.com/zaidka/genieacs-sim): fake TR-069 CPE devices that connect to an ACS, so you can test a GenieACS deployment without hardware.

## Features

- Runs the upstream GenieACS simulator (`genieacs-sim`) against any ACS you point it at.
- Default target `http://genieacs:7547/`, the CWMP port of the `genieacs` service in [genieacs-container](https://github.com/GeiserX/genieacs-container).
- Simulates one device by default, or as many as you ask for with `-p`.
- Multi-arch image for amd64 and arm64.
- Ships as the `--profile testing` service of genieacs-container's Compose stack.

## Quick start

With the genieacs-container Compose stack, the simulator is one profile away:

```bash
curl -fsSLO https://raw.githubusercontent.com/GeiserX/genieacs-container/main/docker-compose.yml
docker compose --profile testing up -d
```

Open http://localhost:3000 and the simulated device appears under Devices after its first inform. To run it against another ACS, and for the simulator's options, see [Getting started](https://github.com/GeiserX/genieacs-sim-container/blob/main/docs/getting-started.md).

## Documentation

- [Getting started](https://github.com/GeiserX/genieacs-sim-container/blob/main/docs/getting-started.md): with genieacs-container, or on its own against any ACS
- [Usage](https://github.com/GeiserX/genieacs-sim-container/blob/main/docs/usage.md): the simulator's options, more devices, another data model

## Related projects

Part of the GenieACS family: [genieacs-container](https://github.com/GeiserX/genieacs-container), [genieacs-ansible](https://github.com/GeiserX/genieacs-ansible), [genieacs-mcp](https://github.com/GeiserX/genieacs-mcp), [genieacs-ha](https://github.com/GeiserX/genieacs-ha), [genieacs-services](https://github.com/GeiserX/genieacs-services). The full list is in [genieacs-container's related projects](https://github.com/GeiserX/genieacs-container/blob/main/docs/related.md).

## Support this project

**Disclosure.** The hosting and hardware links below, and the offers on the referrals hub, are affiliate or referral links: if you sign up or buy through them, the maintainer earns a commission at no extra cost to you.

- 20% off your first plan at [Hostinger VPS](https://www.hostinger.com/vps-hosting?REFERRALCODE=ZETQINFOOMAB) (code `ZETQINFOOMAB`): a Linux VPS, ready for Docker, to run the simulator next to a test ACS.
- $20 of starter credit at [Railway](https://railway.com?referralCode=QfZlHJ): running the simulator image as a managed container, no server to look after.
- Seeed's current referral promotions at [Seeed Studio](https://www.seeedstudio.com/?ref=z9chjIn) (code `z9chjIn`; they vary and are not always on): mini PCs and single-board computers for a homelab test bench.

Every GeiserX discount and way to help is on [geiserx.github.io/referrals](https://geiserx.github.io/referrals/).

[CashPilot](https://github.com/GeiserX/CashPilot) is a self-hosted dashboard that runs passive-income apps on hardware you already have. What it earns depends on your country, ISP and hardware. Its sign-up links are referral links that also support these projects.

A star on GitHub helps other people find the project. You can also back the work on [GitHub Sponsors](https://github.com/sponsors/geiserx), [Patreon](https://www.patreon.com/geiser) or [Buy Me a Coffee](https://www.buymeacoffee.com/geiser).

## License

[GPL-3.0-or-later](https://github.com/GeiserX/genieacs-sim-container/blob/main/LICENSE)
