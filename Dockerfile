
FROM rust:1-bookworm AS chef
RUN cargo install cargo-chef --locked
WORKDIR /app

FROM chef AS planner
COPY . .
RUN cargo chef prepare --recipe-path recipe.json

FROM chef AS builder
RUN apt-get update && apt-get install -y \
    libgtk-3-dev \
    libayatana-appindicator3-dev \
    libxdo-dev \
    pkg-config \
    && rm -rf /var/lib/apt/lists/*
COPY --from=planner /app/recipe.json recipe.json
RUN cargo chef cook --release --recipe-path recipe.json
COPY . .
RUN cargo build --release -p clipboardwire

FROM debian:bookworm-slim AS runtime

ARG PUID=1001
ARG PGID=1001

RUN apt-get update && apt-get install -y \
    libgtk-3-0 \
    libayatana-appindicator3-1 \
    libxdo3 \
    ca-certificates \
    bash \
    && rm -rf /var/lib/apt/lists/*

RUN groupadd -g ${PGID} cw && \
    useradd -u ${PUID} -g ${PGID} -M -s /bin/sh cw

COPY --from=builder --chown=${PUID}:${PGID} /app/target/release/clipboardwire /usr/local/bin/clipboardwire

USER ${PUID}:${PGID}

EXPOSE 8484

HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
    CMD bash -c '</dev/tcp/localhost/8484'

CMD ["clipboardwire", "serve"]
