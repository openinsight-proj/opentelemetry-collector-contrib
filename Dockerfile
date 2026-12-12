# syntax=docker/dockerfile:1

# Build stage: generate the collector with ocb and compile the binary
FROM --platform=$BUILDPLATFORM golang:1.26-bookworm AS build

WORKDIR /src
COPY Makefile builder-config.yaml ./
RUN make ocb
COPY components/ components/
COPY internal/ internal/
COPY pkg/ pkg/

ARG TARGETOS
ARG TARGETARCH
RUN GOOS="$TARGETOS" GOARCH="$TARGETARCH" make build

# Runtime stage: follow the upstream otelcol-contrib distribution style
FROM --platform=$BUILDPLATFORM alpine:3.24@sha256:f59abe656b692d901e184be3445e084786602108599d2a51d229c0f5a48c71bf AS certs
RUN apk --update add 'ca-certificates>=20261020-r0'

FROM scratch

ARG USER_UID=10001
ARG USER_GID=10001
USER ${USER_UID}:${USER_GID}

COPY --from=certs /etc/ssl/certs/ca-certificates.crt /etc/ssl/certs/ca-certificates.crt
COPY --from=build --chmod=755 /src/cmd/otelcol-contrib/otelcol-contrib /otelcol-contrib
COPY LICENSE /usr/share/licenses/insight-otelcol/LICENSE

EXPOSE 4317 4318 55679 55680
ENTRYPOINT ["/otelcol-contrib"]
CMD ["--config", "/etc/otel/config.yaml"]
