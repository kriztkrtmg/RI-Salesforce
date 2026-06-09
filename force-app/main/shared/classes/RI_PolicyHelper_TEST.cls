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
                VRNA__Package_Type__c,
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

        System.assertEquals(
            null,
            cloned.VRNA__Effective_Date__c,
            'Winback prospect clone should not carry an effective date'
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

    // ---------------------------------------------------------------------------
    // Winback: Package Parent source keeps Package Parent package type
    // ---------------------------------------------------------------------------
    @isTest
    static void testGetPolicyClonedForWinbackPackageParent() {
        VRNA__Policy__c source = queryPolicyByRecordType('Written_PL');
        source.VRNA__Package_Type__c = 'Package Parent';

        Test.startTest();
        VRNA__Policy__c cloned = RI_PolicyHelper.getPolicyClonedForWinback(source, null);
        Test.stopTest();

        System.assertEquals(
            'Package Parent',
            cloned.VRNA__Package_Type__c,
            'Package Parent source should keep Package Parent package type'
        );
        System.assertEquals(null, cloned.VRNA__LOBs_Parent_Policy__c, 'No LOBs parent should be set without lobs id');
    }

    // ---------------------------------------------------------------------------
    // Winback: passing a lobsParentWinbackId links clone as a Package LOB child
    // ---------------------------------------------------------------------------
    @isTest
    static void testGetPolicyClonedForWinbackWithLobsParent() {
        VRNA__Policy__c source = queryPolicyByRecordType('Written_PL');
        source.VRNA__Package_Type__c = 'Package Parent';
        Id lobsParentId = RI_TestUtility.getFakeId(VRNA__Policy__c.SObjectType);

        Test.startTest();
        VRNA__Policy__c cloned = RI_PolicyHelper.getPolicyClonedForWinback(source, null, lobsParentId);
        Test.stopTest();

        System.assertEquals(
            lobsParentId,
            cloned.VRNA__LOBs_Parent_Policy__c,
            'LOBs parent should be set to the supplied winback parent id'
        );
        System.assertEquals(
            'Package LOB',
            cloned.VRNA__Package_Type__c,
            'A clone under a LOBs parent should be a Package LOB regardless of source package type'
        );
    }

    // ---------------------------------------------------------------------------
    // Winback: House policy does not copy producer / account manager
    // ---------------------------------------------------------------------------
    @isTest
    static void testGetPolicyClonedForWinbackHousePolicy() {
        VRNA__Policy__c source = queryPolicyByRecordType('Written_PL');
        source.VRNA__House__c = true;
        // populate in-memory values the House branch must NOT carry over
        source.VRNA__Primary_Producer__c = UserInfo.getUserId();
        source.VRNA__Account_Manager__c = UserInfo.getUserId();

        Test.startTest();
        VRNA__Policy__c cloned = RI_PolicyHelper.getPolicyClonedForWinback(source, null);
        Test.stopTest();

        System.assertEquals(true, cloned.VRNA__House__c, 'House flag should be carried over as true');
        System.assertEquals(
            null,
            cloned.VRNA__Primary_Producer__c,
            'House policy clone should not copy the primary producer'
        );
        System.assertEquals(
            null,
            cloned.VRNA__Account_Manager__c,
            'House policy clone should not copy the account manager'
        );
    }

    // ---------------------------------------------------------------------------
    // Remarket clone: record type mapping, date adjustment, name build and copied fields
    // ---------------------------------------------------------------------------
    @isTest
    static void testGetPolicyClonedForRemarket() {
        // Build an in-memory Written_PL source with deterministic dates so the
        // expiration-adjustment increment branch (exp.day() > eff.day()) is exercised.
        VRNA__Policy__c source = new VRNA__Policy__c(
            Id = RI_TestUtility.getFakeId(VRNA__Policy__c.SObjectType),
            RecordTypeId = RI_PolicyHelper.PL_TO_RTID.get(RI_PolicyHelper.WRITTEN_PL),
            VRNA__First_Named_Insured__c = 'John Smith',
            VRNA__Policy_Type__c = 'Homeowners',
            VRNA__Effective_Date__c = Date.newInstance(2025, 1, 1),
            VRNA__Expiration_Date__c = Date.newInstance(2025, 12, 15),
            VRNA__Policy_Issuing_State_picklist__c = 'GA',
            VRNA__Department__c = 'Personal',
            VRNA__Package_Type__c = 'Mono-line',
            VRNA__Billing_Company__c = RI_TestUtility.getFakeId(Account.SObjectType),
            OwnerId = UserInfo.getUserId()
        );

        Test.startTest();
        VRNA__Policy__c cloned = RI_PolicyHelper.getPolicyClonedForRemarket(source);
        Test.stopTest();

        System.assertEquals(
            RI_PolicyHelper.PL_TO_RTID.get(RI_PolicyHelper.REMARKET_PL),
            cloned.RecordTypeId,
            'Written_PL should map to Remarket_PL record type'
        );
        System.assertEquals(
            source.VRNA__Expiration_Date__c,
            cloned.VRNA__Effective_Date__c,
            'Clone effective date should equal the original expiration date'
        );
        // monthsBetween(Jan 1, Dec 15) = 11, +1 because day 15 > day 1 => addMonths(12)
        System.assertEquals(
            Date.newInstance(2025, 12, 15).addMonths(12),
            cloned.VRNA__Expiration_Date__c,
            'Cloned expiration date should be adjusted forward by the policy term'
        );
        System.assertEquals('Renewal Prep', cloned.VRNA__Status__c, 'Remarket clone status should be Renewal Prep');
        System.assertEquals('Renewal', cloned.VRNA__Agency_Business_Type__c, 'Agency business type should be Renewal');
        System.assertEquals(
            'Renewal',
            cloned.VRNA__Carrier_Business_Type__c,
            'Carrier business type should be Renewal'
        );
        System.assertEquals(
            source.Id,
            cloned.VRNA__Prior_Expired_Policy__c,
            'Prior expired policy should point back to source'
        );
        System.assertEquals(
            null,
            cloned.VRNA__Prior_Policy_Expiration_Date__c,
            'Prior policy expiration date should be cleared'
        );
        System.assertEquals(null, cloned.Lookup_Source__c, 'Lookup source should be cleared');
        System.assertEquals(source.OwnerId, cloned.OwnerId, 'Owner should be copied from source');
        System.assertEquals(
            source.VRNA__Package_Type__c,
            cloned.VRNA__Package_Type__c,
            'Package type should be copied'
        );
        System.assertNotEquals(null, cloned.Name, 'Cloned policy name should be built');
        System.assert(cloned.Name.startsWith('John Smith'), 'Name should start with the first named insured');
        System.assert(cloned.Name.length() <= 80, 'Name must not exceed 80 characters');
    }

    // ---------------------------------------------------------------------------
    // Remarket clone: very long first named insured is truncated to <= 80 chars
    // ---------------------------------------------------------------------------
    @isTest
    static void testGetPolicyClonedForRemarketLongName() {
        VRNA__Policy__c source = new VRNA__Policy__c(
            Id = RI_TestUtility.getFakeId(VRNA__Policy__c.SObjectType),
            RecordTypeId = RI_PolicyHelper.PL_TO_RTID.get(RI_PolicyHelper.WRITTEN_PL),
            VRNA__First_Named_Insured__c = 'A'.repeat(120),
            VRNA__Policy_Type__c = 'Homeowners',
            VRNA__Effective_Date__c = Date.newInstance(2025, 1, 10),
            VRNA__Expiration_Date__c = Date.newInstance(2026, 1, 10),
            OwnerId = UserInfo.getUserId()
        );

        Test.startTest();
        VRNA__Policy__c cloned = RI_PolicyHelper.getPolicyClonedForRemarket(source);
        Test.stopTest();

        System.assert(cloned.Name.length() <= 80, 'Name should be trimmed to 80 characters for a long insured name');
    }

    // ---------------------------------------------------------------------------
    // Remarket clone: null original dates skip the name/expiration adjustment block
    // ---------------------------------------------------------------------------
    @isTest
    static void testGetPolicyClonedForRemarketNullDates() {
        VRNA__Policy__c source = new VRNA__Policy__c(
            Id = RI_TestUtility.getFakeId(VRNA__Policy__c.SObjectType),
            RecordTypeId = RI_PolicyHelper.PL_TO_RTID.get(RI_PolicyHelper.WRITTEN_PL),
            VRNA__Policy_Type__c = 'Homeowners',
            VRNA__Effective_Date__c = null,
            VRNA__Expiration_Date__c = null,
            OwnerId = UserInfo.getUserId()
        );

        Test.startTest();
        VRNA__Policy__c cloned = RI_PolicyHelper.getPolicyClonedForRemarket(source);
        Test.stopTest();

        System.assertEquals(
            RI_PolicyHelper.PL_TO_RTID.get(RI_PolicyHelper.REMARKET_PL),
            cloned.RecordTypeId,
            'Record type should still map even without dates'
        );
        System.assertEquals(
            null,
            cloned.VRNA__Expiration_Date__c,
            'Expiration date should remain null when source dates are null'
        );
    }

    // ---------------------------------------------------------------------------
    // Business classification by Id: null, not found, New Business, Rewrite, Renewal
    // ---------------------------------------------------------------------------
    @isTest
    static void testGetBusinessClassificationById() {
        Account carrierA = RI_TestUtility.createCarrierAccount('Carrier A');
        Account carrierB = RI_TestUtility.createCarrierAccount('Carrier B');
        insert new List<Account>{ carrierA, carrierB };

        Account acc = [SELECT Id FROM Account WHERE Name = 'PolicyHelper Test Account' LIMIT 1];

        // Distinct prior policies per child: the Policy after-insert trigger throws a
        // duplicate-id error if two records in the same batch share one prior.
        VRNA__Policy__c priorForRewrite = RI_TestUtility.createWrittenPolicy(acc.Id, false);
        priorForRewrite.VRNA__Issuing_Carrier__c = carrierB.Id;
        VRNA__Policy__c priorForRenewal = RI_TestUtility.createWrittenPolicy(acc.Id, false);
        priorForRenewal.VRNA__Issuing_Carrier__c = carrierB.Id;
        insert new List<VRNA__Policy__c>{ priorForRewrite, priorForRenewal };

        VRNA__Policy__c newBusiness = RI_TestUtility.createWrittenPolicy(acc.Id, false);
        VRNA__Policy__c rewrite = RI_TestUtility.createWrittenPolicy(acc.Id, false);
        rewrite.VRNA__Prior_Expired_Policy__c = priorForRewrite.Id;
        rewrite.VRNA__Issuing_Carrier__c = carrierA.Id; // changed carrier -> Rewrite
        VRNA__Policy__c renewal = RI_TestUtility.createWrittenPolicy(acc.Id, false);
        renewal.VRNA__Prior_Expired_Policy__c = priorForRenewal.Id;
        renewal.VRNA__Issuing_Carrier__c = carrierB.Id; // same carrier -> Renewal
        insert new List<VRNA__Policy__c>{ newBusiness, rewrite, renewal };

        Test.startTest();
        String nbResult = RI_PolicyHelper.getBusinessClassification(newBusiness.Id);
        String rewriteResult = RI_PolicyHelper.getBusinessClassification(rewrite.Id);
        String renewalResult = RI_PolicyHelper.getBusinessClassification(renewal.Id);
        String nullResult = RI_PolicyHelper.getBusinessClassification((Id) null);
        String notFoundResult = RI_PolicyHelper.getBusinessClassification(
            RI_TestUtility.getFakeId(VRNA__Policy__c.SObjectType)
        );
        Test.stopTest();

        System.assertEquals(
            RI_PolicyHelper.BUSINESS_CLASS_NEW_BUSINESS,
            nbResult,
            'No prior policy should be New Business'
        );
        System.assertEquals(
            RI_PolicyHelper.BUSINESS_CLASS_REWRITE,
            rewriteResult,
            'Prior + changed carrier should be Rewrite'
        );
        System.assertEquals(
            RI_PolicyHelper.BUSINESS_CLASS_RENEWAL,
            renewalResult,
            'Prior + same carrier should be Renewal'
        );
        System.assertEquals(null, nullResult, 'Null id should classify as null');
        System.assertEquals(null, notFoundResult, 'Unknown id should classify as null');
    }

    // ---------------------------------------------------------------------------
    // Business classification from an in-memory policy record (overload)
    // ---------------------------------------------------------------------------
    @isTest
    static void testGetBusinessClassificationByRecord() {
        Id carrierA = RI_TestUtility.getFakeId(Account.SObjectType);
        Id carrierB = RI_TestUtility.getFakeId(Account.SObjectType);
        Id priorId = RI_TestUtility.getFakeId(VRNA__Policy__c.SObjectType);

        VRNA__Policy__c newBusiness = new VRNA__Policy__c();

        VRNA__Policy__c rewrite = new VRNA__Policy__c(
            VRNA__Prior_Expired_Policy__c = priorId,
            VRNA__Issuing_Carrier__c = carrierA,
            VRNA__Prior_Expired_Policy__r = new VRNA__Policy__c(Id = priorId, VRNA__Issuing_Carrier__c = carrierB)
        );

        VRNA__Policy__c renewal = new VRNA__Policy__c(
            VRNA__Prior_Expired_Policy__c = priorId,
            VRNA__Issuing_Carrier__c = carrierB,
            VRNA__Prior_Expired_Policy__r = new VRNA__Policy__c(Id = priorId, VRNA__Issuing_Carrier__c = carrierB)
        );

        // prior set but the prior relationship not loaded -> prior carrier resolves null -> Renewal
        VRNA__Policy__c renewalNoPriorRel = new VRNA__Policy__c(VRNA__Prior_Expired_Policy__c = priorId);

        Test.startTest();
        System.assertEquals(
            RI_PolicyHelper.BUSINESS_CLASS_NEW_BUSINESS,
            RI_PolicyHelper.getBusinessClassification(newBusiness),
            'No prior -> New Business'
        );
        System.assertEquals(
            RI_PolicyHelper.BUSINESS_CLASS_REWRITE,
            RI_PolicyHelper.getBusinessClassification(rewrite),
            'Prior + changed carrier -> Rewrite'
        );
        System.assertEquals(
            RI_PolicyHelper.BUSINESS_CLASS_RENEWAL,
            RI_PolicyHelper.getBusinessClassification(renewal),
            'Prior + same carrier -> Renewal'
        );
        System.assertEquals(
            RI_PolicyHelper.BUSINESS_CLASS_RENEWAL,
            RI_PolicyHelper.getBusinessClassification(renewalNoPriorRel),
            'Prior with no carrier on current -> Renewal'
        );
        System.assertEquals(
            null,
            RI_PolicyHelper.getBusinessClassification((VRNA__Policy__c) null),
            'Null record -> null'
        );
        Test.stopTest();
    }

    // ---------------------------------------------------------------------------
    // Business classification from prior id + current carrier (overload)
    // ---------------------------------------------------------------------------
    @isTest
    static void testGetBusinessClassificationByPriorAndCarrier() {
        Account carrierA = RI_TestUtility.createCarrierAccount('Carrier A');
        Account carrierB = RI_TestUtility.createCarrierAccount('Carrier B');
        insert new List<Account>{ carrierA, carrierB };

        Account acc = [SELECT Id FROM Account WHERE Name = 'PolicyHelper Test Account' LIMIT 1];
        VRNA__Policy__c prior = RI_TestUtility.createWrittenPolicy(acc.Id, false);
        prior.VRNA__Issuing_Carrier__c = carrierB.Id;
        insert prior;

        Test.startTest();
        System.assertEquals(
            RI_PolicyHelper.BUSINESS_CLASS_NEW_BUSINESS,
            RI_PolicyHelper.getBusinessClassification((Id) null, carrierA.Id),
            'Null prior -> New Business'
        );
        System.assertEquals(
            RI_PolicyHelper.BUSINESS_CLASS_REWRITE,
            RI_PolicyHelper.getBusinessClassification(prior.Id, carrierA.Id),
            'Prior carrier B vs current A -> Rewrite'
        );
        System.assertEquals(
            RI_PolicyHelper.BUSINESS_CLASS_RENEWAL,
            RI_PolicyHelper.getBusinessClassification(prior.Id, carrierB.Id),
            'Prior carrier B vs current B -> Renewal'
        );
        // prior id that resolves to no record -> prior carrier null, current null -> Renewal
        System.assertEquals(
            RI_PolicyHelper.BUSINESS_CLASS_RENEWAL,
            RI_PolicyHelper.getBusinessClassification(RI_TestUtility.getFakeId(VRNA__Policy__c.SObjectType), (Id) null),
            'Unknown prior + null current carrier -> Renewal'
        );
        Test.stopTest();
    }

    // ---------------------------------------------------------------------------
    // determineEffectiveDate: future date returns its epoch, past date defaults to now
    // ---------------------------------------------------------------------------
    @isTest
    static void testDetermineEffectiveDate() {
        Account acc = [SELECT Id FROM Account WHERE Name = 'PolicyHelper Test Account' LIMIT 1];

        VRNA__Policy__c futurePolicy = RI_TestUtility.createWrittenPolicy(acc.Id, false);
        futurePolicy.VRNA__Effective_Date__c = Date.today().addDays(15);
        futurePolicy.VRNA__Expiration_Date__c = Date.today().addDays(45);
        VRNA__Policy__c pastPolicy = RI_TestUtility.createWrittenPolicy(acc.Id, false);
        pastPolicy.VRNA__Effective_Date__c = Date.today().addDays(-15);
        pastPolicy.VRNA__Expiration_Date__c = Date.today().addDays(15);
        insert new List<VRNA__Policy__c>{ futurePolicy, pastPolicy };

        Quote_Request__c futureQr = RI_TestUtility.createQuoteRequest();
        futureQr.Policy__c = futurePolicy.Id;
        Quote_Request__c pastQr = RI_TestUtility.createQuoteRequest();
        pastQr.Policy__c = pastPolicy.Id;
        insert new List<Quote_Request__c>{ futureQr, pastQr };

        Quote_Request__c futureReq = [
            SELECT Id, Policy__r.VRNA__Effective_Date__c
            FROM Quote_Request__c
            WHERE Id = :futureQr.Id
        ];
        Quote_Request__c pastReq = [
            SELECT Id, Policy__r.VRNA__Effective_Date__c
            FROM Quote_Request__c
            WHERE Id = :pastQr.Id
        ];

        Test.startTest();
        Long futureResult = RI_PolicyHelper.determineEffectiveDate(futureReq);
        Long pastResult = RI_PolicyHelper.determineEffectiveDate(pastReq);
        Test.stopTest();

        // The helper stamps the current time-of-day onto the date, so compare within a
        // tolerance window rather than for exact-millisecond equality.
        Long expectedFuture = RI_Utils.convertDateStringToEpochLong(String.valueOf(Date.today().addDays(15)));
        System.assert(
            Math.abs(futureResult - expectedFuture) < 60000,
            'Future effective date should be returned as (approximately) its own epoch'
        );
        // Past date defaults to "now"; the returned epoch should be far greater than the past date's epoch
        System.assert(
            pastResult > RI_Utils.convertDateStringToEpochLong(String.valueOf(Date.today().addDays(-15))),
            'Past effective date should default to current time'
        );
    }

    // ---------------------------------------------------------------------------
    // checkIfEffectiveDateIsPastThenUpdateToNow: past date is moved to today, future untouched
    // ---------------------------------------------------------------------------
    @isTest
    static void testCheckIfEffectiveDateIsPastThenUpdateToNow() {
        Account acc = [SELECT Id FROM Account WHERE Name = 'PolicyHelper Test Account' LIMIT 1];

        VRNA__Policy__c pastPolicy = RI_TestUtility.createWrittenPolicy(acc.Id, false);
        pastPolicy.VRNA__Effective_Date__c = Date.today().addDays(-20);
        pastPolicy.VRNA__Expiration_Date__c = Date.today().addDays(20);
        VRNA__Policy__c futurePolicy = RI_TestUtility.createWrittenPolicy(acc.Id, false);
        futurePolicy.VRNA__Effective_Date__c = Date.today().addDays(20);
        futurePolicy.VRNA__Expiration_Date__c = Date.today().addDays(40);
        insert new List<VRNA__Policy__c>{ pastPolicy, futurePolicy };

        Test.startTest();
        RI_PolicyHelper.checkIfEffectiveDateIsPastThenUpdateToNow(pastPolicy.Id);
        RI_PolicyHelper.checkIfEffectiveDateIsPastThenUpdateToNow(futurePolicy.Id);
        Test.stopTest();

        VRNA__Policy__c updatedPast = [
            SELECT VRNA__Effective_Date__c
            FROM VRNA__Policy__c
            WHERE Id = :pastPolicy.Id
        ];
        VRNA__Policy__c untouchedFuture = [
            SELECT VRNA__Effective_Date__c
            FROM VRNA__Policy__c
            WHERE Id = :futurePolicy.Id
        ];

        System.assertEquals(
            Date.today(),
            updatedPast.VRNA__Effective_Date__c,
            'Past effective date should be updated to today'
        );
        System.assertEquals(
            Date.today().addDays(20),
            untouchedFuture.VRNA__Effective_Date__c,
            'Future effective date should be left unchanged'
        );
    }
}
