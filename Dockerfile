# ==============================================================================
# Dockerfile: ms-auth (Node.js TypeScript - Multi-Stage Alpine 3.21 Mínimo)
# ==============================================================================

# Etapa 1: Compilación TypeScript
FROM node:20-alpine AS builder

WORKDIR /app

COPY package*.json tsconfig.json ./
RUN npm ci

COPY src ./src
RUN npm run build && npm prune --omit=dev

# Etapa 2: Imagen mínima sobre Alpine 3.21 con solo runtime nodejs (sin npm/yarn/curl)
FROM alpine:3.21 AS runner

WORKDIR /app

RUN apk add --no-cache nodejs && \
    addgroup -g 10001 nodejs && \
    adduser -u 10001 -G nodejs -s /sbin/nologin -D nodejs

ENV NODE_ENV=production \
    PORT=8001

COPY --chown=nodejs:nodejs package.json ./
COPY --from=builder --chown=nodejs:nodejs /app/node_modules ./node_modules
COPY --from=builder --chown=nodejs:nodejs /app/dist ./dist

# Usuario no-root para seguridad DevSecOps
USER nodejs

EXPOSE 8001

HEALTHCHECK --interval=15s --timeout=3s --start-period=5s --retries=3 \
  CMD node -e "fetch('http://127.0.0.1:8001/health').then(r=>process.exit(r.ok?0:1)).catch(()=>process.exit(1))"

CMD ["node", "dist/index.js"]
