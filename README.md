# opentelemetry-collector-contrib (Insight distribution)

The Insight OpenTelemetry Collector distribution, maintained with the [opentelemetry-collector builder (ocb)](https://opentelemetry.io/docs/collector/ocb/) instead of forking the whole opentelemetry-collector-contrib repository.

> This repository evolved from [openinsight-proj/otel-col-contrib](https://github.com/openinsight-proj/otel-col-contrib): it used to be a direct fork of the contrib repository where custom components lived inside the contrib source tree, which made upstream upgrades and synchronization expensive. It now uses an ocb build manifest (`builder-config.yaml`) to declare the component set, with custom components kept under `components/` and wired in via `replaces`, solving the maintenance cost of custom components against upstream.

## Comparison with the fork approach

| | Fork the whole repo (old) | ocb manifest (this repo) |
|---|---|---|
| Upgrading upstream | rebase/merge the whole repo, many conflicts | bump the version in `builder-config.yaml` |
| Custom components | mixed into the contrib source tree | centralized under `components/`, own go.mod |
| Build | compile the entire contrib | ocb pulls only the components declared in the manifest |

## Directory structure

```
opentelemetry-collector-contrib/
├── builder-config.yaml        # ocb build manifest (component list + replaces)
├── components/                # custom components (own go modules)
│   └── connector/
│       ├── slowsqlconnector/      # slow SQL connector (insight custom)
│       └── tracedurationconnector/ # trace duration connector (insight custom)
├── internal/                  # contrib internal modules replaced by custom components (version-pinned snapshots)
│   ├── coreinternal/ pdatautil/
├── pkg/                       # contrib public modules replaced by custom components (version-pinned snapshots)
│   ├── batchpersignal/ golden/ pdatautil/ pdatatest/
├── Dockerfile                # multi-platform container build
└── cmd/otelcol-contrib/       # generated source and binary
```

## How custom components are maintained

Custom components live under `components/` and keep the upstream module path namespace (`github.com/open-telemetry/opentelemetry-collector-contrib/connector/slowsqlconnector`, etc.), pointed to local directories via `replaces` in `builder-config.yaml`. This means:

- component names in configs are identical to upstream contrib, invisible to users;
- upstream upgrades of same-named components do not conflict, because the local replace takes precedence;
- upgrading a component = updating the code under `components/` + adjusting the `builder-config.yaml` version when needed.

## Build and verify

```bash
# install ocb
make ocb

# generate + compile the binary
make build

# verify component registration (should show slow_sql and traceduration)
make components

# build the container image
make image
```

## Container releases

GitHub Actions publishes Linux AMD64 and ARM64 images to
`ghcr.io/openinsight-proj/opentelemetry-collector-contrib` with tags in the
form `v<version>-<first-8-commit-characters>`. Mount the Collector configuration
at `/etc/otel/config.yaml` or pass its location with `--config`.

## Upgrading the upstream version

1. Change every `v0.156.0` in `builder-config.yaml` to the target version;
2. Update `dist.version` accordingly;
3. If the contrib modules depended on by custom components (the internal/ and pkg/ snapshots) have API changes, re-export the snapshots from the corresponding contrib release;
4. Verify with `make build && make components`.

## Baseline

- Upstream baseline: opentelemetry-collector-contrib v0.156.0
- Custom components: slowsqlconnector, tracedurationconnector (extracted from insight-main)

## Component list source

The component set in `builder-config.yaml` is trimmed according to the actual configuration of the two insight charts:

- `charts/insight/templates/_config.tpl` (gateway + aggregator)
- `charts/agent/templates/_config.tpl` (agent)

The `jaeger_query` / `jaeger_storage` exporters in the gateway config come from a custom build in the jaeger repository and are not part of this manifest (the gateway image is still built from the jaeger fork). Update this manifest whenever components are added.
