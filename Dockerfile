# syntax=docker/dockerfile:1

# ---- build the client ----
FROM oven/bun:1.4.5 AS build
WORKDIR /app
COPY package.json bun.lock ./
RUN bun install --frozen-lockfile
COPY . .
RUN bun run build

# ---- runtime ----
FROM oven/bun:1.4.5
WORKDIR /app
ENV NODE_ENV=production \
    PORT=3000 \
    COVE_DB=/data/cove.db \
    COVE_UPLOAD_DIR=/data/uploads

COPY package.json bun.lock ./
RUN bun install --frozen-lockfile --production
COPY --from=build /app/dist ./dist
COPY server ./server
COPY shared ./shared
COPY uploads ./uploads

RUN mkdir -p /data
VOLUME ["/data"]
EXPOSE 3000

HEALTHCHECK --interval=30s --timeout=5s --start-period=20s --retries=3 \
  CMD bun -e "const port = process.env.PORT ?? 3000; const res = await fetch('http://127.0.0.1:' + port + '/api/health'); if (!res.ok) process.exit(1)"

CMD ["bun", "server/index.ts"]
