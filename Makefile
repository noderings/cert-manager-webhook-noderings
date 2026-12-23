# golangci-lint version; CI pins the same one in .github/workflows/ci.yml.
GOLANGCI_LINT_VERSION ?= 2.16.0
IMAGE ?= ghcr.io/noderings/cert-manager-webhook-noderings
VERSION ?= $(shell git describe --tags --always --dirty 2>/dev/null || echo dev)
ENVTEST_K8S_VERSION ?= 1.36.2
ENVTEST_DIR ?= $(CURDIR)/_bin/envtest
SETUP_ENVTEST = go run sigs.k8s.io/controller-runtime/tools/setup-envtest@release-0.22

.PHONY: build test lint image test-conformance e2e check fmt tidy-check hooks golangci-version

build:
	CGO_ENABLED=0 go build -trimpath -ldflags "-s -w -X main.version=$(VERSION)" -o bin/webhook ./cmd/webhook

test:
	go test -race ./...

# Lint and format check. The second run covers the conformance test behind its build tag.
lint: golangci-version
	golangci-lint run
	golangci-lint run --build-tags conformance
	helm lint deploy/cert-manager-webhook-noderings

# Full local gate, the same commands CI runs.
check: lint tidy-check test

# Rewrites files with gofumpt and goimports.
fmt: golangci-version
	golangci-lint fmt

tidy-check:
	go mod tidy -diff

image:
	docker build --build-arg VERSION=$(VERSION) -t $(IMAGE):$(VERSION) .

# cert-manager's DNS-01 conformance suite against the real NodeRings API.
# Needs NODERINGS_TOKEN; creates and deletes a throwaway zone.
test-conformance:
	ASSETS="$$($(SETUP_ENVTEST) use $(ENVTEST_K8S_VERSION) --bin-dir $(ENVTEST_DIR) -p path)" && \
	TEST_ASSET_ETCD="$$ASSETS/etcd" TEST_ASSET_KUBE_APISERVER="$$ASSETS/kube-apiserver" TEST_ASSET_KUBECTL="$$ASSETS/kubectl" \
	go test -tags conformance -count=1 -timeout 15m -v ./test/conformance/

# Issues a certificate in a kind cluster through the real NodeRings API. See hack/e2e.sh.
e2e:
	hack/e2e.sh

# Run once per clone: lint before every push.
hooks:
	git config core.hooksPath .githooks

golangci-version:
	@v=$$(golangci-lint version --short 2>/dev/null) || { echo "golangci-lint is not installed; install v$(GOLANGCI_LINT_VERSION): https://golangci-lint.run/docs/welcome/install/"; exit 1; }; \
	[ "$$v" = "$(GOLANGCI_LINT_VERSION)" ] || { echo "golangci-lint v$(GOLANGCI_LINT_VERSION) is required (the version CI runs), found v$$v"; exit 1; }
