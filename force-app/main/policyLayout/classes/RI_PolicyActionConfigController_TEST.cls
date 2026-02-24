/**
 * @description Test class for RI_PolicyActionConfigController.
 *              Uses a single Prospective PL / Quoting / Homeowners policy to test
 *              dynamic More Actions config retrieval, policy type filtering,
 *              and custom permission filtering.
 * @author Renegade Insurance
 * @group Policy Layout
 */
@isTest
private class RI_PolicyActionConfigController_TEST {
    @testSetup
    static void setup() {
        User adminUser = RI_TestUtility.createAdminUser();

        // Assign RNG_Change_Record_Type permission so Config 3 passes permission check
        Id permSetId = [SELECT Id FROM PermissionSet WHERE Name = 'RNG_Change_Record_Type_Permission_Set' LIMIT 1].Id;
        insert new PermissionSetAssignment(AssigneeId = adminUser.Id, PermissionSetId = permSetId);

        System.runAs(adminUser) {
            Account testAccount = RI_TestUtility.createAccount('Test Policy Action Account');
            insert testAccount;

            // Single Prospective PL policy - Quoting status, Homeowners type
            VRNA__Policy__c policy = RI_TestUtility.createPolicy(testAccount.Id, 'Quoting', false);
            policy.VRNA__Policy_Type__c = 'Homeowners';
            insert policy;
        }
    }

    /**
     * @description Verifies null request returns an empty list
     */
    @isTest
    static void testNullRequest() {
        List<RI_PolicyActionConfigController.PolicyActionWrapper> results;
        Test.startTest();
        results = RI_PolicyActionConfigController.getActionsForPolicy(null);
        Test.stopTest();

        Assert.areEqual(0, results.size(), 'Null request should return empty list');
    }

    /**
     * @description Verifies request with blank recordType returns an empty list
     */
    @isTest
    static void testBlankRecordType() {
        RI_PolicyActionConfigController.PolicyActionRequest request = new RI_PolicyActionConfigController.PolicyActionRequest();
        request.recordType = '';
        request.status = 'Quoting';
        request.policyType = 'Homeowners';

        List<RI_PolicyActionConfigController.PolicyActionWrapper> results;
        Test.startTest();
        results = RI_PolicyActionConfigController.getActionsForPolicy(request);
        Test.stopTest();

        Assert.areEqual(0, results.size(), 'Blank recordType should return empty list');
    }

    /**
     * @description Verifies request with blank status returns an empty list
     */
    @isTest
    static void testBlankStatus() {
        RI_PolicyActionConfigController.PolicyActionRequest request = new RI_PolicyActionConfigController.PolicyActionRequest();
        request.recordType = 'Prospective_PL';
        request.status = '';
        request.policyType = 'Homeowners';

        List<RI_PolicyActionConfigController.PolicyActionWrapper> results;
        Test.startTest();
        results = RI_PolicyActionConfigController.getActionsForPolicy(request);
        Test.stopTest();

        Assert.areEqual(0, results.size(), 'Blank status should return empty list');
    }

    /**
     * @description Verifies valid request with matching policy type.
     *              Mock configs return 3 records:
     *                1. Start Quoting        → no policy type, no permission  → PASS
     *                2. Send Intake Form      → Homeowners (matches)          → PASS
     *                3. Change Record Type    → requires RNG_Change_Record_Type → PASS (assigned in setup)
     *              All 3 configs qualify. Result: 3 actions returned, sorted by Sort_Order__c.
     */
    @isTest
    static void testValidRequestMatchingPolicyType() {
        User adminUser = [SELECT Id FROM User WHERE Username = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            RI_PolicyActionConfigController.PolicyActionRequest request = new RI_PolicyActionConfigController.PolicyActionRequest();
            request.recordType = 'Prospective_PL';
            request.status = 'Quoting';
            request.policyType = 'Homeowners';

            List<RI_PolicyActionConfigController.PolicyActionWrapper> results;
            Test.startTest();
            results = RI_PolicyActionConfigController.getActionsForPolicy(request);
            Test.stopTest();

            // All 3 configs pass - admin user has the required permission
            Assert.areEqual(3, results.size(), 'Should return all 3 actions for admin with permission');

            // Verify sort order, action names, and primary/secondary flags
            Assert.areEqual('Start Quoting', results[0].actionName, 'First action should be Start Quoting');
            Assert.areEqual(
                'handleStartQuoting',
                results[0].handlerMethod,
                'First handler should be handleStartQuoting'
            );
            Assert.areEqual(1, results[0].sortOrder, 'First action sort order should be 1');
            Assert.areEqual(true, results[0].isPrimary, 'Start Quoting should be primary');
            Assert.areEqual(false, results[0].isSecondary, 'Start Quoting should not be secondary');

            Assert.areEqual('Send Intake Form', results[1].actionName, 'Second action should be Send Intake Form');
            Assert.areEqual(
                'handleSendIntakeForm',
                results[1].handlerMethod,
                'Second handler should be handleSendIntakeForm'
            );
            Assert.areEqual(2, results[1].sortOrder, 'Second action sort order should be 2');
            Assert.areEqual(false, results[1].isPrimary, 'Send Intake Form should not be primary');
            Assert.areEqual(true, results[1].isSecondary, 'Send Intake Form should be secondary');

            Assert.areEqual('Change Record Type', results[2].actionName, 'Third action should be Change Record Type');
            Assert.areEqual(
                'handleChangeRecordType',
                results[2].handlerMethod,
                'Third handler should be handleChangeRecordType'
            );
            Assert.areEqual(3, results[2].sortOrder, 'Third action sort order should be 3');
            Assert.areEqual(false, results[2].isPrimary, 'Change Record Type should not be primary');
            Assert.areEqual(false, results[2].isSecondary, 'Change Record Type should not be secondary');
        }
    }

    /**
     * @description Verifies policy type mismatch filters out type-specific actions.
     *              Using policyType = 'Personal Auto' against mock configs where
     *              Config 2 requires 'Homeowners' → filtered out.
     *              Config 1 and Config 3 pass (no policy type filter).
     *              Result: 2 actions (Start Quoting + Change Record Type).
     */
    @isTest
    static void testPolicyTypeMismatch() {
        User adminUser = [SELECT Id FROM User WHERE Username = 'unitTestUser@renegadeinsurance.com' LIMIT 1];
        System.runAs(adminUser) {
            RI_PolicyActionConfigController.PolicyActionRequest request = new RI_PolicyActionConfigController.PolicyActionRequest();
            request.recordType = 'Prospective_PL';
            request.status = 'Quoting';
            request.policyType = 'Personal Auto';

            List<RI_PolicyActionConfigController.PolicyActionWrapper> results;
            Test.startTest();
            results = RI_PolicyActionConfigController.getActionsForPolicy(request);
            Test.stopTest();

            // Config 1 passes (no policy type); Config 2 filtered (Homeowners != Personal Auto); Config 3 passes (has permission)
            Assert.areEqual(2, results.size(), 'Should return 2 actions when policy type does not match');
            Assert.areEqual('Start Quoting', results[0].actionName, 'First universal action should remain');
            Assert.areEqual(
                'Change Record Type',
                results[1].actionName,
                'Permission-gated universal action should remain'
            );
        }
    }

    /**
     * @description Verifies non-matching recordType/status returns empty list.
     *              Mock only returns configs for Prospective_PL + Quoting.
     */
    @isTest
    static void testNoMatchingConfigs() {
        RI_PolicyActionConfigController.PolicyActionRequest request = new RI_PolicyActionConfigController.PolicyActionRequest();
        request.recordType = 'Written_PL';
        request.status = 'New';
        request.policyType = 'Homeowners';

        List<RI_PolicyActionConfigController.PolicyActionWrapper> results;
        Test.startTest();
        results = RI_PolicyActionConfigController.getActionsForPolicy(request);
        Test.stopTest();

        Assert.areEqual(0, results.size(), 'Non-matching recordType/status should return empty list');
    }
}
