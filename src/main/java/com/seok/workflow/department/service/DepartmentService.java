package com.seok.workflow.department.service;

import com.seok.workflow.department.dto.DepartmentResponse;
import com.seok.workflow.department.mapper.DepartmentMapper;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
@Transactional(readOnly = true)
@RequiredArgsConstructor
public class DepartmentService {

    private final DepartmentMapper departmentMapper;

    public List<DepartmentResponse> getActiveDepartments() {
        return departmentMapper.findActiveDepartments();
    }

}