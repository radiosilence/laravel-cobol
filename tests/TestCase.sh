# tests/TestCase.sh - a tiny Pest, in uppercase.
#
# cobtisan test starts a Cobtane server on its own port and a
# test database; requests go to it over HTTP at $TEST_URL.

PASSED=0
FAILED=0
T0=$(date +%s%N)
RESPONSE_STATUS=""
RESPONSE_HEADERS=""
RESPONSE_BODY=""
CURRENT_TEST=""
CURRENT_OK=1

_parse() {  # _parse RAW: splits the first response in RAW
    RESPONSE_RAW="$1"
    RESPONSE_HEADERS="$(printf '%s\n' "$1" | sed '/^$/q')"
    RESPONSE_BODY="$(printf '%s\n' "$1" | sed '1,/^$/d')"
    RESPONSE_STATUS="$(printf '%s\n' "$RESPONSE_HEADERS" | sed -n '1s/^HTTP\/1\.[01] \([0-9]*\).*/\1/p')"
}

_request() {  # _request METHOD URI [BODY] [RACF-USER]
    local method="$1" uri="$2" body="${3:-}" racf="${4:-}" args=()
    [ -n "$racf" ] && args+=(-H "X-RACF-User: $racf")
    [ -n "${CSRF_COOKIE:-}" ] && args+=(-H "Cookie: $CSRF_COOKIE")
    [ "$method" = POST ] && args+=(--data-binary "$body")
    _parse "$(curl -s -i -X "$method" "${args[@]}" "$TEST_URL$uri" | tr -d '\r')"
}

get()  { _request GET "$1" "" "${2:-}"; }
post() { _request POST "$1" "$2"; }

# csrf: opens the users page without a cookie, as a new visitor
# would, and keeps the CSRF_TOKEN and CSRF_COOKIE it hands out.
# Later requests send the cookie until csrf_forget.
csrf() {
    CSRF_COOKIE=""
    get /users
    CSRF_TOKEN="$(printf '%s' "$RESPONSE_BODY" | sed -n 's/.*name="_token" value="\([0-9a-f]*\)".*/\1/p' | head -1)"
    CSRF_COOKIE="$(printf '%s' "$RESPONSE_HEADERS" | sed -n 's/^Set-Cookie: \(XSRF-TOKEN=[0-9a-f]*\);.*/\1/p' | head -1)"
}
csrf_forget() { CSRF_COOKIE=""; CSRF_TOKEN=""; }

# raw BYTES: writes BYTES (printf escapes allowed) to a fresh
# connection and reads until the server closes it.
raw() {
    _parse "$(timeout 5 bash -c \
        'exec 3<>"/dev/tcp/127.0.0.1/$1"; printf "$2" >&3; cat <&3' \
        _ "${TEST_URL##*:}" "$1" | tr -d '\r')"
}

it() {
    _finish_test
    CURRENT_TEST="$1"
    CURRENT_OK=1
}

_fail() {
    if [ $CURRENT_OK -eq 1 ]; then
        CURRENT_OK=0
        printf "  ${R}✗${N} %s\n" "$(printf '%s' "$CURRENT_TEST" | tr a-z A-Z)"
    fi
    printf "      ${R}%s${N}\n" "$1"
}

_finish_test() {
    [ -z "$CURRENT_TEST" ] && return 0
    if [ $CURRENT_OK -eq 1 ]; then
        PASSED=$((PASSED + 1))
        printf "  ${G}✓${N} %s\n" "$(printf '%s' "$CURRENT_TEST" | tr a-z A-Z)"
    else
        FAILED=$((FAILED + 1))
    fi
    CURRENT_TEST=""
}

assert_status() {
    [ "$RESPONSE_STATUS" = "$1" ] || _fail "Expected status $1, got ${RESPONSE_STATUS:-nothing}."
}

assert_see() {
    printf '%s' "$RESPONSE_BODY" | grep -qF -- "$1" || _fail "Expected to see [$1]."
}

assert_dont_see() {
    printf '%s' "$RESPONSE_BODY" | grep -qF -- "$1" && _fail "Did not expect to see [$1]." || true
}

assert_header() {
    printf '%s' "$RESPONSE_HEADERS" | grep -qF -- "$1" || _fail "Expected header [$1]."
}

assert_no_header() {
    printf '%s' "$RESPONSE_HEADERS" | grep -qiF -- "$1" && _fail "Did not expect header [$1]." || true
}

assert_statuses() {  # assert_statuses "200 404": every status line in the stream, in order
    local got
    got="$(printf '%s' "$RESPONSE_RAW" | grep -aoE 'HTTP/1\.1 [0-9]{3}' | cut -d' ' -f2 | tr '\n' ' ')"
    [ "${got% }" = "$1" ] || _fail "Expected statuses [$1], got [${got% }]."
}

test_summary() {
    _finish_test
    local ms=$(( ($(date +%s%N) - T0) / 1000000 ))
    echo
    if [ $FAILED -gt 0 ]; then
        printf "  ${B}Tests:${N}    ${R}%d failed${N}, ${G}%d passed${N}\n" "$FAILED" "$PASSED"
    else
        printf "  ${B}Tests:${N}    ${G}%d passed${N}\n" "$PASSED"
    fi
    printf "  ${B}Duration:${N} %sms (well within the batch window)\n\n" "$ms"
    [ $FAILED -eq 0 ]
}
