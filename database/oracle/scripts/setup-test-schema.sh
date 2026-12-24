#!/usr/bin/env bash
set +x
set -euo pipefail
export LC_ALL=C
cd "$(dirname "$0")/../../.."

fail() { printf '%s\n' "$1" >&2; exit 1; }

# .env를 셸 코드로 실행하지 않고 Spring 테스트와 같은 키를 읽는다.
read_setting() {
    local key=$1
    if [[ -n "${!key+x}" ]]; then
        printf '%s' "${!key}"
    else
        awk -v key="$key" 'index($0, key "=") == 1 {
            sub(/\r$/, ""); print substr($0, length(key)+2); n++
        } END { if (n != 1) exit 1 }' .env
    fi
}

user=$(read_setting TEST_APP_USER) || fail 'TEST_APP_USER 설정을 확인하세요.'
[[ "$user" == WORKFLOW_TEST ]] || fail 'WORKFLOW_TEST 계정만 허용합니다.'
password=$(read_setting TEST_APP_USER_PASSWORD) || fail '테스트 비밀번호 설정을 확인하세요.'
# SQL*Plus 치환과 동적 DDL에 따옴표, 치환 문자, 줄바꿈이 들어가지 않게 한다.
pattern='^[a-zA-Z0-9_@#!%.+*=-]+$'
[[ "$password" =~ $pattern ]] || fail '빈 비밀번호 또는 지원하지 않는 문자입니다. docs/oracle-connection.md를 확인하세요.'

oracle() { docker compose exec -T oracle "$@"; }
oracle healthcheck.sh >/dev/null || fail 'Oracle 상태를 확인하세요. docker compose ps'
work=$(oracle mktemp -d /tmp/workflow-test.XXXXXXXX)
[[ "$work" =~ ^/tmp/workflow-test\.[a-zA-Z0-9]+$ ]] || fail '임시 경로 생성 실패'
trap 'oracle rm -rf -- "$work" >/dev/null || true' EXIT
COPYFILE_DISABLE=1 tar --format=ustar -C database/oracle -cf - setup ddl install.sql finish.sql test/01-schema-validation.sql | oracle tar -xf - -C "$work"

# 암호는 표준 입력으로만 전달한다. SQL*Plus는 일부 SP2 오류에도 0을 반환한다.
run_sql() {
    local marker=$1 input=$2 output rc=0
    shift 2
    output=$(printf '%s\n' "$input" | docker compose exec -T -w "$work" oracle sqlplus -s -L "$@" 2>&1) || rc=$?
    if (( rc != 0 )) || [[ "$output" =~ (ORA|SP2|PLS)-[0-9]+ ]] || [[ "$output" != *"$marker"* ]]; then
        printf '%s\n' "$output" | grep -Eo '(ORA|SP2|PLS)-[0-9]+' >&2 || true
        fail "$marker 확인 실패. 접속 정보와 기존 스키마의 설치 상태를 확인하세요."
    fi
    printf '%s\n' "$output" | grep -E '(Created WORKFLOW_TEST|Existing WORKFLOW_TEST|User: WORKFLOW_TEST|Tables: |PASS )'
}

run_sql 'PASS account' "$password" / as sysdba "@$work/setup/create-test-user.sql"
run_sql 'PASS schema' "\"$password\"" WORKFLOW_TEST@localhost:1521/FREEPDB1 "@$work/setup/install-test-schema.sql"
