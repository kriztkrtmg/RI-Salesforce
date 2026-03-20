/**
 * @description Unit tests for RI_GoalSettingDTO — verifies getDaysInMonth calendar logic,
 *              shared constants, and DTO inner class instantiation.
 * @author      Renegade Insurance
 * @group       Goal Setting
 */
@IsTest
private class RI_GoalSettingDTO_TEST {
    @IsTest
    static void testGetDaysInMonth() {
        // Standard months
        System.assertEquals(31, RI_GoalSettingDTO.getDaysInMonth(2026, 1), 'January should have 31 days');
        System.assertEquals(30, RI_GoalSettingDTO.getDaysInMonth(2026, 4), 'April should have 30 days');
        System.assertEquals(30, RI_GoalSettingDTO.getDaysInMonth(2026, 6), 'June should have 30 days');
        System.assertEquals(28, RI_GoalSettingDTO.getDaysInMonth(2026, 2), 'Feb non-leap should have 28 days');

        // Leap year (divisible by 4, not 100)
        System.assertEquals(29, RI_GoalSettingDTO.getDaysInMonth(2024, 2), '2024 leap year Feb should have 29 days');

        // Century non-leap (divisible by 100, not 400)
        System.assertEquals(28, RI_GoalSettingDTO.getDaysInMonth(1900, 2), '1900 century non-leap Feb should have 28 days');

        // Century leap (divisible by 400)
        System.assertEquals(29, RI_GoalSettingDTO.getDaysInMonth(2000, 2), '2000 century leap Feb should have 29 days');

        // December
        System.assertEquals(31, RI_GoalSettingDTO.getDaysInMonth(2026, 12), 'December should have 31 days');
    }

    @IsTest
    static void testConstants() {
        System.assertEquals('Agency Manager', RI_GoalSettingDTO.AGENCY_MANAGER, 'AGENCY_MANAGER constant');

        System.assertEquals(3, RI_GoalSettingDTO.WRITTEN_RECORD_TYPES.size(), 'WRITTEN_RECORD_TYPES size');
        System.assertEquals(3, RI_GoalSettingDTO.PROSPECTIVE_RECORD_TYPES.size(), 'PROSPECTIVE_RECORD_TYPES size');
        System.assertEquals(6, RI_GoalSettingDTO.ALL_OPPORTUNITY_RECORD_TYPES.size(), 'ALL_OPPORTUNITY_RECORD_TYPES size');
        System.assertEquals(3, RI_GoalSettingDTO.RENEWAL_RECORD_TYPE_NAMES.size(), 'RENEWAL_RECORD_TYPE_NAMES size');
        System.assertEquals(5, RI_GoalSettingDTO.RENEWAL_BASE_STATUSES.size(), 'RENEWAL_BASE_STATUSES size');
        System.assertEquals(5, RI_GoalSettingDTO.RENEWED_SUPERSEDING_STATUSES.size(), 'RENEWED_SUPERSEDING_STATUSES size');
    }

    @IsTest
    static void testUserInfoAndAgencyMemberDTO() {
        RI_GoalSettingDTO.UserInfoDTO userInfo = new RI_GoalSettingDTO.UserInfoDTO();
        userInfo.isAdmin = true;
        userInfo.agencyId = '001000000000001';
        userInfo.agencyName = 'Test Agency';
        System.assertEquals(true, userInfo.isAdmin, 'isAdmin');
        System.assertEquals('001000000000001', userInfo.agencyId, 'agencyId');
        System.assertEquals('Test Agency', userInfo.agencyName, 'agencyName');

        RI_GoalSettingDTO.AgencyMemberDTO member = new RI_GoalSettingDTO.AgencyMemberDTO();
        member.id = 'a01000000000001';
        member.userId = '005000000000001';
        member.name = 'John Doe';
        member.role = 'Producer';
        System.assertEquals('a01000000000001', member.id, 'member id');
        System.assertEquals('005000000000001', member.userId, 'member userId');
        System.assertEquals('John Doe', member.name, 'member name');
        System.assertEquals('Producer', member.role, 'member role');
    }

    @IsTest
    static void testGoalInputDTO() {
        RI_GoalSettingDTO.GoalInputDTO input = new RI_GoalSettingDTO.GoalInputDTO();
        input.agencyMemberId = 'a01000000000001';
        input.goalDate = '2026-03-01';
        input.targetBoundPremium = 70000;
        input.targetRenewalRate = 90;
        input.targetCloseRate = 30;
        System.assertEquals('a01000000000001', input.agencyMemberId, 'agencyMemberId');
        System.assertEquals('2026-03-01', input.goalDate, 'goalDate');
        System.assertEquals(70000, input.targetBoundPremium, 'targetBoundPremium');
        System.assertEquals(90, input.targetRenewalRate, 'targetRenewalRate');
        System.assertEquals(30, input.targetCloseRate, 'targetCloseRate');
    }

    @IsTest
    static void testProducerRowAndDashboardDTO() {
        RI_GoalSettingDTO.ProducerRowDTO row = new RI_GoalSettingDTO.ProducerRowDTO();
        row.memberId = 'a01000000000001';
        row.memberName = 'Jane Doe';
        row.status = 'on_track';
        row.targetBoundPremium = 70000;
        row.actualBoundPremium = 80000;
        row.targetRenewalRate = 90;
        row.actualRenewalRate = 92;
        row.targetCloseRate = 30;
        row.actualCloseRate = 35;
        System.assertEquals('on_track', row.status, 'row status');
        System.assertEquals(80000, row.actualBoundPremium, 'row actualBoundPremium');

        RI_GoalSettingDTO.DashboardDTO dash = new RI_GoalSettingDTO.DashboardDTO();
        dash.totalBoundPremium = 160000;
        dash.totalTargetBoundPremium = 140000;
        dash.overallRenewalRate = 91;
        dash.overallTargetRenewalRate = 90;
        dash.overallCloseRate = 32;
        dash.overallTargetCloseRate = 30;
        dash.producersOnTrack = 1;
        dash.producersBehind = 1;
        dash.daysInMonth = 31;
        dash.currentDayOfMonth = 20;
        dash.rows = new List<RI_GoalSettingDTO.ProducerRowDTO>{ row };
        System.assertEquals(1, dash.rows.size(), 'dashboard rows size');
        System.assertEquals(160000, dash.totalBoundPremium, 'dashboard totalBoundPremium');
        System.assertEquals(31, dash.daysInMonth, 'dashboard daysInMonth');
    }
}
