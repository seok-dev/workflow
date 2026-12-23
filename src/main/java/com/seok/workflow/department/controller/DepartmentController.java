package com.seok.workflow.department.controller;


import com.seok.workflow.department.dto.DepartmentResponse;
import com.seok.workflow.department.service.DepartmentService;
import lombok.RequiredArgsConstructor;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;

import java.util.List;

@Controller
@Profile("local")
@RequestMapping("/local/departments")
@RequiredArgsConstructor
public class DepartmentController {

    private final DepartmentService departmentService;


    @GetMapping
    public String showDepartmentList(Model model) {
        List<DepartmentResponse> departments = departmentService.getActiveDepartments();

        model.addAttribute("departments", departments);

        return "department/list";
    }

}
