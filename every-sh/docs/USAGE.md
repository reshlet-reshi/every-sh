# Usage

This note collects command examples so the README can stay
focused on where to start reading.

## Bootstrap

```sh
every-sh/every-sh bootstrap
every-sh/every-sh doctor
every-sh/every-sh platforms
```

`bootstrap` makes sure Python is available. `doctor` reports
what this host can already do. `platforms` lists the current
Docker userland matrix.

## Local Script Run

```sh
every-sh/every-sh run every-sh/examples/install-docker.sh
```

This runs the example on the current host with `/bin/sh`.

## Docker Userlands

If Docker is already available as a runner, test the Docker
install script inside multiple userlands:

```sh
every-sh/every-sh run-userlands \
  every-sh/examples/install-docker.sh
```

This first Docker-userland matrix proves package-manager
behavior. It does not fully prove daemon behavior; that
belongs in later QEMU/VM targets.

## Project Checks

Run the local checks with:

```sh
nuggets/check
```

The check script avoids writing Python bytecode, runs shell
and Python syntax checks, and uses `nuggets/nuggets --lint`
to enforce the local line and block-size style.

## Nuggets

This repo uses "nuggets" as a lightweight reading aid. A
nugget is a contiguous group of non-blank lines.

Print nugget line ranges with:

```sh
nuggets/nuggets README.md
```
