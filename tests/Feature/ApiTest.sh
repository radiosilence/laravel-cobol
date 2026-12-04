# tests/Feature/ApiTest.sh

RACF="IBMUSER:$RACF_PASSWORD"

it "refuses the API without RACF credentials"
    get /api/users
    assert_status 401
    assert_see "ICH408I"
    assert_header 'WWW-Authenticate: Basic realm="RACF"'

it "refuses the wrong RACF user"
    get /api/users "GUEST:$RACF_PASSWORD"
    assert_status 401
    assert_see "USER(GUEST)"

it "refuses the right RACF user with the wrong password"
    get /api/users "IBMUSER:${RACF_PASSWORD}X"
    assert_status 401
    get /api/users "IBMUSER:"
    assert_status 401

it "ignores the X-RACF-User header it used to believe"
    _parse "$(curl -s -i -H 'X-RACF-User: IBMUSER' "$TEST_URL/api/users" | tr -d '\r')"
    assert_status 401

it "keeps whatever the user sent out of the JSON"
    get /api/users 'A"},{"X:nope'
    assert_status 401
    assert_see "USER(*UNKNOWN)"
    assert_dont_see '"X'

it "lists users as JSON for IBMUSER, in any case"
    get /api/users "ibmuser:$RACF_PASSWORD"
    assert_status 200
    assert_header "Content-Type: application/json"
    assert_see '"name":"Grace Hopper"'

it "shows a single user as JSON"
    get /api/users/2 "$RACF"
    assert_status 200
    assert_see '"email":"jean@example.com"'
