# cert-manager-webhook-noderings

cert-manager DNS-01 webhook solver for NodeRings DNS, with its Helm chart in `deploy/`.

## Commands

- `make check`: full gate (lint, `go mod tidy -diff`, `go test -race ./...`). Run before finishing.
- `make lint`: golangci-lint v2.16.0, a second run with `--build-tags conformance`, and `helm lint`.
  Format problems are lint findings.
- `make fmt`: fix formatting (gofumpt, goimports).
- One package: `golangci-lint run ./internal/solver` and `go test -race ./internal/solver`
- `make hooks`: enable the pre-push lint hook (once per clone).

`make test-conformance` and `make e2e` call the real NodeRings API and need `NODERINGS_TOKEN`.
Do not run them unless asked. Unit tests use the in-memory API in `internal/nrdns/nrdnstest`.

## Layout

- No generated Go code.
- `internal/nrdns` is shared with external-dns-noderings-webhook: a fix there belongs in both
  repositories, so say so in your summary.

## Rules

- Never silence a check (nolint, eslint-disable, noqa, type: ignore, `as any`, rubocop:disable) to get
  green. Fix the cause. A suppression needs the specific rule name and a reason, for example
  `//nolint:gosec // G404: retry jitter needs no cryptographic randomness`.
