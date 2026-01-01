ARG CONCURRENTLY_VERSION=9.x
FROM node:22-alpine AS node-builder
RUN apk add --no-cache jq make perl ca-certificates
RUN npm install -g concurrently@${CONCURRENTLY_VERSION} @yao-pkg/pkg

FROM node-builder AS concurrently
WORKDIR /usr/local/lib/node_modules/concurrently
ENV PKG_CACHE_PATH=/tmp/pkg-cache
RUN --mount=type=cache,target=/tmp/pkg-cache \
    tmp="$(mktemp)" \
    && jq ' \
    .devDependencies = (.devDependencies // {}) + (.dependencies // {}) \
    | del(.dependencies) \
    | .pkg = {"assets": ["package.json"], "scripts": ["dist/**/*.js"]} \
    ' package.json > "$tmp" \
    && mv "$tmp" package.json \
    && pkg . --target linuxstatic --public \
    && ./concurrently --version

FROM scratch
WORKDIR /
COPY --from=concurrently /usr/local/lib/node_modules/concurrently/concurrently .
ENV PATH="/:${PATH}"
ENTRYPOINT ["concurrently"]
CMD ["--help"]
