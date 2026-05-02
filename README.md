# every-sh

Run shell scripts through a matrix of userlands, kernels,
architectures, and shells.

This repo is meant to be read through the code. Good first
stops:

1. [`every-sh/every-sh`](./every-sh/every-sh) is the shell
   entrypoint.
   It shows the bootstrap path from unknown host to Python
   CLI.

2. [`nuggets/nuggets`](./nuggets/nuggets) explains the local
   literate-code style and enforces it.

3. Start with
   [`BOOTSTRAP.md`](./every-sh/docs/BOOTSTRAP.md).
   It describes what belongs in shell, what belongs in
   Python, and why Docker is not assumed.

For command examples, see
[`every-sh/docs/USAGE.md`](./every-sh/docs/USAGE.md).
