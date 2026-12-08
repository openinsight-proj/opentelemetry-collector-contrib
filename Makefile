OCB ?= ocb
VERSION ?= 0.156.0-dev

# 安装 ocb（首次）
ocb:
	go install go.opentelemetry.io/collector/cmd/builder@v0.156.0

# ocb 生成 cmd/insightotelcol 模块并编译二进制
build:
	cd cmd/insightotelcol && $(OCB) --config builder-config.yaml --skip-latest

# 本地验证：列出构建出的组件
components: build
	./cmd/insightotelcol/insightotelcol components

# 构建容器镜像
image: build
	docker build -t insight-otelcol:$(VERSION) -f cmd/insightotelcol/Dockerfile cmd/insightotelcol/

.PHONY: ocb build components image
