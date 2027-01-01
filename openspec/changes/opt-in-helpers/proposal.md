# Opt-in helpers

## Why

Common container needs (waiting for a database, running a queue consumer) need custom hooks or a second image today.

## What Changes

- Add small helpers, each off until a variable is set or a command is run.
- Defaults do not change.
