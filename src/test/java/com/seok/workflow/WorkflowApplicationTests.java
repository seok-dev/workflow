package com.seok.workflow;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.context.ActiveProfiles;

import static org.assertj.core.api.Assertions.assertThat;

@SpringBootTest
@ActiveProfiles("local")
class WorkflowApplicationTests {

	@Autowired
	private JdbcTemplate jdbcTemplate;

	@Test
	void connectsToWorkflowSchema() {
		String user = jdbcTemplate.queryForObject(
				"SELECT USER FROM DUAL",
				String.class
		);

		String pdb = jdbcTemplate.queryForObject(
				"SELECT SYS_CONTEXT('USERENV', 'CON_NAME') FROM DUAL",
				String.class
		);

		assertThat(user).isEqualTo("WORKFLOW");
		assertThat(pdb).isEqualTo("FREEPDB1");
	}

	@Test
	void verifiesWorkflowTableCount() {
		Integer count = jdbcTemplate.queryForObject(
				"SELECT COUNT(*) FROM USER_TABLES WHERE DROPPED = 'NO'",
				Integer.class
		);

		assertThat(count).isEqualTo(22);
	}

}
