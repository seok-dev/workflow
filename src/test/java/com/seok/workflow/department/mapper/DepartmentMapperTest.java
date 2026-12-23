package com.seok.workflow.department.mapper;

import com.seok.workflow.department.dto.DepartmentResponse;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.tuple;


@SpringBootTest
@ActiveProfiles("test")
@Transactional
class DepartmentMapperTest {


    @Autowired
    private DepartmentMapper departmentMapper;

    @Autowired
    private JdbcTemplate jdbcTemplate;

    @BeforeEach
    void hideLocalSampleDepartments() {
        jdbcTemplate.update("""
                        UPDATE DEPARTMENT
                        SET IS_ACTIVE = 'N'
                        WHERE DEPARTMENT_ID IN (80001, 80002, 80003, 80004)
                            AND IS_ACTIVE = 'Y'
                """);
    }


    @Test
    @DisplayName("활성 부서가 없으면 빈 목록을 반환한다.")
    void 활성_부서가_없으면_빈_리스트가_반환된다() {

        List<DepartmentResponse> departments =
                departmentMapper.findActiveDepartments();

        assertThat(departments).isEmpty();
    }


    @Test
    @DisplayName("활성 부서만 ID 순서로 조회하고 상위 부서를 매핑한다.")
    void 활성_부서만_조회하고_상위_부서를_매핑한다() {
        String sql = """
                INSERT INTO DEPARTMENT (
                    DEPARTMENT_ID,
                    PARENT_ID,
                    NAME,
                    IS_ACTIVE
                ) VALUES (?, ?, ?, ?)
                """;

        jdbcTemplate.update(sql, 90001L, null, "테스트개발본부", "Y");
        jdbcTemplate.update(sql, 90003L, 90001L, "백엔드팀", "Y");
        jdbcTemplate.update(sql, 90002L, 90001L, "비활성화팀", "N");

        List<DepartmentResponse> departments =
                departmentMapper.findActiveDepartments();

        assertThat(departments)
                .extracting(
                        DepartmentResponse::getDepartmentId,
                        DepartmentResponse::getParentId,
                        DepartmentResponse::getName
                )
                .containsExactly(
                        tuple(90001L, null, "테스트개발본부"),
                        tuple(90003L, 90001L, "백엔드팀")
                );
    }

}