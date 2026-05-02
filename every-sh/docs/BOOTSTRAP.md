# Bootstrap Model

`every-sh` should not assume the host already has Docker,
QEMU, a package manager we recognize, or a friendly shell
environment.

The project has two rings:

1. Bootstrap ring: POSIX-ish `/bin/sh` scripts only.
2. Runner ring: Python 3.9+ using the standard library.

Docker is deliberately not in the bootstrap ring. It is
both a future runner and one of the things this project
should learn to install and test.

## Python

`every-sh/ensure-python.sh` is the first bootstrap helper.
It finds Python 3.9+ or, with `--install`, tries the host
package manager:

```sh
every-sh/every-sh bootstrap
```

The script currently supports `apt-get`, `apk`, `dnf`,
`microdnf`, `yum`, `zypper`, `pacman`, and Homebrew. If it
cannot install Python, it exits with a clear error instead
of pretending the host is known.

## Docker Install Tests

There are two different questions hiding under
"install Docker":

1. Can this userland install Docker client/daemon packages?
2. Can this host actually run the Docker daemon?

Docker containers are good for the first question. They are
usually not enough for the second question because the
daemon depends on kernel features, cgroups, privileges, and
sometimes a service manager.

So the first matrix target is intentionally modest:

```sh
every-sh/every-sh run-userlands \
  every-sh/examples/install-docker.sh
```

That command needs Docker as a runner. It exercises distro
package-manager logic inside several userlands. Later QEMU
targets should answer the stronger "does the daemon
actually work on this kernel/arch/init system?" question.
