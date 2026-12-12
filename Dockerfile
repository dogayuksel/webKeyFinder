# syntax=docker/dockerfile:1.29

# Build wasm module
FROM emscripten/emsdk AS wasm-builder

WORKDIR /usr/app
COPY packages/key-finder-wasm .
RUN make release


# Build web
FROM node:24-alpine AS web-builder

WORKDIR /usr/app

COPY package.json pnpm-lock.yaml pnpm-workspace.yaml ./
COPY packages ./packages
COPY --from=wasm-builder --link /usr/app/dist ./packages/key-finder-wasm/dist

RUN corepack enable
RUN pnpm install --frozen-lockfile
RUN pnpm --filter key-finder-web build


FROM node:24-alpine AS runner

RUN addgroup -g 1001 -S runners && adduser -S runner -u 1001 -G runners

WORKDIR /usr/app
RUN corepack enable && corepack prepare pnpm@12 --activate
RUN pnpm init && pnpm add serve
COPY --from=web-builder --chown=1001:1001 --link /usr/app/packages/key-finder-web/dist/ ./dist/

USER runner
EXPOSE 3000
CMD ["pnpm", "exec", "serve", "./dist", "-l", "3000", "-s"]
