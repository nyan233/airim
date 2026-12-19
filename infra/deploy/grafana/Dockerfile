FROM node:22-alpine AS dashboards
COPY build.mjs /build.mjs
RUN node /build.mjs /dashboards

FROM grafana/grafana:13.4.0
COPY grafana.ini /etc/grafana/grafana.ini
COPY provisioning/ /etc/grafana/provisioning/
COPY --from=dashboards /dashboards/ /etc/airim/dashboards/
