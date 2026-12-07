# FluentStream fork of okf

This repository is FluentStream's fork of
[superops-team/okf](https://github.com/superops-team/okf), the command-line
tool and MCP server (Model Context Protocol server, the interface AI agents
use to call tools) for the Open Knowledge Format.

## Why the fork exists

We need code that upstream has not released yet. Upstream's last release,
v0.4.0, came out on 2026-08-30. The code we rely on landed after that.

The tool cannot be installed with `go install module@version`. Its `go.mod`
has a `replace` line that points at a folder inside the repository, and
`go install` refuses modules with such lines. So we build from a checkout
and publish our own pinned builds.

## What is pinned

| Item | Value |
| --- | --- |
| Upstream commit | `aea838bb8e6403f4ba8c56625be736771ddfc82f` (2026-10-21, "Add OKF project admission gate") |
| Our branch | `fs/release-build` (the default branch of this fork) |
| Upstream mirror | `main`, kept identical to upstream |

Our changes on top of upstream are small:

- `.github/workflows/fs-release.yml` builds and publishes a release.
- `fs/` holds the build script, the asset check script, and the pinned
  asset checksums.
- `cmd/okf/main.go`: `Version` is a variable instead of a constant, so the
  release build can stamp the release version into the binary.

## How a release is built

Pushing a tag such as `v0.7.0-fs.1` starts the workflow. You can also start
it by hand from the Actions tab with an existing tag.

The binary carries a search model and native libraries inside it. These
files are not in git. For each platform the workflow:

1. Downloads them with upstream's `scripts/fetch-*.sh` scripts.
2. Stops if any file differs from the SHA-256 value in
   `fs/asset-checksums.txt`.
3. Builds `okf` and packs it with LICENSE and README.md into
   `okf_<tag>_<os>_<arch>.tar.gz`.

A last step writes `checksums.txt` and creates the GitHub release.

Platforms: macOS on Apple silicon (darwin/arm64), macOS on Intel
(darwin/amd64), Linux on x86 (linux/amd64), Linux on ARM (linux/arm64).
Windows is not built.

To build one archive on your own machine:

```sh
bash fs/build-release.sh v0.7.0-fs.1 darwin arm64
```

## Install and verify a download

We install the binary at `~/.local/bin/okf`.

```sh
tag=v0.7.0-fs.1
archive="okf_${tag}_darwin_arm64.tar.gz"
gh release download "$tag" -R fluentstream/okf -p "$archive" -p checksums.txt
shasum -a 256 --ignore-missing -c checksums.txt
tar -xzf "$archive" okf
mkdir -p ~/.local/bin
install -m 0755 okf ~/.local/bin/okf
okf version
```

The `shasum` line must print `OK` for the archive. If it prints `FAILED`,
do not run the binary.

## How to move the pin to a newer upstream commit

1. Update the mirror: `gh repo sync fluentstream/okf -b main`.
2. Fetch it: `git fetch origin main`.
3. Rebase our branch onto the new upstream commit:
   `git checkout fs/release-build && git rebase <new commit>`.
4. Re-measure the assets. Run the three `scripts/fetch-*.sh` scripts for
   each platform, or run `fs/build-release.sh` for each platform. If the
   check fails, find out why the file changed before you update
   `fs/asset-checksums.txt` with the new value.
5. Run `go test ./cmd/okf/` and build one archive locally.
6. Update the upstream commit in the table above.
7. Push the branch. A rebase rewrites history, so this needs
   `git push --force-with-lease origin fs/release-build`.
8. Tag the next build and push the tag. The number before `-fs` is the
   `Version` in `cmd/okf/main.go`. The number after `-fs.` counts our
   builds of that version: `git tag v0.7.0-fs.2 && git push origin v0.7.0-fs.2`.

## Known issue

An agent asking okf for knowledge can miss a concept that a person searching
would find.

We reproduced this with a hand-written concept in a `decisions/` folder of
`.okf/knowledge`. Searching for words from the concept's title with
`okf search -q` found the concept. The same words sent through
`okf tool query`, or through the MCP tool `okf_query`, returned no result.

Until this is fixed upstream, agents should not treat an empty `okf_query`
result as proof that no such knowledge exists.
