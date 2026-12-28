FROM node:26.15.1-bookworm-slim@sha256:91800df00693b328158b9ed5ed77eb28d63afdba500fed37789eed57dc17e214 AS client-build
WORKDIR /build
COPY package.json package-lock.json ./
RUN npm ci
COPY scripts/build-client.mjs ./scripts/
COPY site/app ./site/app
COPY site/styles ./site/styles
COPY data/personas.json data/runtime-assets.json ./data/
RUN npm run build

FROM node:26.15.1-bookworm-slim@sha256:91800df00693b328158b9ed5ed77eb28d63afdba500fed37789eed57dc17e214

ENV NODE_ENV=production \
    HOST=0.0.0.0 \
    PORT=4176 \
    SPR_DB_PATH=/app/var/spr.sqlite
WORKDIR /app
COPY --chown=node:node package.json ./
COPY --chown=node:node server ./server
COPY --chown=node:node site/index.html ./site/index.html
COPY --from=client-build --chown=node:node /build/site/dist ./site/dist
COPY --chown=node:node data/personas.json data/media-provenance.json data/runtime-assets.json ./data/
COPY --chown=node:node assets ./assets
RUN mkdir -p /app/var && chown node:node /app/var
USER node
EXPOSE 4176
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s CMD node -e "fetch('http://127.0.0.1:4176/api/v1/health').then(r=>process.exit(r.ok?0:1)).catch(()=>process.exit(1))"
CMD ["node", "server/index.mjs"]
