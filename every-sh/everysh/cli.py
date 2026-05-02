# 1.
# Provide the Python command-line interface for every-sh.
#
# The shell launcher gets us to Python. This file handles
# host inspection and script-running commands after that.

# 2.
from __future__ import annotations

# 3.
import argparse
import json
import platform
import shlex
import shutil
import subprocess
import sys
from pathlib import Path


# 4.
# Project paths are derived from this file, so the CLI works
# from any current working directory.
ROOT = Path(__file__).resolve().parents[1]
PLATFORM_FILE = ROOT / "platforms" / "userlands.json"

# 5.
# These aliases keep later annotations short enough to read
# under the local line-width preference.
Completed = subprocess.CompletedProcess[str]
Userland = dict[str, str]


# 6.
# Run a command and capture text output. This is used for
# short capability checks, not for long-running matrix jobs.
def run_capture(
    argv: list[str],
    timeout: int = 8,
) -> Completed:
    return subprocess.run(
        argv,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        text=True,
        timeout=timeout,
        check=False,
    )


# 7.
# Load the Docker userland matrix from JSON. Keeping this in
# data makes it easy to add targets without changing code.
def load_userlands() -> list[Userland]:
    with PLATFORM_FILE.open(
        "r",
        encoding="utf-8",
    ) as handle:
        data = json.load(handle)
    return list(data["docker_userlands"])


# 8.
# Print a label/value row for human-readable diagnostics.
def print_kv(key: str, value: str) -> None:
    print(f"{key + ':':18} {value}")


# 9.
# Find the first package manager command that exists on this
# host. This is only a hint for doctor output.
def detect_package_manager() -> str:
    package_managers = (
        "apt-get",
        "apk",
        "dnf",
        "microdnf",
        "yum",
        "zypper",
        "pacman",
        "brew",
    )
    for name in package_managers:
        path = shutil.which(name)
        if path:
            return f"{name} ({path})"
    return "not found"


# 10.
# Show what this host can already do. This command should be
# observational: it does not install or start tools.
def cmd_doctor(_: argparse.Namespace) -> int:
    print("every-sh doctor")
    print_kv("repo", str(ROOT))
    print_kv("python", sys.executable)
    print_kv("python version", platform.python_version())
    system = f"{platform.system()} {platform.machine()}"
    print_kv("system", system)
    print_kv("package manager", detect_package_manager())

# 11.
    # Docker has two useful states: client installed, and
    # daemon reachable. Report both.
    docker = shutil.which("docker")
    if docker:
        version = run_capture([docker, "--version"])
        text = (
            version.stdout.strip()
            or version.stderr.strip()
            or "version check failed"
        )
        print_kv("docker", f"{docker} ({text})")
        info = run_capture([docker, "info"], timeout=5)
        if info.returncode == 0:
            print_kv("docker daemon", "reachable")
        else:
            print_kv("docker daemon", "not reachable")
    else:
        print_kv("docker", "not found")

# 12.
    # QEMU support will matter later for kernel and
    # architecture tests.
    qemu_names = (
        "qemu-system-x86_64",
        "qemu-system-aarch64",
        "qemu-img",
    )
    qemu = [
        name
        for name in qemu_names
        if shutil.which(name)
    ]
    if qemu:
        print_kv("qemu", ", ".join(qemu))
    else:
        print_kv("qemu", "not found")
    return 0


# 13.
# List configured userlands without running anything.
def cmd_platforms(_: argparse.Namespace) -> int:
    rows = load_userlands()

# 14.
    # Measure columns first so the output is easy to scan.
    name_width = max(len(row["name"]) for row in rows)
    image_width = max(len(row["image"]) for row in rows)

# 15.
    for row in rows:
        name = row["name"].ljust(name_width)
        image = row["image"].ljust(image_width)
        shell = row.get("shell", "/bin/sh")
        notes = row.get("notes", "")
        print(f"{name}  {image}  {shell:8}  {notes}")
    return 0


# 16.
# Run a script on the local host with a chosen shell.
def cmd_run(args: argparse.Namespace) -> int:
    script = Path(args.script)
    shell = args.shell
    argv = [shell, str(script), *args.script_args]
    print("+ " + shlex.join(argv), flush=True)
    return subprocess.call(argv)


# 17.
# Choose the requested userland rows. If no target was
# requested, use the full configured matrix.
def select_userlands(
    names: list[str] | None,
) -> list[Userland]:
    rows = load_userlands()
    if not names:
        return rows

# 18.
    # Convert requested names to a set so membership checks
    # and missing-target reporting are straightforward.
    wanted = set(names)
    selected = [
        row
        for row in rows
        if row["name"] in wanted
    ]
    selected_names = {
        row["name"]
        for row in selected
    }
    missing = sorted(wanted - selected_names)
    if missing:
        joined = ", ".join(missing)
        msg = f"unknown userland target(s): {joined}"
        raise SystemExit(msg)
    return selected


# 19.
# Convert a script path into a path relative to this repo.
# Docker mounts the repo at /work, so only in-repo scripts
# can be addressed by the current runner.
def script_in_repo(script: str) -> Path:
    path = Path(script).resolve()
    try:
        return path.relative_to(ROOT)
    except ValueError as exc:
        msg = (
            "run-userlands currently expects the script "
            "to live inside this repo"
        )
        raise SystemExit(msg) from exc


# 20.
# Run a script inside each selected Docker userland.
def cmd_run_userlands(args: argparse.Namespace) -> int:
    # Dry-run can print commands even when Docker is not
    # installed. Real runs need the docker client.
    docker = shutil.which("docker") or "docker"
    if not args.dry_run and not shutil.which("docker"):
        msg = (
            "every-sh: docker is not installed; "
            "run 'every-sh/every-sh doctor' or "
            "'every-sh/examples/install-docker.sh'"
        )
        print(msg, file=sys.stderr)
        return 127

# 21.
    rel_script = script_in_repo(args.script)
    failures: list[tuple[str, int]] = []

# 22.
    # Each userland becomes one docker run command. We keep
    # going after failures so the user gets the full matrix.
    for row in select_userlands(args.target):
        name = row["name"]
        image = row["image"]
        shell = row.get("shell", "/bin/sh")
        container_script = "/work/" + rel_script.as_posix()

# 23.
        if args.pull:
            # Pull is optional because it uses the network.
            pull_cmd = [docker, "pull", image]
            line = f"\n[{name}] + " + shlex.join(pull_cmd)
            print(line, flush=True)
            if not args.dry_run:
                pull_result = subprocess.call(pull_cmd)
                if pull_result != 0:
                    failures.append((name, pull_result))
                    continue

# 24.
        # Mount this repo read-only at /work, then run the
        # requested script path inside the container.
        cmd = [
            docker,
            "run",
            "--rm",
            "-v",
            f"{ROOT}:/work:ro",
            "-w",
            "/work",
            "-e",
            "EVERY_SH_UNDER_USERLAND_CONTAINER=1",
            image,
            shell,
            container_script,
            *args.script_args,
        ]

# 25.
        line = f"\n[{name}] + " + shlex.join(cmd)
        print(line, flush=True)
        if not args.dry_run:
            code = subprocess.call(cmd)
            if code != 0:
                failures.append((name, code))

# 26.
    if failures:
        print("\nfailures:")
        for name, code in failures:
            print(f"  {name}: exit {code}")
        return 1

# 27.
    return 0


# 28.
# Build the command-line parser. argparse handles help text,
# option parsing, and subcommand dispatch setup.
def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        prog="every-sh",
        description=(
            "Run shell scripts through a matrix "
            "of userlands, kernels, architectures, "
            "and shells."
        ),
    )
    sub = parser.add_subparsers(
        dest="command",
        required=False,
    )

# 29.
    # Host inspection command.
    doctor = sub.add_parser(
        "doctor",
        help="Show host capabilities and missing tools",
    )
    doctor.set_defaults(func=cmd_doctor)

# 30.
    # Matrix inspection command.
    platforms = sub.add_parser(
        "platforms",
        help="List configured Docker userland targets",
    )
    platforms.set_defaults(func=cmd_platforms)

# 31.
    # Local single-script runner.
    run = sub.add_parser(
        "run",
        help="Run a script locally with a chosen shell",
    )
    run.add_argument("--shell", default="/bin/sh")
    run.add_argument("script")
    run.add_argument(
        "script_args",
        nargs=argparse.REMAINDER,
    )
    run.set_defaults(func=cmd_run)

# 32.
    # Docker userland matrix command.
    userlands = sub.add_parser(
        "run-userlands",
        help="Run a repo script inside Docker userlands",
    )
    userlands.add_argument(
        "--target",
        action="append",
        help="Run one target by name; repeatable",
    )

# 33.
    userlands.add_argument(
        "--pull",
        action="store_true",
        help="Pull each image before running",
    )
    userlands.add_argument(
        "--dry-run",
        action="store_true",
        help="Print Docker commands without running them",
    )

# 34.
    userlands.add_argument("script")
    userlands.add_argument(
        "script_args",
        nargs=argparse.REMAINDER,
    )
    userlands.set_defaults(func=cmd_run_userlands)

# 35.
    return parser


# 36.
# Parse arguments and hand control to the chosen subcommand.
def main(argv: list[str] | None = None) -> int:
    parser = build_parser()
    args = parser.parse_args(argv)
    if not hasattr(args, "func"):
        parser.print_help()
        return 0
    return int(args.func(args))


# 37.
# Running this file directly behaves like the launcher.
if __name__ == "__main__":
    raise SystemExit(main())
