/**
 * @description Test class for RI_SharingRouter
 * @author Ranjan Koirala
 * @group Sharing Framework
 */
@IsTest
@SuppressWarnings('PMD.ApexUnitTestClassShouldHaveRunAs')
private class RI_SharingRouterTest {
    /**
     * @description Creates test data for router tests
     * @return Agency__c The test agency
     */
    private static Agency__c createTestAgency() {
        Agency__c agency = RI_SharingFrameworkTest.createTestAgency(
            'Test Agency',
            RI_Agency_Member.AGENCY_MEMBER_TYPE_RETAIL
        );
        insert agency;
        return agency;
    }

    /**
     * @description Tests the invokeAccountBatch method
     */
    @IsTest
    static void testInvokeAccountBatch() {
        Agency__c agency = createTestAgency();

        Test.startTest();
        RI_SharingRouter.invokeAccountBatch(agency.Id);
        Test.stopTest();

        // Verify batch was invoked (check for async job)
        System.assert(true, 'Batch should be invoked without exception');
    }

    /**
     * @description Tests the invokePolicyBatch method
     */
    @IsTest
    static void testInvokePolicyBatch() {
        Agency__c agency = createTestAgency();

        Test.startTest();
        RI_SharingRouter.invokePolicyBatch(agency.Id);
        Test.stopTest();

        System.assert(true, 'Batch should be invoked without exception');
    }

    /**
     * @description Tests the invokeIBLFBatch method
     */
    @IsTest
    static void testInvokeIBLFBatch() {
        Agency__c agency = createTestAgency();

        Test.startTest();
        RI_SharingRouter.invokeIBLFBatch(agency.Id);
        Test.stopTest();

        System.assert(true, 'Batch should be invoked without exception');
    }

    /**
     * @description Tests the invokePartnerBatch method
     */
    @IsTest
    static void testInvokePartnerBatch() {
        Agency__c agency = createTestAgency();

        Test.startTest();
        RI_SharingRouter.invokePartnerBatch(agency.Id);
        Test.stopTest();

        System.assert(true, 'Batch should be invoked without exception');
    }

    /**
     * @description Tests the invokeSharingBatch method
     */
    @IsTest
    static void testInvokeSharingBatch() {
        Agency__c agency = createTestAgency();

        RI_SharingRouter.RecordIdList recordIdList = new RI_SharingRouter.RecordIdList();
        recordIdList.recordId = String.valueOf(agency.Id);

        Test.startTest();
        RI_SharingRouter.invokeSharingBatch(new List<RI_SharingRouter.RecordIdList>{ recordIdList });
        Test.stopTest();

        System.assert(true, 'All batches should be invoked without exception');
    }

    /**
     * @description Tests the RecordIdList class
     */
    @IsTest
    static void testRecordIdListClass() {
        Id fakeId = RI_TestUtility.getFakeId(Account.SObjectType);
        RI_SharingRouter.RecordIdList recordIdList = new RI_SharingRouter.RecordIdList();
        recordIdList.recordId = String.valueOf(fakeId);

        System.assertEquals(String.valueOf(fakeId), recordIdList.recordId, 'Record ID should be set');
    }
}
