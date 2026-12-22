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

Spring Boot와 JUnit은 별도 실행 구성이다. 두 구성에 아래 환경변수를 설정한다. 프로젝트 루트의 Compose용 .env가 Java 실행 구성에 자동 전달되지는 않는다.

| 변수 | 값 |
|---|---|
| APP_USER | WORKFLOW |
| APP_USER_PASSWORD | 현재 WORKFLOW 계정의 비밀번호 |
| ORACLE_PORT | 호스트에 공개한 포트. 기본값 1521 |

관리자 비밀번호는 필요하지 않다. 실행 구성의 프로젝트 파일 저장은 해제한다. 비밀번호를 코드, YAML, 공유 설정 또는 로그에 기록하지 않는다.

1. Spring Boot의 WorkflowApplication에서 JDK 17과 활성 프로필 `local`을 선택한다. [공통 설정](../src/main/resources/application.yaml)은 JSP 경로를, [로컬 설정](../src/main/resources/application-local.yaml)은 DataSource를 정의한다.
2. 실행 후 [홈 화면](http://localhost:8080/)에 환영 문구가 표시되는지 확인한다. 이 화면은 DB 조회를 수행하지 않는다.
3. JUnit의 [WorkflowApplicationTests](../src/test/java/com/seok/workflow/WorkflowApplicationTests.java)를 실행한다. 테스트는 `@ActiveProfiles("local")`로 로컬 설정을 선택한다. 별도로 웹 서버를 실행할 필요는 없다.

## 터미널에서 실행

환경변수를 현재 셸에 주입한 상태에서 아래 명령을 실행한다. macOS 기본 zsh에서는 다음과 같이 비밀번호를 화면에 표시하지 않고 입력할 수 있다.

```zsh
export JAVA_HOME=$(/usr/libexec/java_home -v 17)
export APP_USER=WORKFLOW
export ORACLE_PORT=1521
read -rs 'APP_USER_PASSWORD?WORKFLOW password: '
echo
export APP_USER_PASSWORD
./mvnw test
./mvnw spring-boot:run -Dspring-boot.run.profiles=local
```

포트를 변경했다면 ORACLE_PORT도 맞춘다. 서버를 종료한 뒤 `unset APP_USER_PASSWORD`로 현재 셸의 비밀번호 변수를 제거한다.

## 테스트 결과 해석

- 사용자와 PDB가 WORKFLOW, FREEPDB1인지 확인한다. HikariCP 시작 로그만으로는 대상 계정을 확인할 수 없다.
- USER_TABLES에서 DROPPED = 'NO'인 테이블 수가 22개인지 확인한다. 테이블 수는 현재 스키마 기준이며 스키마 변경 시 기대값도 검토한다. 상세 구조는 [스키마 검증 SQL](../database/oracle/test/01-schema-validation.sql)로 검사한다.
- 테스트는 실제 Oracle에 의존한다. 자동 빌드에서도 프로필에 필요한 환경변수와 준비된 DB가 필요하다. 접속 실패 시 컨테이너 상태, 포트, 서비스 이름, 앱 계정 비밀번호를 확인한다.
- JdbcTemplate에 전달하는 SELECT 문자열 끝에는 SQL*Plus 실행 구분자인 슬래시나 세미콜론을 넣지 않는다.
