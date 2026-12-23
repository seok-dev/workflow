package com.seok.workflow.department.service;

import com.seok.workflow.department.dto.DepartmentResponse;
import com.seok.workflow.department.mapper.DepartmentMapper;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class DepartmentServiceTest {

    @Mock
    private DepartmentMapper departmentMapper;

    @InjectMocks
    private DepartmentService departmentService;

    @Test
    @DisplayName("활성 부서 목록을 반환한다.")
    void 활성_부서_목록을_반환한다() {

        List<DepartmentResponse> expected = List.of(new DepartmentResponse());

        when(departmentMapper.findActiveDepartments()).thenReturn(expected);

        List<DepartmentResponse> actual = departmentService.getActiveDepartments();

        assertThat(actual).containsExactlyElementsOf(expected);
        verify(departmentMapper).findActiveDepartments();
    }
}