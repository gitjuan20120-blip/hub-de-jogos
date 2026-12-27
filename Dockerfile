# Dockerfile leve em Dart puro para hospedar o Servidor Online Multiplayer
# do aplicativo para Computador (Windows/macOS/Linux), Android e iOS pela Internet.
# Compatível com Render, Railway, Fly.io, Cloud Run e Docker local.

FROM dart:stable AS build

WORKDIR /app
RUN printf 'name: detetive_forense\ndescription: Online Hub Server\nenvironment:\n  sdk: ">=3.5.0 <4.0.0"\n' > pubspec.yaml && \
    dart pub get

COPY app/bin/online_server.dart ./bin/online_server.dart
COPY app/lib/core/models ./lib/core/models
COPY app/lib/online ./lib/online
COPY app/lib/games ./lib/games

RUN dart compile exe bin/online_server.dart -o /online_server

FROM debian:bookworm-slim

RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates && \
    rm -rf /var/lib/apt/lists/*

COPY --from=build /online_server /usr/local/bin/online_server

ENV PORT=8080
EXPOSE 8080

CMD ["/usr/local/bin/online_server"]
