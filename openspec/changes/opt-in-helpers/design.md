# Design

- Reuse what exists: `wait-for`, hooks, `env-default` and s6 services. No new packages.
- `WAIT_FOR` waits in the entrypoint, before the `application` and `migration` hooks.
- `WORKER_COMMAND` is one s6 `longrun` service that stops itself when the variable is empty.
