# Spring Boot 로컬 실행과 Oracle 연결 검증

## 실행 전 확인

저장소 루트에서 JDK 17과 Oracle 상태를 확인한다.

```bash
./mvnw -v
docker compose up -d oracle
docker compose ps
```

처음 실행한다면 [Oracle 개발 환경](oracle-docker.md)을 먼저 구성한다. 컨테이너가 healthy가 되면 [스키마 설치 가이드](../database/oracle/README.md)에 따라 WORKFLOW 계정에 테이블 22개가 있는지 확인한다. 설치가 끝난 스키마에 생성문을 다시 실행하지 않는다.

## IntelliJ 설정

Spring Boot의 local 실행 구성에 아래 환경변수를 설정한다. JUnit은 아래 테스트 전용 설정을 사용한다.

| 변수 | 값 |
|---|---|
| APP_USER | WORKFLOW |
| APP_USER_PASSWORD | 현재 WORKFLOW 계정의 비밀번호 |
| ORACLE_PORT | 호스트에 공개한 포트. 기본값 1521 |

관리자 비밀번호는 필요하지 않다. 실행 구성의 프로젝트 파일 저장은 해제한다. 비밀번호를 코드, YAML, 공유 설정 또는 로그에 기록하지 않는다.

1. Spring Boot의 WorkflowApplication에서 JDK 17과 활성 프로필 `local`을 선택한다. [공통 설정](../src/main/resources/application.yaml)은 JSP 경로를, [로컬 설정](../src/main/resources/application-local.yaml)은 DataSource를 정의한다.
2. 실행 후 [홈 화면](http://localhost:8080/)에 환영 문구가 표시되는지 확인한다. 이 화면은 DB 조회를 수행하지 않는다.
## 테스트 스키마 준비

개발용 WORKFLOW와 테스트용 WORKFLOW_TEST는 같은 FREEPDB1 안에서 서로 다른 테이블을 소유한다. 저장소 루트의 Git 추적 제외 파일 `.env`에 `TEST_APP_USER=WORKFLOW_TEST`와 전용 `TEST_APP_USER_PASSWORD`를 한 줄씩 작성한다. 개발 계정 암호를 재사용하지 않는다. 값은 따옴표나 공백 없이 입력한다. 설치 스크립트에서 허용하는 문자는 영문, 숫자, `_ @ # ! % . + * = -`다. 셸에 같은 변수가 있으면 그 값이 우선한다.

Oracle이 healthy가 되면 저장소 루트에서 실행한다. 기존 볼륨을 유지한다.

```bash
./database/oracle/scripts/setup-test-schema.sh
./mvnw clean test
```

1. Bash가 로컬 Compose의 oracle 서비스에 필요한 SQL만 임시 복사한다. 관리자 연결은 컨테이너 내부 OS 인증을 사용한다. [계정 준비](../database/oracle/setup/create-test-user.sql)는 계정이 없을 때만 생성하고 접속, 테이블, 시퀀스 생성 권한과 USERS 100MB를 부여한다. 기존 계정의 암호와 권한은 변경하지 않는다.
2. [설치 판단](../database/oracle/setup/install-test-schema.sql)은 테스트 계정으로 다시 접속하고 사용자, 현재 스키마, PDB를 검사한다. 빈 스키마에서는 [install.sql](../database/oracle/install.sql)을 실행한다. 객체가 이미 있으면 [구조 검증](../database/oracle/test/01-schema-validation.sql)만 수행한다. 출력된 개수는 설치 전 값이다. 마지막 `PASS schema`와 종료 코드 0을 확인한다.
3. 접속 오류 ORA-01017은 테스트 계정과 암호를 확인한다. ORA-20003은 구조 검증 실패다. Oracle DDL은 오류 전까지 적용된 내용이 남는다. [DDL 순서](../database/oracle/README.md)와 실제 객체를 대조해 누락분만 복구하고 다시 검증한다. 스크립트는 기존 객체나 행을 삭제하지 않는다.
4. JUnit은 `@ActiveProfiles("test")`와 [테스트 설정](../src/test/resources/application-test.yaml)으로 루트의 .env를 읽는다. IntelliJ의 작업 디렉터리를 저장소 루트로 지정한다. 웹 서버는 필요 없다. Mapper 테스트는 부서 테이블이 빈 상태를 전제로 하므로 샘플 데이터는 개발 계정에만 등록한다.

## 터미널에서 개발 서버 실행

환경변수를 현재 셸에 주입한 상태에서 아래 명령을 실행한다. macOS 기본 zsh에서는 다음과 같이 비밀번호를 화면에 표시하지 않고 입력할 수 있다.

```zsh
export JAVA_HOME=$(/usr/libexec/java_home -v 17)
export APP_USER=WORKFLOW
export ORACLE_PORT=1521
read -rs 'APP_USER_PASSWORD?WORKFLOW password: '
echo
export APP_USER_PASSWORD
./mvnw spring-boot:run -Dspring-boot.run.profiles=local
```

포트를 변경했다면 ORACLE_PORT도 맞춘다. 서버를 종료한 뒤 `unset APP_USER_PASSWORD`로 현재 셸의 비밀번호 변수를 제거한다.

## 테스트 결과 해석

- 사용자와 PDB가 WORKFLOW_TEST, FREEPDB1인지 확인한다. HikariCP 시작 로그만으로는 대상 계정을 확인할 수 없다.
- USER_TABLES에서 DROPPED = 'NO'인 테이블 수가 22개인지 확인한다. 테이블 수는 현재 스키마 기준이며 스키마 변경 시 기대값도 검토한다. 상세 구조는 [스키마 검증 SQL](../database/oracle/test/01-schema-validation.sql)로 검사한다.
- 테스트는 실제 Oracle에 의존한다. 자동 빌드에서도 프로필에 필요한 환경변수와 준비된 DB가 필요하다. 접속 실패 시 컨테이너 상태, 포트, 서비스 이름, 앱 계정 비밀번호를 확인한다.
- JdbcTemplate에 전달하는 SELECT 문자열 끝에는 SQL*Plus 실행 구분자인 슬래시나 세미콜론을 넣지 않는다.
