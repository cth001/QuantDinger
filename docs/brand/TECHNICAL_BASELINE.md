# QuantSquirrel Technical Baseline V1.0

Approved development baseline: backend Apache-2.0 tag v7.2.2 (687e5d6704ec62f9284a6be13efdbc398e071444; VERSION 5.6.1) and desktop Vue tag v7.2.2 (ec6e899deb0c9472a20406eb82d9ebbb01dade11; package.json 5.7.1), plus the QuantSquirrel brand migration and date-only tooltip fix. Keep upstream license, NOTICE where provided, original attribution and technical identifiers.

Use **fresh, empty PostgreSQL 18.3 data volumes only** for this baseline. Do not point the service at an existing 3.0.31 database: a synthetic direct-upgrade attempt failed in schema-init with UndefinedColumn strategy_run_id. Legacy data migration is outside this approved baseline. No existing data may be deleted or overwritten.

For development, use a random local secret and disposable identity, no broker/exchange/LLM keys, and a private isolated environment. Disable LIVE_TRADING_ENABLED, AGENT_LIVE_TRADING_ENABLED, BROKER_ACCOUNTS_ENABLED and AGENT_GATEWAY_ENABLED in the local test configuration. Do not launch trading workers. The local API/browser smoke used PostgreSQL and Flask directly because Docker was not available; production Compose, Kafka/Redis/Celery, native mobile and MCP clients are not validated.

Release gate: do not merge or deploy until isolated strategy compilation and backtest execution pass on Linux with the repository's mandatory Landlock sandbox and the full service topology passes. The current executor returns Landlock unavailable (errno 38); do not disable or bypass the sandbox. Existing upstream post-tag commits are outside this pinned candidate until tested.
