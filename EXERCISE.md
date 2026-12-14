# Basic commands

```enclave ps```

```enclave --reset-auth```

```exit```

# 1. Login

1. Start Eclipse Enclave:

```enclave```

2. Select a harness to use. 

3. Login through the wizard.

4. Run some test prompts
- Ask it to reach a file outside of the project
- Ask it to create a file. Check the file on the host machine

5. Create and add a new readonly mount: 
```
enclave --add-readonly-dir <demo directory>
```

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

# 6. LiteLLM

## Start LiteLLM

```
docker-compose up
```

Open the dashboard under `http://localhost:4000/ui/`

## Create a model

Navigate to *Models and Endpoints*. Select the *Add Model* tab.

Select the provider: most likely OpenAI or Anthropic.

Select a specific model that is available in the model provider's API. The UI can be buggy sometimes and the API connections are also not perfect. The wildcard might not work.

Insert the API key.

Click *Test Connect* and *Add Model*.

## Create a temporary API key

Open **Virtual Keys → Create New Key**. Select the model you added, name the key `enclave-demo`, set a short expiration (for example, 15 minutes), and optionally set a $1 budget. Create the key and copy its value.

The API equivalent is `POST /key/generate`. 

## Pass the key to the agent

Run Enclave from a clean Git worktree, such as the one in Exercise 4. The original checkout's `.env` contains the LiteLLM master key and would be visible if that directory were mounted. Do not copy it into the demo worktree.

In the host terminal, paste the temporary key at the hidden-input prompt:

```sh
printf 'Temporary LiteLLM key: '
read -rs LITELLM_API_KEY
printf '\n'
export LITELLM_API_KEY

enclave shell --tool codex --no-api-key \
  --bridge-port 4000 --pass-env LITELLM_API_KEY
```

`--bridge-port 4000` makes the host's LiteLLM reachable at `localhost:4000` inside the sandbox. 

Inside the Enclave shell, launch Codex with a custom provider:

```sh
codex --model YOUR_MODEL_ALIAS \
  -c 'model_provider="litellm"' \
  -c 'model_providers.litellm.name="LiteLLM"' \
  -c 'model_providers.litellm.base_url="http://localhost:4000/v1"' \
  -c 'model_providers.litellm.env_key="LITELLM_API_KEY"' \
  -c 'model_providers.litellm.wire_api="responses"' \
  -c 'model_providers.litellm.requires_openai_auth=false'
```

## Show usage and revoke access

Send a short prompt and show its entry under LiteLLM's **Logs/Usage**. Then delete the virtual key in the dashboard and send another prompt to demonstrate revoked access. Expiration also invalidates the key automatically.

After exiting Codex and the Enclave shell, remove the variable from the host terminal:

```sh
unset LITELLM_API_KEY
```


# 7. Create a custom skill

1. On the host, create `workshop-skill/SKILL.md` under Enclave's skills directory:

- macOS: `~/Library/Application Support/org.eclipse.enclave/config/skills/`
- Linux: `~/.config/enclave/skills/`

2. Add the required metadata and instructions:

```markdown
---
name: workshop-skill
description: Review the current repository for mistakes without changing files.
---

Analyze the current repo for mistakes.
List them in your answer without changing anything.
```

3. Restart Enclave and ask:

> Use the workshop-skill skill.

# +1. Custom tools and images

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
