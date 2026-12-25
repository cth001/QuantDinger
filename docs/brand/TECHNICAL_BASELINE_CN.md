# QuantSquirrel Technical Baseline V1.0

已确认开发基线：Apache 2.0 后端 v7.2.2（687e5d6704ec62f9284a6be13efdbc398e071444；VERSION 5.6.1）与桌面 Vue v7.2.2（ec6e899deb0c9472a20406eb82d9ebbb01dade11；package.json 5.7.1），叠加已批准的品牌迁移和日期型图表提示修复。保留上游许可、原作者归属以及技术标识。

**仅使用全新、空白 PostgreSQL 18.3 数据库**。不要连接 3.0.31 的已有数据库：合成数据直升测试在 schema-init 发生 UndefinedColumn strategy_run_id 错误。历史数据迁移不在已确认基线范围内，不得删除或覆盖已有数据。

测试使用独立本地环境、随机测试密钥和一次性账号，不使用券商/交易所/LLM API Key。关闭 LIVE_TRADING_ENABLED、AGENT_LIVE_TRADING_ENABLED、BROKER_ACCOUNTS_ENABLED、AGENT_GATEWAY_ENABLED，不启动交易 worker。由于当前环境没有 Docker，实际 API 和浏览器验证通过 PostgreSQL 与 Flask 直接运行；尚未验证生产 Compose、Kafka/Redis/Celery、移动原生端及 MCP 客户端。

发布前必须在支持 Landlock 策略隔离的 Linux 环境中完成策略编译、回测和完整服务拓扑回归。当前执行环境返回 Landlock unavailable (errno 38)，禁止绕过沙箱。已锁定版本标签后的上游更新未纳入本候选版本。
