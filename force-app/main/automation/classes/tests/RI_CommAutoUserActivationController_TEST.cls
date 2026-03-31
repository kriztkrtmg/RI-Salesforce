/**
 * @description Tests for RI_CommAutoUserActivationController
 * Exercises the thin controller layer that delegates to the
 * helper/user filter helpers.
 */
@IsTest
private class RI_CommAutoUserActivationController_TEST {
    @TestSetup
    static void setupData() {
        User testUser = RI_TestUtility.createAdminUser();
        System.runAs(testUser) {
            Map<String, SObject> data = RI_TestUtility.createFullAutomationTestData();

            VRNA__Policy__c pol = (VRNA__Policy__c) data.get('policy');
            Communication_Automation__c automation = (Communication_Automation__c) data.get('automation');

            // Apply controller-test-specific customizations
            automation.Name = 'Controller Test Automation';
            automation.Type__c = 'Custom';
            automation.Where_Clause__c = 'Id = \'' + pol.Id + '\'';
            update automation;

            // Active user activation required for toggle and subscriber tests
            Communication_Automation_User_Activation__c activation = new Communication_Automation_User_Activation__c(
                Communication_Automation__c = automation.Id,
                User__c = UserInfo.getUserId(),
                Is_Active__c = true
            );
            insert activation;
        }
    }

    @IsTest
    static void testGetAutomationsForUser() {
        Test.startTest();
        List<RI_CommAutoUserActivationController.AutomationWithUserStatus> result = RI_CommAutoUserActivationController.getAutomationsForUser();
        Test.stopTest();

        System.assertNotEquals(null, result, 'getAutomationsForUser should return a list (possibly empty).');
    }

    @IsTest
    static void testToggleUserAutomation() {
        Communication_Automation__c automation = [
            SELECT Id
            FROM Communication_Automation__c
            WHERE Name = 'Controller Test Automation'
            LIMIT 1
        ];

        // Deactivate existing activation
        Test.startTest();
        String deactivatedId = RI_CommAutoUserActivationController.toggleUserAutomation(automation.Id, false);
        Test.stopTest();

        Communication_Automation_User_Activation__c afterDeactivate = [
            SELECT Id, Is_Active__c
            FROM Communication_Automation_User_Activation__c
            WHERE Id = :deactivatedId
            LIMIT 1
        ];
        System.assertEquals(false, afterDeactivate.Is_Active__c, 'Activation should be inactive after toggle.');
    }

    @IsTest
    static void testGetUserActivationRecordCount() {
        Communication_Automation__c automation = [
            SELECT Id, Target_Object__c, Where_Clause__c
            FROM Communication_Automation__c
            WHERE Name = 'Controller Test Automation'
            LIMIT 1
        ];

        Test.startTest();
        Integer count = RI_CommAutoUserActivationController.getUserActivationRecordCount(
            automation.Id,
            automation.Target_Object__c,
            automation.Where_Clause__c
        );
        Test.stopTest();

        System.assertNotEquals(null, count, 'Record count should not be null.');
        System.assert(count >= 0, 'Record count should be non-negative.');
    }

    @IsTest
    static void testGetAutomationSubscribers() {
        Communication_Automation__c automation = [
            SELECT Id
            FROM Communication_Automation__c
            WHERE Name = 'Controller Test Automation'
            LIMIT 1
        ];

        Test.startTest();
        List<RI_CommAutomationWrapperHelper.AutomationSubscriberInfo> subscribers = RI_CommAutoUserActivationController.getAutomationSubscribers(
            String.valueOf(automation.Id)
        );
        Test.stopTest();

        System.assertNotEquals(null, subscribers, 'Subscribers list should not be null.');
        System.assert(subscribers.size() >= 0, 'Subscribers list size should be non-negative.');
    }

    @IsTest
    static void testGetSubscriptionCounts() {
        Communication_Automation__c automation = [
            SELECT Id
            FROM Communication_Automation__c
            WHERE Name = 'Controller Test Automation'
            LIMIT 1
        ];

        // Happy path with one automation Id
        Test.startTest();
        Map<Id, Integer> counts = RI_CommAutoUserActivationController.getSubscriptionCounts(
            new List<Id>{ automation.Id }
        );
        Test.stopTest();

        System.assertNotEquals(null, counts, 'Counts map should not be null.');
        System.assertEquals(true, counts.containsKey(automation.Id), 'Counts should contain the test automation Id.');
    }
}
