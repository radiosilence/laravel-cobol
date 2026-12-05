# tests/Feature/ServerTest.sh - the HTTP/1.1 server itself.

it "answers the health route"
    get /up
    assert_status 200
    assert_see "APPLICATION UP"

it "keeps HTTP/1.1 connections open and answers pipelined requests in order"
    raw 'GET /up HTTP/1.1\r\nHost: t\r\n\r\nGET /nope HTTP/1.1\r\nHost: t\r\n\r\nGET /up HTTP/1.1\r\nHost: t\r\nConnection: close\r\n\r\n'
    assert_statuses "200 404 200"
    assert_no_header "Connection:"

it "closes HTTP/1.0 connections unless asked to keep them"
    raw 'GET /up HTTP/1.0\r\n\r\n'
    assert_status 200
    assert_header "Connection: close"
    raw 'GET /up HTTP/1.0\r\nConnection: keep-alive\r\n\r\nGET /up HTTP/1.0\r\n\r\n'
    assert_statuses "200 200"
    assert_header "Connection: keep-alive"

it "answers HEAD with the headers of GET and no body"
    raw 'HEAD /up HTTP/1.1\r\nHost: t\r\nConnection: close\r\n\r\n'
    assert_status 200
    assert_header "Content-Length: 23"
    assert_dont_see "APPLICATION UP"

it "sends a Date header"
    get /up
    assert_header "Date: "
    assert_header " GMT"

it "decodes a chunked request body"
    csrf
    raw "POST /users HTTP/1.1\r\nHost: t\r\nCookie: $CSRF_COOKIE\r\nTransfer-Encoding: chunked\r\nConnection: close\r\n\r\n6\r\n_token\r\n$(printf '%x' $((${#CSRF_TOKEN} + 1)))\r\n=$CSRF_TOKEN\r\nB\r\n&email=nope\r\n0\r\n\r\n"
    assert_status 422
    csrf_forget

it "says 100 Continue before the body when the client expects it"
    exec 4<>"/dev/tcp/127.0.0.1/${TEST_URL##*:}"
    printf 'POST /users HTTP/1.1\r\nHost: t\r\nContent-Length: 3\r\nExpect: 100-continue\r\nConnection: close\r\n\r\n' >&4
    read -r -t 2 interim <&4
    printf 'a=b' >&4
    _parse "$(timeout 5 cat <&4 | tr -d '\r')"
    exec 4>&-
    [ "${interim%$'\r'}" = "HTTP/1.1 100 Continue" ] || _fail "Expected 100 Continue first, got [${interim%$'\r'}]."
    assert_statuses "419"

it "refuses malformed requests with 400"
    raw 'GARBAGE\r\n\r\n'
    assert_status 400
    assert_header "Connection: close"
    raw 'GET / HTTP/1.1\r\n\r\n'
    assert_status 400
    raw 'GET / HTTP/1.1\r\nHost: t\r\n folded: header\r\n\r\n'
    assert_status 400
    raw 'POST / HTTP/1.1\r\nHost: t\r\nContent-Length: 3\r\nTransfer-Encoding: chunked\r\n\r\n'
    assert_status 400
    raw 'POST / HTTP/1.1\r\nHost: t\r\nContent-Length: 3\r\nContent-Length: 4\r\n\r\n'
    assert_status 400

it "refuses bare CR and LF wherever a line could end"
    raw '\nGET /up HTTP/1.1\r\nHost: t\r\n\r\n'
    assert_status 400
    raw 'POST /up HTTP/1.1\r\nHost: t\r\nTransfer-Encoding: chunked\r\n\r\n1;a\nb\r\nx\r\n0\r\n\r\n'
    assert_status 400
    raw 'POST /up HTTP/1.1\r\nHost: t\r\nTransfer-Encoding: chunked\r\n\r\n0\r\nnot a trailer\r\n\r\n'
    assert_status 400
    raw 'POST /up HTTP/1.1\r\nHost: t\r\nTransfer-Encoding: chunked\r\n\r\n0\r\nX-T: a\rb\r\n\r\n'
    assert_status 400

it "accepts empty lines before a request and well-formed trailers"
    raw '\r\nGET /up HTTP/1.1\r\nHost: t\r\nConnection: close\r\n\r\n'
    assert_status 200
    raw 'GET /up HTTP/1.1\r\nHost: t\r\nTransfer-Encoding: chunked\r\nConnection: close\r\n\r\n1;name=val\r\nx\r\n0\r\nX-Trailer: 1\r\n\r\n'
    assert_status 200

it "refuses what does not fit the copybooks"
    raw "POST /users HTTP/1.1\r\nHost: t\r\nContent-Length: 4001\r\n\r\n"
    assert_status 413
    raw "GET /$(head -c 1500 /dev/zero | tr '\0' a) HTTP/1.1\r\nHost: t\r\n\r\n"
    assert_status 414
    raw "GET / HTTP/1.1\r\nHost: t\r\nX-Big: $(head -c 600 /dev/zero | tr '\0' a)\r\n\r\n"
    assert_status 431

it "refuses other protocols and codings"
    raw 'GET / HTTP/2.0\r\nHost: t\r\n\r\n'
    assert_status 505
    raw 'POST / HTTP/1.1\r\nHost: t\r\nTransfer-Encoding: gzip\r\n\r\n'
    assert_status 501
    raw 'POST / HTTP/1.1\r\nHost: t\r\nExpect: 200-ok\r\n\r\n'
    assert_status 417

it "answers 408 when a request stops halfway"
    raw 'GET /up HTTP/1.1\r\nHost: t\r\n'
    assert_status 408

it "reloads the workers on SIGHUP without dropping requests"
    kill -HUP "$SERVER_PID"
    get /up
    assert_status 200
    sleep 0.5
    get /up
    assert_status 200

it "answers to Laravel Octane's commands"
    bash ./cobtisan octane:status >/dev/null || _fail "Expected octane:status to find the test server."
    bash ./cobtisan cobtane:start --no-such-option >/dev/null 2>&1 && _fail "Expected an unknown option to be refused."

it "finishes requests in flight when it is told to stop"
    port=$(( ${TEST_URL##*:} + 1 ))
    bash ./cobtisan octane:start --port=$port --workers 1 2>/dev/null &
    drain_pid=$!
    for _ in $(seq 1 50); do curl -sf -o /dev/null "http://127.0.0.1:$port/up" && break; sleep 0.1; done
    exec 4<>"/dev/tcp/127.0.0.1/$port"
    printf 'GET /up HTTP/1.1\r\nHost: t\r\n' >&4
    sleep 0.3
    kill -TERM $drain_pid
    sleep 0.3
    printf '\r\n' >&4
    _parse "$(timeout 5 cat <&4 | tr -d '\r')"
    exec 4>&-
    wait $drain_pid
    drain_rc=$?
    assert_status 200
    assert_header "Connection: close"
    [ $drain_rc -eq 0 ] || _fail "Expected the server to exit with RC=0, got $drain_rc."
