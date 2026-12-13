# Basic commands

```enclave ps```

```exit```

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

# 3. Network gateway

Use two host terminals, both in the workshop directory. The gateway filters DNS and HTTP/TLS destinations outside the agent container.

1. Exit any existing agent session. In terminal A, enable restricted networking globally, allow `google.com`, and start a fresh session with request logging:

```sh
enclave network set-mode restricted --global
enclave network add-domain google.com --global
enclave --network-log requests
```

2. In terminal B, watch the demo domain's network events:

```sh
enclave network log --follow
```

3. Ask the agent in terminal A to make a request from inside the sandbox:

> Run `curl --head --fail --max-time 10 https://example.com` in your sandbox terminal. Report the command's output and exit code.

Expect a nonzero exit code and a `deny` event marked `blocked by policy`. A DNS denial usually appears as `curl: (6) Could not resolve host`. If the address was cached, the gateway's HTTP/TLS checks still block the request.

4. Ask the agent to make a request to the allowed domain:

> Run `curl --head --fail --max-time 10 https://google.com` in your sandbox terminal. Report the command's output and exit code.

Expect an HTTP response and a `pass` event in the gateway log.

5. To return to unrestricted networking for future sessions:

```sh
enclave network set-mode unrestricted --global
```

These commands save global settings for all projects. Use bare domain names in policy commands, without `https://` or paths.

Caveats:
- Rerunning curl can cause cached values to appear. If a request doesn't show up in the network logs, this could be the cause.

# 4. Git worktrees and mounts

A Git **worktree** is another checkout of the same repository, with its own directory and branch. Use it as the agent's workspace.

1. From the workshop root on the host, create a worktree and a new branch from the current commit:

```sh
git worktree add -b demo/worktree ../agent-sandbox-worktree HEAD
git worktree list
```

The new checkout contains committed files. Uncommitted changes and ignored files such as `.env` are not copied into it.

2. Enter that worktree and start the agent:

```sh
cd ../agent-sandbox-worktree
git branch --show-current
enclave --name worktree-demo
```

3. Give the agent a small task:

> Show your working directory and current Git branch. Create `WORKTREE-DEMO.txt` containing `Hello from the worktree`. Stage and commit only that file with the message `Add worktree demo file`. Report the commit hash.

Expect the branch to be `demo/worktree`. The file is written directly into the host's worktree directory.

4. Open the second host terminal in the worktree directory. List the session and inspect its mounts, replacing `$CONTAINER_NAME` with the container's `NAME` from `enclave ps`:

```sh
enclave ps
docker inspect $CONTAINER_NAME --format '{{range .Mounts}}{{println .Source "->" .Destination "RW=" .RW}}{{end}}'
```

`RW=true` means the mount is writable. Typical mounts are:

| Host content | Access inside the sandbox |
| --- | --- |
| Selected worktree directory | Read-write by default; edits immediately affect this host folder |
| Linked worktree's Git metadata and repository's shared `.git` directory | Read-write by default, enabling staging and commits; objects, refs, and hooks are shared with the original repository |
| Existing repository Git config files | Protected with read-only mounts |
| Host `~/.gitconfig`, when present | Mounted read-only and copied into the container's Git configuration |
| Enclave-managed agent settings, authentication, caches, history, and memory | Separate mounts as enabled by the selected agent and persistence options |
| Additional directories | Mounted when requested by configuration, `--add-dir`, or `--add-readonly-dir` |

Worktrees separate working files; they share Git metadata. To let the agent edit files while making linked-worktree Git metadata read-only, launch with `--worktree-metadata readonly`; staging and committing then need to happen on the host.

5. Exit the agent and return to the original workshop directory. Review the commit from there:

```sh
cd ../agent-sandbox
git branch --show-current
```

The original checkout stays on its original branch, and `WORKTREE-DEMO.txt` appears only in the worktree's branch.

6. After reviewing the result, remove the clean worktree from the host:

```sh
git worktree remove ../agent-sandbox-worktree
git worktree list
```

The `demo/worktree` branch retains the commit. If Git reports uncommitted changes, review them before removing the worktree.

# 5. Credentials

Can be found in extensions/demo-secret/README.md

# X. Custom tools and images

You can add development tools as a custom feature or supply your own Dockerfile. Both examples below install Go using the `golang-go` apt package. Go is absent from Enclave's default environment.

## Option A: Use your Dockerfile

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

## Option B: Create a feature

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

For installation steps beyond apt packages, add an `install.sh` alongside the manifest. Custom coding agents use `enclave tools add` instead. 

Enclave adds its agent and runtime layers on top of your image. Use a Debian/Ubuntu-style base with apt and Bash. You can also reference your Dockerfile through a `devcontainer.json`. 
