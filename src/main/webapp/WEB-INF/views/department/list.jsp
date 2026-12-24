<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>

<!DOCTYPE html>
<html lang="ko">
<head>
    <meta charset="UTF-8">
    <title>부서 목록 | WorkFlow</title>
</head>
<body>

<h1>활성 부서 목록</h1>

<table>
    <thead>
    <tr>
        <th>부서 ID</th>
        <th>부서명</th>
        <th>상위 부서 ID</th>
    </tr>
    </thead>

    <tbody>
    <c:choose>
        <c:when test="${empty departments}">
            <tr>
                <td colspan="3">
                    등록된 활성 부서가 없습니다.
                </td>
            </tr>
        </c:when>

        <c:otherwise>
            <c:forEach var="department" items="${departments}">
                <tr>
                    <td>
                        <c:out value="${department.departmentId}" />
                    </td>
                    <td>
                        <c:out value="${department.name}" />
                    </td>
                    <td>
                        <c:out value="${department.parentId}"
                               default="-" />
                    </td>
                </tr>
            </c:forEach>
        </c:otherwise>
    </c:choose>
    </tbody>
</table>

</body>
</html>