package com.seok.workflow.department.mapper;

import com.seok.workflow.department.dto.DepartmentResponse;
import org.apache.ibatis.annotations.Mapper;

import java.util.List;

@Mapper
public interface DepartmentMapper {

    List<DepartmentResponse> findActiveDepartments();
}
