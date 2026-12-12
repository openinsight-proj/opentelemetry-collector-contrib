OCB ?= $(shell go env GOBIN | sed '/^$$/d'; test -n "$$(go env GOBIN)" || printf '%s/bin\n' "$$(go env GOPATH | cut -d: -f1)")/builder
OCB_VERSION := v0.156.0
VERSION ?= 0.156.0-dev

# Install ocb (first time)
ocb:
	go install go.opentelemetry.io/collector/cmd/builder@$(OCB_VERSION)

# Generate the cmd/otelcol-contrib module with ocb and compile the binary
build:
	mkdir -p cmd/otelcol-contrib
	"$(OCB)" --config builder-config.yaml

# Local verification: list the built components
components: build
	./cmd/otelcol-contrib/otelcol-contrib components

# Build the container image
image:
	docker build -t otelcol-contrib:$(VERSION) .

.PHONY: ocb build components image