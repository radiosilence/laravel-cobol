#!/usr/bin/env bash
# Runs inside the bench container. Writes benchmarks/RESULTS.md.
set -euo pipefail

DURATION="${DURATION:-10}"
C="${C:-10}"
OUT=/bench/RESULTS.md
ROWS=""

wait_for() {
    printf '  Waiting for %s ' "$1"
    for _ in $(seq 1 300); do
        if curl -sf -o /dev/null "$1"; then echo "OK"; return 0; fi
        printf '.'; sleep 1
    done
    echo " TIMEOUT"; exit 1
}

measure() {  # measure STACK ENDPOINT URL [-k]
    local stack="$1" endpoint="$2" url="$3" keepalive="${4:-}" out rps mean p99 failed non2xx conn
    conn="new per request"
    [ -n "$keepalive" ] && conn="keep-alive"
    ab -q $keepalive -n 200 -c "$C" -H 'X-RACF-User: IBMUSER' "$url" >/dev/null 2>&1 || true
    out="$(ab -q $keepalive -t "$DURATION" -n 1000000 -c "$C" -H 'X-RACF-User: IBMUSER' "$url" 2>&1)"
    rps="$(awk '/^Requests per second/ {print $4}' <<<"$out")"
    mean="$(awk '/^Time per request/ {print $4; exit}' <<<"$out")"
    p99="$(awk '$1 == "99%" {print $2}' <<<"$out")"
    failed="$(awk '/^Failed requests/ {print $3}' <<<"$out")"
    non2xx="$(awk '/^Non-2xx responses/ {print $3}' <<<"$out")"
    failed=$(( ${failed:-0} + ${non2xx:-0} ))
    printf '  %-20s %-14s %-16s %10s req/s   mean %8s ms   p99 %6s ms   errors %s\n' \
        "$stack" "$endpoint" "$conn" "$rps" "$mean" "$p99" "$failed"
    ROWS+="| $stack | \`GET $endpoint\` | $conn | **$rps** | $mean ms | $p99 ms | $failed |"$'\n'
}

echo
wait_for http://cobol:8000/users/1
wait_for http://laravel/users/1
echo
echo "  ${DURATION}s per run, $C concurrent, after 200 warm-up requests."
echo

for keepalive in "" -k; do
    measure "Laravel for COBOL" "/users/1"     http://cobol:8000/users/1 $keepalive
    measure "Laravel (PHP)"     "/users/1"     http://laravel/users/1 $keepalive
    measure "Laravel for COBOL" "/api/users/1" http://cobol:8000/api/users/1 $keepalive
    measure "Laravel (PHP)"     "/api/users/1" http://laravel/api/users/1 $keepalive
done

COBOL_LINES="$(wc -l < /app-src/Http/Controllers/USER-CONTROLLER.cbl)"
PHP_LINES="$(grep -c "Route::get('/users" /bench/laravel/web.php)"

cat > "$OUT" <<EOF
# Benchmark: Laravel for COBOL vs. Laravel (PHP)

Run on $(date -u '+%Y-%m-%d %H:%M UTC') with \`./cobtisan benchmark\`.

Both apps run in Docker on the same machine. Each is limited to **1 vCPU and 1 GB RAM**, roughly a \$5 VPS. Load comes from ApacheBench in a third container: ${DURATION} seconds per run, $C concurrent, after 200 warm-up requests, once opening a connection per request and once with keep-alive.

| Stack | Endpoint | Connections | Requests/sec | Mean latency | p99 | Errors |
| ----- | -------- | ----------- | -----------: | -----------: | --: | -----: |
$ROWS
| | Laravel for COBOL | Laravel (PHP) |
| - | - | - |
| Stack | GnuCOBOL 3.1, Cobtane (the epoll HTTP/1.1 server in \`framework/src/Server\`, one worker per CPU), indexed files | PHP 8.3, Apache mod_php (prefork), opcache, SQLite |
| Lines of code for \`/users/{id}\` | $COBOL_LINES (USER-CONTROLLER.cbl) | $PHP_LINES (routes/web.php) |

Laravel for COBOL runs the \`production\` image from the root \`Dockerfile\`, with \`APP_ENV=production\` and so with its templates cached. Laravel is a stock \`laravel/laravel\` install in production mode: opcache on, config, routes and views cached, no dev dependencies, out-of-the-box SQLite and database sessions. See \`benchmarks/laravel/\`.

Results depend on the machine. Run it yourself before quoting them.
EOF

echo
echo "  Results written to benchmarks/RESULTS.md"
echo
