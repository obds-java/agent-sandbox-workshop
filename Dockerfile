FROM debian:trixie-slim

RUN apt-get update \
    && apt-get install -y --no-install-recommends golang-go \
    && rm -rf /var/lib/apt/lists/*

CMD ["go", "version"]
