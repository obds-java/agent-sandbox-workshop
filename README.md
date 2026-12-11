# Agent sandbox with Eclipse Enclave

Local PostgreSQL and LiteLLM services for experimenting with sandboxed coding agents in Eclipse Enclave.

## Requirements

* Docker with Compose 
* `enclave` CLI (https://enclave.eclipse.dev/docs/getting-started/)

If `.env` is missing, copy `.env.example` to `.env` and replace the placeholders. Git ignores it.

## GitHub Codespaces

Create a codespace from this repository using **Code → Codespaces → Create codespace**. 

## Start the environment

```sh
docker compose up -d
docker compose ps
```

PostgreSQL is available at `localhost:5433`. 

Stop the services with `docker compose down`; database data persists. 

View logs with `docker compose logs -f`.

## Start an agent

```sh
enclave
```

Choose an agent on the first interactive run, then follow its sign-in prompts. To select an agent for one run, use `enclave --tool codex` or `enclave --tool claude`.

## LiteLLM login

Open <http://localhost:4000/ui>:

- **Username:** `admin`
- **Password:** the `LITELLM_MASTER_KEY` value from `.env`, without surrounding quotes.

## Reset configuration and authentication

Run `enclave config` to locate the global configuration file on your system. Back it up, replace its contents with `{}`, then run `enclave` again to repeat agent selection. Project overrides remain active.

Existing logins remain saved. To clear the selected agent's stored credentials and API keys and sign in again:

```sh
enclave --reset-auth
```

References: [Enclave getting started](https://enclave.eclipse.dev/docs/getting-started/), [Enclave configuration](https://enclave.eclipse.dev/docs/configuration/), [LiteLLM login](https://docs.litellm.ai/docs/proxy/ui).
