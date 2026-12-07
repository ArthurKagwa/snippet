# Build from the repository root:
#   docker build -f server/Dockerfile -t snippet-rc-admin .
FROM dart:stable AS build
WORKDIR /app
COPY packages/rc_contract /app/packages/rc_contract
COPY server /app/server
WORKDIR /app/server
RUN dart pub get
RUN dart compile exe bin/server.dart -o /app/snippet-rc-admin

FROM debian:bookworm-slim
RUN apt-get update \
  && apt-get install -y --no-install-recommends ca-certificates \
  && rm -rf /var/lib/apt/lists/*
COPY --from=build /app/snippet-rc-admin /snippet-rc-admin
ENV PORT=8080
EXPOSE 8080
USER nobody
ENTRYPOINT ["/snippet-rc-admin"]
