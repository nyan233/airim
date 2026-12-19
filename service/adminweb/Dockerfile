FROM node:22-bookworm-slim AS build
WORKDIR /app
COPY service/adminweb/package.json service/adminweb/package-lock.json ./
RUN npm ci --no-audit --no-fund
COPY service/adminweb/index.html service/adminweb/vite.config.js ./
COPY service/adminweb/src/ ./src/
RUN npm run build

FROM node:22-alpine
WORKDIR /app
COPY --from=build /app/dist ./dist
COPY service/adminweb/server.mjs service/adminweb/monitor.mjs ./
COPY service/adminweb/LICENSE.vue-element-admin ./LICENSE.vue-element-admin
USER node
EXPOSE 8080
HEALTHCHECK --interval=10s --timeout=3s CMD node -e "fetch('http://127.0.0.1:8080/healthz').then(r=>process.exit(r.ok?0:1)).catch(()=>process.exit(1))"
CMD ["node", "server.mjs"]
