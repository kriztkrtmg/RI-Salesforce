/**
 * @description       : Test class for RI_PolicyHelper
 * @author            : Renegade AI
 * @group             : Shared
 * @last modified on  : 03-18-2026
 * @last modified by  : Renegade AI
 **/
@isTest
private class RI_PolicyHelper_TEST {
    // ---------------------------------------------------------------------------
    // Test data setup
    // ---------------------------------------------------------------------------
    @TestSetup
    static void setupTestData() {
        Account acc = RI_TestUtility.createAccount('PolicyHelper Test Account');
        insert acc;

        // Written_PL policy - primary source for winback mapping tests
        VRNA__Policy__c writtenPl = RI_TestUtility.createWrittenPolicy(acc.Id, false);
        writtenPl.VRNA__Policy_Type__c = 'Homeowners';
        writtenPl.VRNA__Expiration_Date__c = Date.today().addDays(30);

        // Remarket_PL policy
        VRNA__Policy__c remarkPl = RI_TestUtility.createPolicy(acc.Id, 'Renewal Prep', false);
        remarkPl.RecordTypeId = RI_TestUtility.POLICY_REMARKET;
        remarkPl.VRNA__Policy_Type__c = 'Homeowners';
        remarkPl.VRNA__Expiration_Date__c = Date.today().addDays(60);

        // Prospective_PL policy
        VRNA__Policy__c prospPl = RI_TestUtility.createPolicy(acc.Id, 'Quoting', false);
        prospPl.VRNA__Policy_Type__c = 'Homeowners';
        prospPl.VRNA__Expiration_Date__c = Date.today().addDays(90);

        insert new List<VRNA__Policy__c>{ writtenPl, remarkPl, prospPl };
    }

    // ---------------------------------------------------------------------------
    // Helper: query a single policy by RecordType DeveloperName
    // ---------------------------------------------------------------------------
    private static VRNA__Policy__c queryPolicyByRecordType(String rtDeveloperName) {
        return [
            SELECT
                Id,
                RecordTypeId,
                RecordType.DeveloperName,
                VRNA__Status__c,
                VRNA__Effective_Date__c,
                VRNA__Expiration_Date__c,
                VRNA__Policy_Type__c,
                VRNA__Account__c,
                VRNA__First_Named_Insured__c,
                VRNA__Agency__c,
                VRNA__Branch__c,
                VRNA__Department__c,
                VRNA__House__c,
                VRNA__Primary_Producer__c,
                VRNA__Account_Manager__c,
                Customer_Service_Representative__c,
                VRNA__Policy_Issuing_State_picklist__c,
                Risk_Address__Street__s,
                Risk_Address__City__s,
                Risk_Address__StateCode__s,
                Risk_Address__PostalCode__s,
                Risk_Address__CountryCode__s,
                VRNA__Next_X_Date__c,
                NB_Policy_Follow_Up_Date__c,
                NB_Policy_Follow_Up_Reason__c,
                Policy_Identifier_Tag__c,
                VRNA__Prior_Expired_Policy__c
            FROM VRNA__Policy__c
            WHERE RecordType.DeveloperName = :rtDeveloperName
            LIMIT 1
        ];
    }

    // ---------------------------------------------------------------------------
    // Clone from Written_PL -> Prospective_PL
    // ---------------------------------------------------------------------------
    @isTest
    static void testGetPolicyClonedForWinbackFromWrittenPL() {
        VRNA__Policy__c source = queryPolicyByRecordType('Written_PL');

        Test.startTest();
        VRNA__Policy__c cloned = RI_PolicyHelper.getPolicyClonedForWinback(source, null);
        Test.stopTest();

        System.assertEquals(
            RI_PolicyHelper.PL_TO_RTID.get(RI_PolicyHelper.PROSPECTIVE_PL),
            cloned.RecordTypeId,
            'Written_PL source should map to Prospective_PL record type'
        );
    }

    // ---------------------------------------------------------------------------
    // Clone from Remarket_PL -> Prospective_PL
    // ---------------------------------------------------------------------------
    @isTest
    static void testGetPolicyClonedForWinbackFromRemarketPL() {
        VRNA__Policy__c source = queryPolicyByRecordType('Remarket_PL');

        Test.startTest();
        VRNA__Policy__c cloned = RI_PolicyHelper.getPolicyClonedForWinback(source, null);
        Test.stopTest();

        System.assertEquals(
            RI_PolicyHelper.PL_TO_RTID.get(RI_PolicyHelper.PROSPECTIVE_PL),
            cloned.RecordTypeId,
            'Remarket_PL source should map to Prospective_PL record type'
        );
    }

    // ---------------------------------------------------------------------------
    // Clone from Prospective_PL -> Prospective_PL (no change)
    // ---------------------------------------------------------------------------
    @isTest
    static void testGetPolicyClonedForWinbackFromProspective() {
        VRNA__Policy__c source = queryPolicyByRecordType('Prospective_PL');

        Test.startTest();
        VRNA__Policy__c cloned = RI_PolicyHelper.getPolicyClonedForWinback(source, null);
        Test.stopTest();

        System.assertEquals(
            RI_PolicyHelper.PL_TO_RTID.get(RI_PolicyHelper.PROSPECTIVE_PL),
            cloned.RecordTypeId,
            'Prospective_PL source should remain Prospective_PL'
        );
    }

    // ---------------------------------------------------------------------------
    // nextXDate provided -> VRNA__Next_X_Date__c and NB_Policy_Follow_Up_Date__c set
    // ---------------------------------------------------------------------------
    @isTest
    static void testGetPolicyClonedForWinbackWithNextXDate() {
        VRNA__Policy__c source = queryPolicyByRecordType('Written_PL');
        String nextXDate = String.valueOf(Date.today().addDays(180));

        Test.startTest();
        VRNA__Policy__c cloned = RI_PolicyHelper.getPolicyClonedForWinback(source, nextXDate);
        Test.stopTest();

        System.assertEquals(
            Date.valueOf(nextXDate),
            cloned.VRNA__Next_X_Date__c,
            'VRNA__Next_X_Date__c should be set from nextXDate parameter'
        );
        System.assertEquals(
            Date.valueOf(nextXDate),
            cloned.NB_Policy_Follow_Up_Date__c,
            'NB_Policy_Follow_Up_Date__c should be set from nextXDate parameter'
        );
    }

    // ---------------------------------------------------------------------------
    // null nextXDate -> date fields remain null
    // ---------------------------------------------------------------------------
    @isTest
    static void testGetPolicyClonedForWinbackWithoutNextXDate() {
        VRNA__Policy__c source = queryPolicyByRecordType('Written_PL');

        Test.startTest();
        VRNA__Policy__c cloned = RI_PolicyHelper.getPolicyClonedForWinback(source, null);
        Test.stopTest();

        System.assertEquals(
            null,
            cloned.VRNA__Next_X_Date__c,
            'VRNA__Next_X_Date__c should be null when nextXDate is null'
        );
        System.assertEquals(
            null,
            cloned.NB_Policy_Follow_Up_Date__c,
            'NB_Policy_Follow_Up_Date__c should be null when nextXDate is null'
        );
    }

    // ---------------------------------------------------------------------------
    // Verify all key fields on the cloned winback policy
    // ---------------------------------------------------------------------------
    @isTest
    static void testGetPolicyClonedForWinbackFieldValues() {
        VRNA__Policy__c source = queryPolicyByRecordType('Written_PL');
        String nextXDate = String.valueOf(Date.today().addDays(365));

        Test.startTest();
        VRNA__Policy__c cloned = RI_PolicyHelper.getPolicyClonedForWinback(source, nextXDate);
        Test.stopTest();

        System.assertEquals('Winback', cloned.Policy_Identifier_Tag__c, 'Policy_Identifier_Tag__c should be Winback');
        System.assertEquals(
            'Win-Back Follow-Up',
            cloned.NB_Policy_Follow_Up_Reason__c,
            'NB_Policy_Follow_Up_Reason__c should be Win-Back Follow-Up'
        );
        System.assertEquals('Pre-Qualification', cloned.VRNA__Status__c, 'VRNA__Status__c should be Pre-Qualification');

        // Effective date should be set to source expiration date
        System.assertEquals(
            source.VRNA__Expiration_Date__c,
            cloned.VRNA__Effective_Date__c,
            'VRNA__Effective_Date__c on the clone should equal source VRNA__Expiration_Date__c'
        );

        // Expiration date must be nulled out
        System.assertEquals(
            null,
            cloned.VRNA__Expiration_Date__c,
            'VRNA__Expiration_Date__c should be null on winback clone'
        );

        // Copied fields
        System.assertEquals(source.VRNA__Policy_Type__c, cloned.VRNA__Policy_Type__c, 'Policy Type should be copied');
        System.assertEquals(source.VRNA__Account__c, cloned.VRNA__Account__c, 'Account should be copied');
        System.assertEquals(
            source.VRNA__First_Named_Insured__c,
            cloned.VRNA__First_Named_Insured__c,
            'First Named Insured should be copied'
        );
        System.assertEquals(source.VRNA__Agency__c, cloned.VRNA__Agency__c, 'Agency should be copied');
        System.assertEquals(source.VRNA__Branch__c, cloned.VRNA__Branch__c, 'Branch should be copied');
        System.assertEquals(source.VRNA__Department__c, cloned.VRNA__Department__c, 'Department should be copied');
        System.assertEquals(
            source.VRNA__Primary_Producer__c,
            cloned.VRNA__Primary_Producer__c,
            'Primary Producer should be copied'
        );

        // Fields that should not carry over (null by construction)
        System.assertEquals(null, cloned.VRNA__Prior_Expired_Policy__c, 'VRNA__Prior_Expired_Policy__c should be null');
        System.assertEquals(null, cloned.VRNA__Issuing_Carrier__c, 'VRNA__Issuing_Carrier__c should be null');
        System.assertEquals(null, cloned.VRNA__Billing_Company__c, 'VRNA__Billing_Company__c should be null');
        System.assertEquals(null, cloned.Policy_Term__c, 'Policy_Term__c should be null');
    }

    // ---------------------------------------------------------------------------
    // SOURCE_TO_PROSPECTIVE_RT_MAP contains entries for Written, Remarket, Prospective types
    // ---------------------------------------------------------------------------
    @isTest
    static void testSourceToProspectiveRtMap() {
        Map<String, Id> rtMap = RI_PolicyHelper.SOURCE_TO_PROSPECTIVE_RT_MAP;

        System.assertNotEquals(null, rtMap, 'SOURCE_TO_PROSPECTIVE_RT_MAP should not be null');
        System.assert(rtMap.size() > 0, 'SOURCE_TO_PROSPECTIVE_RT_MAP should have entries');

        // Written types
        System.assert(rtMap.containsKey(RI_PolicyHelper.WRITTEN_PL), 'Map should contain Written_PL');
        System.assert(rtMap.containsKey(RI_PolicyHelper.WRITTEN_COMMERCIAL), 'Map should contain Written_P_and_C');
        System.assert(rtMap.containsKey(RI_PolicyHelper.WRITTEN_BENIFITS), 'Map should contain Written_Benefits');

        // Remarket types
        System.assert(rtMap.containsKey(RI_PolicyHelper.REMARKET_PL), 'Map should contain Remarket_PL');
        System.assert(rtMap.containsKey(RI_PolicyHelper.REMARKET_COMMERCIAL), 'Map should contain Remarket_P_C');
        System.assert(
            rtMap.containsKey(RI_PolicyHelper.REMARKET_BENEFITS),
            'Map should contain Remarket_Basic_Benefits'
        );

        // Prospective types
        System.assert(rtMap.containsKey(RI_PolicyHelper.PROSPECTIVE_PL), 'Map should contain Prospective_PL');
        System.assert(rtMap.containsKey(RI_PolicyHelper.PROSPECTIVE_COMMERCIAL), 'Map should contain Prospective_P_C');
        System.assert(
            rtMap.containsKey(RI_PolicyHelper.PROSPECTIVE_BENEFITS),
            'Map should contain Prospective_Basic_Benefits'
        );

        // All values should be non-null IDs
        for (String key : rtMap.keySet()) {
            System.assertNotEquals(null, rtMap.get(key), 'Mapped prospective RT ID should not be null for key: ' + key);
        }
    }
}
