# Secret masking demo

This feature reads `DEMO_SECRET` from Enclave's host-side secrets file. The gateway gives the agent an `ENCLAVE_SECRET_...` placeholder and keeps the real value outside the agent container.

## Install or update

Commit the feature before installing it; Enclave's installer reads committed Git content. From the workshop root:

```sh
git add extensions/demo-secret
git commit -m "Configure gateway-masked secret demo"
enclave features add . --name demo-secret --force
```

## Set the secret

Create or edit the global secrets file on the host:

- macOS: `~/Library/Application Support/org.eclipse.enclave/state/secrets/global.env`
- Linux: `${$HOME/.local/state}/enclave/secrets/global.env`

Add a harmless demo value:

```dotenv
DEMO_SECRET=hello-from-enclave
```

## Run the demo

Masking requires both the release rule and restricted networking. Run:

```sh
unset DEMO_SECRET
enclave network set-mode restricted --global
enclave --name secret-masking-demo --features +demo-secret
```

Ask the agent to run:

```sh
printenv DEMO_SECRET
```

Expected output starts with `ENCLAVE_SECRET_`; it should not show `hello-from-enclave`. 

## Cleanup

Exit the agent. If your global mode was previously unrestricted, restore it:

```sh
enclave network set-mode unrestricted --global
```
