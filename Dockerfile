# ── Stage 1: build the Vite frontend ─────────────────────────────────────────
FROM oven/bun:1 AS builder

WORKDIR /app

# Install deps first (cached layer)
COPY package.json bun.lock ./
RUN bun install --frozen-lockfile

# Copy source and build
COPY . .

# VITE_ env vars are baked into the JS bundle at build time.
# The contract address is public (it's on-chain) so embedding it here is safe.
ARG VITE_VIETPHIN_ADDRESS=0xc2200431c4058be1cbed73b85222c1ac52e02c5e
ENV VITE_VIETPHIN_ADDRESS=$VITE_VIETPHIN_ADDRESS

RUN bun run build

# ── Stage 2: production runtime ───────────────────────────────────────────────
FROM oven/bun:1

WORKDIR /app

# Copy only what the server needs at runtime
COPY --from=builder /app/package.json ./
COPY --from=builder /app/bun.lock ./
COPY --from=builder /app/server ./server
COPY --from=builder /app/src ./src
COPY --from=builder /app/dist ./dist

# Install prod deps only
RUN bun install --frozen-lockfile --production

# Data directory for SQLite (Railway mounts a volume here via $DATA_DIR)
RUN mkdir -p /data
ENV DATA_DIR=/data

# Railway/Render inject PORT at runtime; 10000 is the Render default
ENV NODE_ENV=production
EXPOSE 10000

CMD ["bun", "run", "server/index.ts"]
