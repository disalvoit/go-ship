# go-ship — Zero to Hero, Go episode 8

The task service from episodes 6 and 7, at the point where it leaves the laptop: a module with no
dependencies, a binary that cross-compiles, a container that holds the binary and nothing else, and
a CI workflow that runs the budget before anything merges.

## What is in the box

- `service.go` — the in-memory task API (`net/http` only), with the episode-7 list cache
- `cmd/server` — the HTTP server; listens on `127.0.0.1:8080` by default, `0.0.0.0:8080` in the image
- `heldout/perf_test.go` — the episode-7 budget (250 µs / 64 KB / 24 allocs); passes here
- `heldout/check.sh` — the episode-8 ship gate: tests, two cross-compiled binaries, a reproducible
  build, an image-size budget and a CI workflow that runs it

## Run it

```bash
go test ./...              # visible suite + the episode-7 budget
make dist                  # dist/server-linux-amd64 + dist/server-linux-arm64
docker build -t go-ship .  # scratch image, one binary
bash heldout/check.sh      # the ship gate: green on this branch
```

On `main` the Dockerfile is the one everybody writes first: `FROM golang:1.24-alpine`, copy the
source in, `go build`. It ships the whole toolchain and the build cache with the binary (511 MB),
`make dist` does not exist, `-trimpath` and `-s -w` are not used, and there is no workflow.

## Shipping (episode 8)

- `CGO_ENABLED=0 go build -trimpath -ldflags="-s -w -buildid="` — static, stripped, path-free
- plain build 8,157,459 B (arm64) → stripped 5,505,172 B arm64 / 5,836,948 B amd64; two checkouts
  produce the same sha256
- image `FROM scratch` + one binary: 511 MB → 2.28 MB compressed (7.79 MB in `docker image ls`)
- `.github/workflows/ci.yml` runs `bash heldout/check.sh` on every push

## The gate (held-out)

| check | budget |
|---|---|
| `linux/amd64` and `linux/arm64` binaries from `make dist` | ≤ 6,500,000 bytes each |
| reproducible | same sha256 from a second checkout path |
| image | ≤ 12,000,000 bytes (`docker image inspect .Size`) |
| CI | `.github/workflows/ci.yml` runs `heldout/check.sh` |

`main` fails the gate. The `ship` branch is the patch: `git diff main..ship`.
