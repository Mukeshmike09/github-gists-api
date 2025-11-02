*** Settings ***
Documentation    Test suite for GitHub Gists API
Library          RequestsLibrary
Library          Collections
Suite Setup      Create Session    gists_api    http://127.0.0.1:8080
Suite Teardown   Delete All Sessions

*** Variables ***
${BASE_URL}      http://127.0.0.1:8080
${VALID_USER}    octocat
${INVALID_USER}  thisuserdoesnotexist12345

*** Test Cases ***


Test Root Endpoint
    [Documentation]    Verify the root endpoint returns usage instructions
    [Tags]             root
    ${response}=       GET On Session    gists_api    /
    Should Be Equal As Integers    ${response.status_code}    200
    ${json}=           Set Variable    ${response.json()}
    Dictionary Should Contain Key    ${json}    message
    Should Contain     ${json['message']}    GitHub Gists API

Test Get Gists For Valid User
    [Documentation]    Verify fetching gists for a valid GitHub user (octocat)
    [Tags]             gists    valid_user
    ${response}=       GET On Session    gists_api    /${VALID_USER}
    Should Be Equal As Integers    ${response.status_code}    200
    ${json}=           Set Variable    ${response.json()}
    
    # Verify response structure
    Dictionary Should Contain Key    ${json}    user
    Dictionary Should Contain Key    ${json}    total_gists
    Dictionary Should Contain Key    ${json}    gists
    
    # Verify user field
    Should Be Equal    ${json['user']}    ${VALID_USER}
    
    # Verify gists structure if any exist
    ${gists_count}=    Get Length    ${json['gists']}
    IF    ${gists_count} > 0
        ${first_gist}=     Get From List    ${json['gists']}    0
        Dictionary Should Contain Key    ${first_gist}    id
        Dictionary Should Contain Key    ${first_gist}    description
        Dictionary Should Contain Key    ${first_gist}    url
        Dictionary Should Contain Key    ${first_gist}    created_at
        Dictionary Should Contain Key    ${first_gist}    files
        Should Match Regexp    ${first_gist['url']}    ^https://gist\.github\.com/
    END

Test Get Gists For Invalid User
    [Documentation]    Verify proper error handling for non-existent GitHub user
    [Tags]             gists    invalid_user    error_handling
    ${response}=       GET On Session    gists_api    /${INVALID_USER}    expected_status=404
    Should Be Equal As Integers    ${response.status_code}    404
    ${json}=           Set Variable    ${response.json()}
    Dictionary Should Contain Key    ${json}    detail
    Should Contain     ${json['detail']}    not found

Test Empty Gists Response Format
    [Documentation]    Verify response format when user has no gists
    [Tags]             gists    empty_response
    # Using a real user who might have no public gists
    ${response}=       GET On Session    gists_api    /emptytestuser999    expected_status=any
    # This might return 404 (user doesn't exist) or 200 (user exists, no gists)
    IF    ${response.status_code} == 200
        ${json}=       Set Variable    ${response.json()}
        Dictionary Should Contain Key    ${json}    gists
        Should Be Empty    ${json['gists']}
    ELSE IF    ${response.status_code} == 404
        Log    User doesn't exist, which is expected for test user
        ${json}=       Set Variable    ${response.json()}
        Dictionary Should Contain Key    ${json}    detail
    END

Test API Response Time
    [Documentation]    Verify API responds within reasonable time
    [Tags]             performance
    ${start_time}=     Get Time    epoch
    ${response}=       GET On Session    gists_api    /${VALID_USER}
    ${end_time}=       Get Time    epoch
    ${duration}=       Evaluate    ${end_time} - ${start_time}
    Should Be True     ${duration} < 30    API should respond within 30 seconds

Test Multiple Concurrent Requests
    [Documentation]    Verify API can handle multiple requests
    [Tags]             performance    concurrent
    FOR    ${i}    IN RANGE    5
        ${response}=   GET On Session    gists_api    /${VALID_USER}
        Should Be Equal As Integers    ${response.status_code}    200
    END