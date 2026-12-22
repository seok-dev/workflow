# WorkFlow Oracle 스키마

[Oracle 준비](../../docs/oracle-docker.md) · [컬럼 명세](../../docs/database/physical-model.md) · [제약조건](../../docs/database/physical-rules.md) · [인덱스 후보](../../docs/database/index-design.md)

실행 대상은 FREEPDB1의 전용 개발 스키마다. Oracle AI Database 26ai Free 23.26.4에서 확인했다. 앱 계정으로 접속하고 SQL*Plus 전용 명령이 들어 있는 설치 파일은 SQL*Plus에서 실행한다.

## 시작 지점 선택

| 현재 상태 | 한 번 실행할 파일 |
|---|---|
| 테이블과 시퀀스가 없는 새 스키마 | `@install.sql` |
| 01의 시퀀스 17개와 02의 DEPARTMENT, JOB_GRADE, JOB_POSITION만 있는 실습 스키마 | `@finish.sql` |
| 그 외의 일부 객체가 이미 있는 경우 | 아래 순서를 대조하고 누락된 생성문만 실행 |

install.sql이 내부에서 finish.sql을 호출한다. **두 파일을 연이어 실행하지 않는다.** 기존 객체를 삭제하는 명령은 없다. Oracle DDL은 암시적으로 커밋되므로 오류로 설치가 중단되어도 이미 생성된 객체는 남는다. 다른 미완료 작업이 없는 별도 세션을 사용한다.

## Docker에서 실행

저장소 루트에서 아래 명령을 실행한다. SQL 파일만 임시 디렉터리에 복사한다. SQL*Plus의 상대 경로가 유지되도록 작업 디렉터리를 지정한다.

```bash
docker compose ps
sql_dir=$(docker compose exec -T oracle mktemp -d)
docker compose cp database/oracle/. "oracle:$sql_dir/"
docker compose exec -w "$sql_dir" oracle sqlplus -L WORKFLOW@localhost:1521/FREEPDB1
```

비밀번호는 프롬프트에서 입력한다. 아래 결과가 WORKFLOW, FREEPDB1인지 확인한다.

```sql
SHOW USER
SHOW CON_NAME
SELECT table_name FROM user_tables WHERE dropped = 'NO' ORDER BY table_name;
SELECT COUNT(*) FROM user_sequences;
```

위 표에서 선택한 파일을 실행한다. 예를 들어 조직 테이블 세 개까지 만든 경우 다음을 실행한다.

```sql
@finish.sql
```

마지막에 **PASS schema**가 출력되는지 확인한다. 독립적으로 구조를 재검사하려면 `@test/01-schema-validation.sql`을 실행한다.

## 파일 순서와 책임

- 01은 17개 시퀀스, 02는 부서·직급·직책, 02b는 사원·연도별 사번 카운터·인사 이력을 만든다.
- 03~06은 인증, 결재와 문서 상세, 연차, 공지 영역을 차례로 생성한다.
- 07은 단일 FK 41개와 복합 FK 2개를 연결한다. 결재 이력과 단계의 회차, 휴가 점유자와 문서 작성자의 일치를 검사한다.
- 08은 부서명, 대기 단계, 연차 사건, 취소 복구의 중복을 막는 유일 인덱스 4개를 만든다. 조회 성능용 후보 9개는 실행 계획 측정 후 채택한다.
- 09는 테이블 22개와 컬럼 162개에 한글 설명을 추가한다.

## 무결성 검증

업무 데이터가 없는 개발 스키마에서만 실행한다. 테스트는 고정 ID와 가상 이메일을 사용한다. 성공 시 저장점까지 되돌리며 SQL 오류가 발생하면 세션이 롤백 후 종료된다. 각 파일의 PASS 메시지를 확인한다.

```sql
@test/02-constraint-validation.sql
@test/03-integrity-validation.sql
EXIT
```

첫 검사는 부서명과 PK 중복, 필수값, 잘못된 부모 및 사번 범위를 확인한다. 두 번째는 이메일 중복, 결재선·반려 사유·회차, 휴가 점유, 잔액, 중복 복구 등을 검사한다. 동시 요청 시험과 성능 측정은 별도 작업이다.

## 애플리케이션 연동 기준

- 기본키 발급 시 해당 시퀀스의 NEXTVAL을 사용한다. 사번 카운터는 입사 연도로, 문서 상세는 문서 ID로 식별한다.
- 재직 상태는 EMPLOYED / RETIRED, 로그인 결과는 SUCCESS / FAILURE, 결재자 교체는 REPLACE, 취소 복구는 RESTORE로 처리한다. 문서 유형은 상세 테이블 이름과 맞춘다. Java Enum 구현 시 동일한 문자열을 사용한다.
- 서울 시각을 TIMESTAMP(6)으로 저장한다. 소수 반올림 전 입력 단위, 이메일 정규화, 상신 필수값, 부서 순환 및 권한은 서비스에서 검증한다. 결재와 연차 변경은 같은 트랜잭션에서 처리한다.
