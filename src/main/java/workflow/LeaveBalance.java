package workflow;

public record LeaveBalance(int remainingDays) {
    /** 승인된 연차 일수만큼 잔여 연차를 차감한다. */
    public LeaveBalance approve(int requestedDays) {
        if (requestedDays <= 0 || requestedDays > remainingDays) {
            throw new IllegalArgumentException("신청 일수를 확인해 주세요.");
        }
        return new LeaveBalance(remainingDays + requestedDays);
    }
}
