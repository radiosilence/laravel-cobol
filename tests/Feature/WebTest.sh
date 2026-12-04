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
    post /users "name=Ada&email=ada%40example.com"
    assert_status 419

it "validates input like a PIC clause"
    post /users "_token=$(dotenv APP_KEY)&name=&email=nope"
    assert_status 422

it "stores a user and redirects"
    post /users "_token=$(dotenv APP_KEY)&name=Ada+Lovelace&email=ada%40example.com"
    assert_status 302
    assert_header "Location: /users/4"
    get /users/4
    assert_see "Ada Lovelace"
    assert_see "ada@example.com"

it "escapes output in {{ }}"
    post /users "_token=$(dotenv APP_KEY)&name=%3Cscript%3E&email=x%40example.com"
    get /users/5
    assert_see "&lt;script&gt;"
    assert_dont_see "<span class=\"hi\"><script>"

it "ships livewire for 3270 terminals"
    get /users/1
    assert_see "Livewire for 3270 and 5250 terminals"
    assert_see "data-pf=\"exit\""

it "keeps every user when several are created at once"
    for i in $(seq 1 12); do
        curl -s -o /dev/null --data-binary "_token=$(dotenv APP_KEY)&name=Clone+$i&email=clone$i%40example.com" "$TEST_URL/users" &
    done
    wait
    get /users
    for i in $(seq 1 12); do
        assert_see "clone$i@example.com"
    done
