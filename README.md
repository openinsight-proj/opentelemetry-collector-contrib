# insight-otelcol

以 [opentelemetry-collector builder (ocb)](https://opentelemetry.io/docs/collector/ocb/) 方式维护的 Insight OpenTelemetry Collector 发行版，替代直接 fork opentelemetry-collector-contrib 整仓。

## 与 fork 方式的对比

| | fork 整仓（旧） | ocb manifest（本仓库） |
|---|---|---|
| 升级上游 | rebase/merge 整仓，冲突多 | 改 `builder-config.yaml` 里的版本号 |
| 自研组件 | 混在 contrib 源码树里 | 集中在 `components/`，独立 go.mod |
| 构建 | 编译整个 contrib | ocb 只拉取 manifest 声明的组件 |

## 目录结构

```
insight-otelcol/
├── builder-config.yaml        # ocb 构建清单（组件列表 + replaces）
├── components/                # 自研/定制组件（独立 go module）
│   └── connector/
│       ├── slowsqlconnector/      # 慢 SQL connector（insight 定制）
│       └── tracedurationconnector/ # trace duration connector（insight 定制）
├── internal/                  # 被自研组件 replace 的 contrib 内部模块（固定版本快照）
│   ├── coreinternal/ pdatautil/
├── pkg/                       # 被自研组件 replace 的 contrib 公共模块（固定版本快照）
│   ├── batchpersignal/ golden/ pdatautil/ pdatatest/
└── cmd/insightotelcol/        # ocb 输出目录（生成物 + Dockerfile）
```

## 定制组件的维护方式

自研组件保留在 `components/` 下，module path 仍用上游命名空间（`github.com/open-telemetry/opentelemetry-collector-contrib/connector/slowsqlconnector` 等），通过 `builder-config.yaml` 的 `replaces` 指向本地目录。这样：

- 配置里的组件名与上游 contrib 完全一致，用户无感知；
- 上游同名组件升级不会冲突，因为本地 replace 优先级更高；
- 组件升级 = 更新 `components/` 下的代码 + 必要时调整 `builder-config.yaml` 版本。

## 构建与验证

```bash
# 安装 ocb
make ocb

# 生成 + 编译二进制
make build

# 验证组件注册（应看到 slow_sql / trace_duration 等）
make components

# 构建镜像
make image
```

## 升级上游版本

1. 修改 `builder-config.yaml` 中所有 `v0.156.0` 为目标版本；
2. 同步更新 `dist.version`；
3. 若自研组件依赖的 contrib 模块（internal/、pkg/ 快照）有 API 变化，从对应版本 contrib 仓库重新导出快照；
4. `make build && make components` 验证。

## 基线

- 上游基线：opentelemetry-collector-contrib v0.156.0（对应 openinsight-proj/insight-main 分支）
- 定制组件：slowsqlconnector、tracedurationconnector（从 insight-main 提取）

## 组件清单来源

`builder-config.yaml` 的组件集按 insight 两个 chart 的实际配置精简：

- `charts/insight/templates/_config.tpl`（gateway + aggregator）
- `charts/agent/templates/_config.tpl`（agent）

gateway 配置中的 `jaeger_query` / `jaeger_storage` exporter 来自 jaeger 仓库定制构建，不在本清单内（gateway 镜像仍由 jaeger fork 构建）。新增组件时同步更新此清单。
