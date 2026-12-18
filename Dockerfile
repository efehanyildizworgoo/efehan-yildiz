FROM node:22.24.0-alpine3.24@sha256:c61d3350ca158f233d0089b94230c2225bbad04cf25d7c7b9f7dd1a113ff8a75 AS deps
RUN test "$(node -v)" = "v22.24.0"
WORKDIR /app
COPY package*.json ./
RUN npm ci
FROM node:22.24.0-alpine3.24@sha256:c61d3350ca158f233d0089b94230c2225bbad04cf25d7c7b9f7dd1a113ff8a75 AS builder
RUN test "$(node -v)" = "v22.24.0"
WORKDIR /app
COPY --from=deps /app/node_modules ./node_modules
COPY . .
RUN npm run build && npm prune --omit=dev --ignore-scripts
FROM node:22.24.0-alpine3.24@sha256:c61d3350ca158f233d0089b94230c2225bbad04cf25d7c7b9f7dd1a113ff8a75 AS runner
RUN test "$(node -v)" = "v22.24.0"
WORKDIR /app
ENV NODE_ENV=production PORT=3000 HOSTNAME=0.0.0.0 UPLOAD_DIR=/app/data/uploads
ARG REVISION
LABEL org.opencontainers.image.revision=$REVISION
RUN addgroup -g 1001 -S nextjs && adduser -S nextjs -u 1001 -G nextjs
COPY --from=builder --chown=nextjs:nextjs /app/.next/standalone ./
COPY --from=builder --chown=nextjs:nextjs /app/node_modules ./node_modules
COPY --from=builder --chown=nextjs:nextjs /app/.next/static ./.next/static
COPY --from=builder --chown=nextjs:nextjs /app/public ./public
COPY --from=builder --chown=nextjs:nextjs /app/scripts/start.sh /app/scripts/runtime-check.cjs ./scripts/
RUN mkdir -p /app/data/uploads && chown -R nextjs:nextjs /app/data && chmod +x ./scripts/start.sh
USER nextjs
EXPOSE 3000
CMD ["sh","./scripts/start.sh"]
