# 1. Login

1. Start Eclipse Enclave:

```enclave```

2. Select a harness to use. 

3. Login through the wizard.

4. Run a test prompt

# 2. Base image and features

1. Observe the base image and available features

```enclave info```

```enclave features```

2. Check if go is installed in the container

```enclave shell```

```go version```

```exit```

3. Start shell with the go feature

```enclave shell --features +golang-dev```

```go version```

```exit```

# X. Custom tools and images

You can add development tools as a custom feature or supply your own Dockerfile. Both examples below install Go using the `golang-go` apt package. Go is absent from Enclave's default environment.

## Option A: Create a feature

1. In this workshop repository, create `extensions/features/workshop-tools/spec.yaml`:

```yaml
schemaVersion: "1"
kind: mixin
name: workshop-tools
description: Go workshop tools
defaultEnabled: false
aptPackages:
  - golang-go
```

2. Commit the feature definition. From the workshop directory, install and enable it:

```sh
enclave features add ./extensions --name workshop-tools
enclave shell --features +workshop-tools
```

3. Inside the sandbox, check the tools:

```sh
go version
exit
```

For installation steps beyond apt packages, add an `install.sh` alongside the manifest. Custom coding agents use `enclave tools add` instead. See the [extension documentation](https://github.com/eclipse-enclave/enclave/blob/main/docs/extensions/README.md).

## Option B: Use your Dockerfile

1. Create the [Dockerfile](Dockerfile) in the workshop directory.

```dockerfile
FROM debian:trixie-slim

RUN apt-get update \
    && apt-get install -y --no-install-recommends golang-go \
    && rm -rf /var/lib/apt/lists/*

CMD ["go", "version"]
```

2. Build the image and show that Go is installed:

```sh
docker build -t workshop-base:latest .
docker run --rm workshop-base:latest
```

The container prints `go version ...` and exits.

3. Use the image as Enclave's base with optional features disabled:

```sh
enclave shell --base-image workshop-base:latest --features none
```

Inside the sandbox, check Go:

```sh
go version
exit
```

Enclave adds its agent and runtime layers on top of your image. Use a Debian/Ubuntu-style base with apt and Bash. You can also reference your Dockerfile through a `devcontainer.json`. See the [image documentation](https://github.com/eclipse-enclave/enclave/blob/main/docs/tools.md#base-images).
