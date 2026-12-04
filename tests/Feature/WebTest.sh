# tests/Feature/WebTest.sh

it "renders the welcome page"
    get /
    assert_status 200
    assert_see "Laravel for COBOL"
    assert_header "X-Powered-By: COBOL-85"

it "lists the seeded users"
    get /users
    assert_status 200
    assert_see "Grace Hopper"
    assert_see "Jean Sammet"

it "shows a user by id"
    get /users/1
    assert_status 200
    assert_see "grace@example.com"

it "abends with S0C7 on a non-numeric id"
    get /users/abc
    assert_status 500
    assert_see "S0C7"

it "returns 404 for a missing user"
    get /users/999
    assert_status 404
    assert_see "No query results"

it "returns 404 for an unknown route"
    get /this/does/not/exist
    assert_status 404

it "rejects a POST without a CSRF token"
    csrf_forget
    post /users "name=Ada&email=ada%40example.com"
    assert_status 419

it "hands out a CSRF token in a cookie, never the app key"
    csrf
    assert_header "Set-Cookie: XSRF-TOKEN="
    assert_header "; Path=/; HttpOnly; SameSite=Lax"
    [ ${#CSRF_TOKEN} -eq 64 ] || _fail "Expected a 64-character token, got [$CSRF_TOKEN]."
    assert_dont_see "$(dotenv APP_KEY)"

it "keeps the token for as long as the cookie"
    csrf
    get /users
    assert_no_header "Set-Cookie"
    assert_see "value=\"$CSRF_TOKEN\""

it "gives every visitor a token of their own"
    csrf
    first="$CSRF_TOKEN"
    csrf
    [ "$CSRF_TOKEN" != "$first" ] || _fail "Expected a new visitor to get a new token."

it "refuses a token without its cookie, or the app key as one"
    csrf
    cookie="$CSRF_COOKIE"
    CSRF_COOKIE=""
    post /users "_token=$CSRF_TOKEN&name=Ada&email=ada%40example.com"
    assert_status 419
    CSRF_COOKIE="$cookie"
    post /users "_token=$(dotenv APP_KEY)&name=Ada&email=ada%40example.com"
    assert_status 419
    CSRF_COOKIE="$cookie; $cookie"
    post /users "_token=$CSRF_TOKEN&name=Ada&email=ada%40example.com"
    assert_status 419

it "validates input like a PIC clause"
    csrf
    post /users "_token=$CSRF_TOKEN&name=&email=nope"
    assert_status 422

it "stores a user and redirects"
    csrf
    post /users "_token=$CSRF_TOKEN&name=Ada+Lovelace&email=ada%40example.com"
    assert_status 302
    assert_header "Location: /users/4"
    get /users/4
    assert_see "Ada Lovelace"
    assert_see "ada@example.com"

it "escapes output in {{ }}"
    csrf
    post /users "_token=$CSRF_TOKEN&name=%3Cscript%3E&email=x%40example.com"
    get /users/5
    assert_see "&lt;script&gt;"
    assert_dont_see "<span class=\"hi\"><script>"

it "ships livewire for 3270 terminals"
    get /users/1
    assert_see "Livewire for 3270 and 5250 terminals"
    assert_see "data-pf=\"exit\""

it "keeps every user when several are created at once"
    csrf
    pids=()
    for i in $(seq 1 12); do
        curl -s -o /dev/null -H "Cookie: $CSRF_COOKIE" --data-binary "_token=$CSRF_TOKEN&name=Clone+$i&email=clone$i%40example.com" "$TEST_URL/users" &
        pids+=($!)
    done
    wait "${pids[@]}"
    get /users
    for i in $(seq 1 12); do
        assert_see "clone$i@example.com"
    done

it "keeps quotes in names inside their JSON strings"
    csrf
    post /users "_token=$CSRF_TOKEN&name=Ada+%22The+Countess%22+%5CL&email=quote%40example.com"
    csrf_forget
    get /api/users "$RACF"
    assert_status 200
    assert_see '"name":"Ada \"The Countess\" \\L"'
