package com.seok.workflow.department.dto;

import lombok.Getter;

@Getter
public class DepartmentResponse {

    private Long departmentId;
    private Long parentId;
    private String name;
}
