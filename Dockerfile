# Multi-stage Dockerfile para hospedar o Hub de Jogos (Web + Servidor Online WebSocket)
# Compatível com Render, Railway, Fly.io, Cloud Run e Docker local.

FROM ghcr.io/cirruslabs/flutter:stable AS builder

WORKDIR /workspace
COPY app/ /workspace/app/

WORKDIR /workspace/app
RUN flutter config --enable-web && \
    flutter pub get && \
    flutter build web --release --no-tree-shake-icons && \
    dart compile exe bin/online_server.dart -o /workspace/online_server

FROM debian:bookworm-slim

RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates && \
    rm -rf /var/lib/apt/lists/*

WORKDIR /srv/hub
COPY --from=builder /workspace/online_server /srv/hub/online_server
COPY --from=builder /workspace/app/build/web /srv/hub/web

ENV PORT=8080
ENV WEB_DIR=/srv/hub/web
EXPOSE 8080

CMD ["/srv/hub/online_server"]
