# syntax=docker/dockerfile:1

ARG GENIEACS_SIM_REPO=https://github.com/zaidka/genieacs-sim.git
ARG GENIEACS_SIM_REF=be391cab6d586a1e98cd65e57f7cd7ae715be791

FROM node:26-alpine AS builder

ARG GENIEACS_SIM_REPO
ARG GENIEACS_SIM_REF

RUN apk add --no-cache git

WORKDIR /opt/genieacs-sim
RUN git init \
    && git remote add origin "${GENIEACS_SIM_REPO}" \
    && git fetch --depth 1 origin "${GENIEACS_SIM_REF}" \
    && git checkout --detach FETCH_HEAD \
    && rm -rf .git \
    && npm install --omit=dev --no-audit --no-fund \
    && npm cache clean --force

FROM node:26-alpine

LABEL org.opencontainers.image.title="genieacs-sim-container" \
      org.opencontainers.image.description="Docker container for the GenieACS TR-069/CWMP CPE simulator" \
      org.opencontainers.image.url="https://github.com/GeiserX/genieacs-sim-container" \
      org.opencontainers.image.source="https://github.com/GeiserX/genieacs-sim-container" \
      org.opencontainers.image.documentation="https://github.com/GeiserX/genieacs-sim-container/tree/main/docs" \
      org.opencontainers.image.licenses="GPL-3.0-or-later" \
      org.opencontainers.image.authors="Sergio Fernandez <acsdesk@protonmail.com>"

RUN apk upgrade --no-cache \
    && apk add --no-cache tini

# The CA bundle must postdate the eMudhra distrust (20261020-r0); its own line, so a
# cached layer of the line above cannot keep the old bundle. Node's built-in roots
# still trust those intermediates, so verify against the system bundle instead.
RUN apk upgrade --no-cache ca-certificates-bundle
ENV NODE_OPTIONS=--use-openssl-ca

WORKDIR /opt/genieacs-sim

COPY --from=builder --chown=node:node /opt/genieacs-sim /opt/genieacs-sim
COPY --chown=node:node models/ /opt/genieacs-sim/models/
COPY scripts/docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh
RUN chmod 0755 /usr/local/bin/docker-entrypoint.sh

ENV ACS_URL=http://genieacs:7547/ \
    SIM_PROCESSES=1 \
    SIM_WAIT=1000 \
    SIM_SERIAL=0 \
    SIM_DATA_MODEL=tr098

USER 1000:1000

ENTRYPOINT ["/sbin/tini", "--", "/usr/local/bin/docker-entrypoint.sh"]
CMD []
