#!/usr/bin/env bash
# Offline test of run_e2e.sh: the client credit step and the billed client.
# Fakes curl, redis-cli and docker on PATH, and checks which Redis commands
# the runner sent and which client_id each submit carried.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RUNNER="$HERE/../run_e2e.sh"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$WORK/bin"
cat >"$WORK/bin/curl" <<'SH'
#!/usr/bin/env bash
# A submit records the payload's client_id and returns a task; a task poll
# answers "failed" so each case ends at once. Anything else succeeds silently.
data=""; url=""
while (($#)); do
  case "$1" in
    -d) data="$2"; shift 2 ;;
    -H|-X) shift 2 ;;
    -*) shift ;;
    *) url="$1"; shift ;;
  esac
done
case "$url" in
  */api/v1/submit) jq -r '.client_id' "${data#@}" >>"$SUBMIT_CLIENTS"; echo '{"task_id":"t1"}' ;;
  */api/v1/task/*) echo '{"status":"failed"}' ;;
esac
exit 0
SH
cat >"$WORK/bin/redis-cli" <<'SH'
#!/usr/bin/env bash
echo "$*" >>"$REDIS_CALLS"
[[ -n "${FAKE_REDIS_DOWN:-}" ]] && { echo "Could not connect to Redis" >&2; exit 1; }
[[ " $* " == *" GET "* ]] && echo 42
exit 0
SH
cat >"$WORK/bin/docker" <<'SH'
#!/usr/bin/env bash
# "docker ps" lists FAKE_DOCKER_PS; "docker exec <c> cmd..." runs cmd here.
case "$1" in
  ps) [[ -n "${FAKE_DOCKER_PS:-}" ]] && echo "$FAKE_DOCKER_PS"; exit 0 ;;
  exec) shift 2; exec "$@" ;;
esac
exit 0
SH
chmod +x "$WORK/bin/"*
fail=0
run() {
  : >"$WORK/calls"
  : >"$WORK/clients"
  env PATH="$WORK/bin:$PATH" REDIS_CALLS="$WORK/calls" SUBMIT_CLIENTS="$WORK/clients" TIER=no-such-tier \
    LOG_DIR="$WORK/logs" "$@" bash "$RUNNER" >"$WORK/out" 2>&1 || true
}
check() {
  if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; cat "$WORK/out"; cat "$WORK/calls"; fail=1; fi
}

run CLIENT_CREDIT_PWQC=7
check "a set amount is written" 'grep -q "SET economy:client:client-01:balance 7" "$WORK/calls"'

run CLIENT_CREDIT_PWQC=skip
check "skip sends no SET" '! grep -q "SET" "$WORK/calls"'
check "skip still reads the balance" 'grep -q "GET economy:client:client-01:balance" "$WORK/calls"'
check "skip reports the balance" 'grep -q "\"balance_pwqc\":\"42\"" "$WORK/out"'

run CLIENT_CREDIT_PWQC=skip FAKE_DOCKER_PS=wqc-redis
check "skip sends no SET through docker" '! grep -q "SET" "$WORK/calls"'
check "skip reads the balance through docker" 'grep -qx "GET economy:client:client-01:balance" "$WORK/calls"'

run CLIENT_CREDIT_PWQC=skip FAKE_REDIS_DOWN=1
check "skip without a reachable Redis still runs" 'grep -q "summary: pass=0 fail=0 skip=13" "$WORK/out"'
check "skip without a reachable Redis says so" 'grep -q "\"balance_pwqc\":\"unknown\"" "$WORK/out"'

run CLIENT_CREDIT_PWQC=7 FAKE_REDIS_DOWN=1
check "a set amount with Redis down stops the run" '! grep -q "summary:" "$WORK/out"'

run CLIENT_CREDIT_PWQC=skip CLIENT_ID=alice TIER=fast POLL_SECS=0
check "every case was submitted" '[[ $(wc -l <"$WORK/clients") -eq 12 ]]'
check "submits bill CLIENT_ID" '[[ -z $(grep -vx alice "$WORK/clients") ]]'

exit "$fail"
