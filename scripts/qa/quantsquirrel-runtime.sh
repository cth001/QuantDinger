#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 QuantSquirrel contributors
# SPDX-License-Identifier: Apache-2.0
# Disposable QA only. No external market data, real broker access or publishing.
set -Eeuo pipefail
[[ "${GITHUB_ACTIONS:-}" == true && "${GITHUB_REPOSITORY:-}" == cth001/QuantDinger &&
   "${GITHUB_REF:-}" == refs/heads/feature/quantsquirrel-technical-baseline-v1 ]] ||
  { echo 'Refusing to run outside the dedicated public-fork CI branch'; exit 1; }
[[ ! -e .env ]] || { echo 'Refusing to overwrite an existing environment'; exit 1; }
[[ -d QuantDinger-Vue && "$(git -C QuantDinger-Vue rev-parse HEAD)" == ef85c3d19c6de672e485330c339c4224408b743d ]] ||
  { echo 'Pinned frontend not checked out'; exit 1; }
export COMPOSE_PROJECT_NAME=qs-runtime-qa
umask 077
# Generate single-use values; never print config, environment, or unredacted logs.
python3 - <<'PY'
import secrets
from pathlib import Path
values = {
    "SECRET_KEY": secrets.token_hex(32),
    "ADMIN_USER": "qs_ci_admin",
    "ADMIN_PASSWORD": secrets.token_hex(24),
    "POSTGRES_USER": "qs_ci",
    "POSTGRES_DB": "qs_ci",
    "POSTGRES_PASSWORD": secrets.token_hex(24),
    "REDIS_PASSWORD": secrets.token_hex(24),
    "CELERY_REDIS_PASSWORD": secrets.token_hex(24),
    "QUANTDINGER_MCP_AUTH_TOKEN": secrets.token_hex(32),
    # Random, unregistered and never usable against a real Agent Gateway.
    "QUANTDINGER_AGENT_TOKEN": secrets.token_hex(32),
    "LIVE_TRADING_ENABLED": "false",
    "BROKER_ACCOUNTS_ENABLED": "false",
    "AGENT_GATEWAY_ENABLED": "false",
    "ENABLE_REGISTRATION": "false",
    "MARKET_CATALOG_AUTO_SYNC": "false",
    "RESEARCH_ENABLED": "false",
    "BILLING_ENABLED": "false",
    "MARKETPLACE_ENABLED": "false",
    "BUILD_REGION": "global",
    "PYTHON_BASE_IMAGE": "python:3.12-slim-trixie@sha256:5b5fe805d367f8f5a359ded6ab2652b7f9a206453ee6ee789c0045ba6ec15016",
    "FRONTEND_NODE_IMAGE": "node:22.23.4-alpine3.24",
    "FRONTEND_NGINX_IMAGE": "nginx:1.30.8-alpine3.24-slim",
    "FRONTEND_IMAGE": "quantsquirrel-frontend-ci",
    "FRONTEND_TAG": "qa",
    "BACKEND_LOCAL_IMAGE": "quantsquirrel-backend-ci:qa",
    "MCP_LOCAL_IMAGE": "quantsquirrel-mcp-ci:qa",
}
for key, value in values.items():
    if key.endswith(("PASSWORD", "TOKEN")) or key == "SECRET_KEY":
        print(f"::add-mask::{value}")
Path(".env").write_text("".join(f"{k}={v}\n" for k, v in values.items()))
PY
# The application owns the mounted .env after initialization. Keep a separate,
# runner-private interpolation file so subsequent Compose commands do not need
# to read or change the application's protected configuration.
QA_COMPOSE_ENV=$(mktemp "${RUNNER_TEMP:?}/qs-compose-env.XXXXXX")
cp .env "$QA_COMPOSE_ENV"
export QA_COMPOSE_ENV
cat > .qs-ci-compose.yml <<'YAML'
# All application containers must use the isolated network; do not loosen seccomp.
networks:
  quantdinger-network:
    internal: true
YAML
dc() { docker compose --env-file "$QA_COMPOSE_ENV" --project-name "$COMPOSE_PROJECT_NAME" -f docker-compose.yml -f docker-compose.build.yml -f .qs-ci-compose.yml --profile mcp "$@"; }
cleanup() {
  set +e
  if dc down --volumes --remove-orphans >/dev/null 2>&1; then
    echo 'QA Compose cleanup completed'
  else
    echo 'QA Compose cleanup did not complete; ephemeral runner will be discarded'
  fi
  rm -f .env .qs-ci-compose.yml "$QA_COMPOSE_ENV"
}
trap cleanup EXIT
# Record host Landlock ABI, not just kernel version.
python3 - <<'PY'
import ctypes, os, platform
libc = ctypes.CDLL(None, use_errno=True)
abi = libc.syscall(444, 0, 0, 1)
print(f"kernel={platform.release()} landlock_abi={abi} errno={ctypes.get_errno()}")
if abi < 1:
    raise SystemExit("Landlock unavailable; no sandbox bypass")
PY
docker version --format '{{.Server.Version}}'
docker compose version
dc config --quiet
# Verify the *effective* network and safety settings without logging resolved secrets.
dc config --format json | python3 -c '
import json, sys
cfg=json.load(sys.stdin)
assert cfg["networks"]["quantdinger-network"]["internal"] is True
assert cfg["networks"]["research-read"]["internal"] is True
for name in ["backend", "trading-worker", "strategy-evaluator-worker", "scheduler-worker", "celery-backtest-worker"]:
    assert set(cfg["services"][name]["networks"]) <= {"quantdinger-network","research-read"}
print("isolated runtime network configuration verified")
'
# Build on standard runner; only public package/image input, no image push.
dc build backend frontend mcp
docker build -t quantsquirrel-test-ci:qa -f - backend_api_python <<'DOCKER'
FROM quantsquirrel-backend-ci:qa
RUN python -m pip install --no-cache-dir 'pytest>=9.1.1,<9.2' 'pytest-timeout>=2.4,<3'
DOCKER

fail=0
# Actual container Landlock/isolated callbacks, deterministic backtest engine,
# simulated ledger and adapter tests. The container has no external network.
offline() {
  docker run --rm --network none --security-opt no-new-privileges:true \
    --mount "type=bind,source=$PWD/backend_api_python/tests,target=/app/tests,readonly" \
    --entrypoint python -e QUANTDINGER_ENV_FILE=/dev/null \
    -e LIVE_TRADING_ENABLED=false -e BROKER_ACCOUNTS_ENABLED=false \
    -e AGENT_GATEWAY_ENABLED=false -e CACHE_ENABLED=false \
    -e SKIP_STARTUP_HOOKS=1 quantsquirrel-test-ci:qa -m pytest -q --timeout=120 "$@"
}
echo '=== Kernel sandbox + backtest ==='
offline tests/test_branding_config.py tests/test_settings_schema_boundaries.py tests/test_settings_secret_masking.py \
  tests/test_sandbox_numpy_file_io.py \
  tests/test_strategy_sandbox_lifecycle.py tests/test_strategy_runtime_process_isolation.py \
  tests/test_strategy_api_compile_isolation.py tests/test_agent_backtest_batch.py::test_batch_executes_real_engine_with_shared_frames \
  tests/test_agent_backtest_persistence.py tests/test_backtest_replay.py || fail=1
echo '=== Simulated adapter, routing and ledger ==='
offline tests/test_signal_virtual_account.py tests/test_virtual_ledger_pnl.py \
  tests/test_strategy_review_execution_mode.py tests/release_gate/test_live_execution_release_gate.py || fail=1

echo '=== Compose services ==='
# Explicit list excludes unmodified mobile and external research collectors.
# No externally reachable service, no production connection, no real orders.
services=(postgres redis redis-jobs kafka kafka-init migration backend chart-stream trading-worker kafka-audit-worker strategy-dispatcher-worker strategy-evaluator-worker scheduler-worker celery-worker celery-backtest-worker celery-beat frontend mcp)
if dc up -d --no-build --wait --wait-timeout 420 "${services[@]}"; then
  dc ps --format 'table {{.Service}}\t{{.State}}\t{{.Status}}'
  dc exec -T backend python - <<'PY' || fail=1
import json, urllib.request
for path in ("/api/health", "/api/settings/brand-config"):
    with urllib.request.urlopen("http://127.0.0.1:5000"+path, timeout=15) as response:
        assert response.status == 200
        if path.endswith("brand-config"):
            payload = json.load(response)
            assert payload["data"]["app_name"] == "QuantSquirrel"
        print(path, "HTTP 200")
PY
  dc exec -T frontend curl -fsS http://127.0.0.1/health >/dev/null || fail=1
  # Check that the MCP service is running and its HTTP authentication is enforced.
  dc exec -T mcp python - <<'PY_MCP' || fail=1
import urllib.request, urllib.error
try:
    urllib.request.urlopen("http://127.0.0.1:7800/mcp", timeout=15)
except urllib.error.HTTPError as err:
    assert err.code in (401, 403), err.code
    print("MCP unauthenticated request rejected", err.code)
else:
    raise AssertionError("MCP endpoint accepted unauthenticated request")
PY_MCP
  # Real PostgreSQL transactions using a separate test DB; network remains internal.
  dc exec -T postgres createdb -U qs_ci qs_ci_ledger || fail=1
  export QD_TEST_VIRTUAL_PG_DSN
  QD_TEST_VIRTUAL_PG_DSN=$(python3 - <<'PY'
import os
from pathlib import Path
d=dict(line.split("=",1) for line in Path(os.environ["QA_COMPOSE_ENV"]).read_text().splitlines())
print(f'postgresql://qs_ci:{d["POSTGRES_PASSWORD"]}@postgres:5432/qs_ci_ledger')
PY
)
  docker run --rm --network "${COMPOSE_PROJECT_NAME}_quantdinger-network" \
    --security-opt no-new-privileges:true --entrypoint python \
    --mount "type=bind,source=$PWD/backend_api_python/tests,target=/app/tests,readonly" \
    -e QD_TEST_VIRTUAL_PG_DSN -e QUANTDINGER_ENV_FILE=/dev/null \
    -e LIVE_TRADING_ENABLED=false -e BROKER_ACCOUNTS_ENABLED=false -e CACHE_ENABLED=false \
    -e SKIP_STARTUP_HOOKS=1 quantsquirrel-test-ci:qa -m pytest -q --timeout=120 \
    tests/test_virtual_maintenance_postgres.py || fail=1
  unset QD_TEST_VIRTUAL_PG_DSN
  dc exec -T postgres psql -U qs_ci -d qs_ci -v ON_ERROR_STOP=1 -Atc \
    'SELECT (SELECT count(*) FROM qd_strategy_trades), (SELECT count(*) FROM pending_orders);' |
    grep -Fx '0|0' || fail=1
else
  echo 'Compose required services did not reach readiness'
  dc ps -a --format 'table {{.Service}}\t{{.State}}\t{{.Status}}'
  fail=1
fi
echo "QA exit status: $fail"
exit "$fail"
