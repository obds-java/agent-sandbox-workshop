FROM mcr.microsoft.com/devcontainers/base:ubuntu24.04

ARG ENCLAVE_VERSION=1.0.1

RUN set -eu; \
    arch="$(dpkg --print-architecture)"; \
    release_url="https://github.com/eclipse-enclave/enclave/releases/download/v${ENCLAVE_VERSION}"; \
    cd /tmp; \
    curl -fsSLO "${release_url}/enclave-linux-${arch}"; \
    curl -fsSLO "${release_url}/checksums.txt"; \
    grep " enclave-linux-${arch}$" checksums.txt | sha256sum --check -; \
    install -m 0755 "enclave-linux-${arch}" /usr/local/bin/enclave; \
    rm "enclave-linux-${arch}" checksums.txt; \
    enclave version
