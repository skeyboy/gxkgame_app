# gxkgame_app 文档索引

| 文件 | 内容 |
|---|---|
| [01-api-analysis.md](01-api-analysis.md) | gxkgame.com 接口逆向：请求链路、AES-256-CBC 字段加解密规范、字段清单、明文/密文双路由、端点总表、安全评价 |
| [02-architecture.md](02-architecture.md) | Flutter pub workspace 架构方案：包/模块划分、契约层、injectable 微包 DI、auto_route 路由汇总、网络管线、drift、riverpod、slang、flutter_gen、测试策略 |
| [03-web-feature-analysis.md](03-web-feature-analysis.md) | Web 端（gxkgame.com/home 及全站）功能分析：技术栈、36 条路由三套布局、角色与导航、接口能力地图、与当前 app 的差距 |
| [04-desktop-mobile-module-plan.md](04-desktop-mobile-module-plan.md) | Web → Desktop/Mobile 转换与模块划分规划：信息架构、8 个业务模块职责/契约/路由、页面映射矩阵、网络与数据层扩展、M0–P4 分期计划与风险 |
| [05-routing-optimization.md](05-routing-optimization.md) | 路由优化与平台集成：契约层 URL/参数编解码、`gxk_routing` 外部路由器/守卫/Deep Link 服务、8 模块 50 条 URL 贡献、五平台深链配置、数据库目录平台修复与验证记录 |
| [data/crypto-spec.json](data/crypto-spec.json) | 机器可读加密规范（算法、key/iv、密文字段、请求加密字段、检测启发式、8 组测试向量） |
| [data/api-endpoints.json](data/api-endpoints.json) | 机器可读端点规格（参数、鉴权、密文字段、分页/错误约定、本期接入范围） |
| [data/sample_raw.json](data/sample_raw.json) | 真实接口原始响应（`GET /api/game/93ouaatos4c0?userId=0&type=1`，密文） |
| [data/sample_decoded.json](data/sample_decoded.json) | 同一响应的全量字段解码结果（明文） |
