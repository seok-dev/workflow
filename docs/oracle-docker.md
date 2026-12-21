# WorkFlow Oracle 로컬 개발 환경

[이슈 #23](https://github.com/seok-dev/workflow/issues/23) · [Compose 설정](../compose.yaml) · [환경변수 양식](../.env.example) · [DB 설계](database/README.md)

Docker Desktop 또는 Docker Engine과 Compose를 실행하고 저장소 루트에서 작업한다. 이 환경은 Oracle과 개발 계정을 준비한다. 애플리케이션 테이블 생성은 별도 작업이다.

## 1. 최초 설정

```bash
docker version
docker compose version
cp -n .env.example .env
git check-ignore .env
```

기존 파일이 있으면 그대로 사용한다. 편집기에서 `.env`를 열고 아래 값을 설정한다. 실제 비밀번호는 커밋하거나 로그에 남기지 않는다.

| 변수 | 용도 |
|---|---|
| ORACLE_PASSWORD | 최초 초기화에 사용할 SYS, SYSTEM 관리자 비밀번호 |
| APP_USER | 개발 계정 WORKFLOW |
| APP_USER_PASSWORD | 관리자와 다른 개발 계정 비밀번호 |
| ORACLE_PORT | Mac에서 접속할 포트. 기본값 1521 |

## 2. 실행과 상태 확인

```bash
docker compose config --quiet
docker compose pull oracle
docker compose up -d oracle
docker compose ps
```

[Oracle Free 이미지](https://github.com/gvenzl/oci-oracle-free) `gvenzl/oracle-free:23.26.4-slim`을 사용한다. 최초 실행은 초기화에 시간이 걸린다. 상태가 healthy가 될 때까지 기다린다. 시작이 지연되면 `docker compose logs --tail=50 oracle`로 확인한다. 로그 공유 전 민감한 값이 없는지 확인한다.

## 3. 접속 확인

IntelliJ Database에서 Oracle 데이터 소스를 추가한다. 호스트는 `127.0.0.1`, 포트는 ORACLE_PORT, 서비스 이름은 `FREEPDB1`, 사용자는 `WORKFLOW`다. 비밀번호는 전용 입력란에 입력한다. 드라이버를 설치하고 Test Connection을 실행한다.

컨테이너 내부 SQL*Plus는 호스트 포트 설정과 관계없이 1521을 사용한다.

```bash
docker compose exec oracle sqlplus -L WORKFLOW@localhost:1521/FREEPDB1
```

프롬프트에서 비밀번호를 입력하고 다음 SQL로 사용자, 서비스 대상과 서울 시각을 확인한다.

```sql
SELECT USER AS current_username,
       SYS_CONTEXT('USERENV', 'CON_NAME') AS database_name,
       SYSTIMESTAMP AT TIME ZONE 'Asia/Seoul' AS korea_time
FROM dual;
```

WORKFLOW와 FREEPDB1이 표시되면 연결된 것이다. SQL*Plus는 `EXIT`로 종료한다.

## 4. 중지와 재실행

- 일시 중지는 `docker compose stop oracle`, 재시작은 `docker compose start oracle`을 사용한다.
- 환경변수를 수정한 다음에는 `docker compose up -d oracle`로 변경 사항을 적용한다. 기존 볼륨에 저장된 DB 비밀번호는 별도로 변경해야 한다.
- 로컬 개발 계정 복구 시 `docker compose exec oracle sqlplus / as sysdba`로 접속한다. `ALTER SESSION SET CONTAINER = FREEPDB1;` 실행 후 `SHOW CON_NAME`으로 확인하고 `PASSWORD WORKFLOW`로 변경한다. 새 비밀번호와 APP_USER_PASSWORD를 일치시킨다.

## 5. 데이터 유지 검증

개발 환경에서만 진행한다. 연결된 세션의 작업을 마무리하고 커밋한다. 기존 테이블과 이름이 겹치면 다른 이름을 사용한다.

```sql
CREATE TABLE WF_VOLUME_TEST (
    TEST_ID NUMBER(19) PRIMARY KEY,
    TEST_MESSAGE VARCHAR2(200 CHAR) NOT NULL,
    CREATED_AT TIMESTAMP(6) NOT NULL
);
INSERT INTO WF_VOLUME_TEST VALUES (
    1, 'WorkFlow Docker Volume 영속성 테스트',
    CAST(SYSTIMESTAMP AT TIME ZONE 'Asia/Seoul' AS TIMESTAMP(6))
);
COMMIT;
SELECT * FROM WF_VOLUME_TEST;
```

조회 결과를 기록하고 연결을 종료한다. 같은 프로젝트 이름으로 실행한다. **데이터를 보존하려면 볼륨까지 삭제하는 `down -v`를 사용하지 않는다.**

```bash
docker compose ps -q oracle
docker volume inspect workflow_oracle-data --format '{{.CreatedAt}}'
docker compose down
docker compose up -d oracle
docker compose ps
docker compose ps -q oracle
docker volume inspect workflow_oracle-data --format '{{.CreatedAt}}'
```

기본 프로젝트 이름은 workflow다. 새 컨테이너가 healthy가 되면 다시 접속해 같은 SELECT를 실행한다. 컨테이너 ID가 달라지고 볼륨 생성 시각과 행의 모든 값이 같으면 검증에 성공한 것이다. 실습을 마친 뒤 본인이 만든 테스트 테이블만 `DROP TABLE WF_VOLUME_TEST;`로 정리한다.
