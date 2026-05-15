/**
 * @description       : Test class for RI_PolicyPipelineFilterBuilder
 * @author            : Renegade AI
 * @group             : Policy Pipeline
 * @last modified on  : 03-18-2026
 * @last modified by  : Renegade AI
 **/
@isTest
private class RI_PolicyPipelineFilterBuilder_TEST {
    // ---------------------------------------------------------------------------
    // Helper: build a fresh DTO with default list fields initialised
    // ---------------------------------------------------------------------------
    private static RI_PolicyPipelineExtractorDto emptyDto() {
        return new RI_PolicyPipelineExtractorDto();
    }

    // ---------------------------------------------------------------------------
    // No filters -> empty condition list
    // ---------------------------------------------------------------------------
    @isTest
    static void testBuildFilterConditionsWithNoFilters() {
        RI_PolicyPipelineExtractorDto params = emptyDto();

        Test.startTest();
        List<String> conditions = RI_PolicyPipelineFilterBuilder.buildFilterConditions(params);
        Test.stopTest();

        System.assertEquals(0, conditions.size(), 'No filters should produce an empty conditions list');
    }

    // ---------------------------------------------------------------------------
    // Producer filter -> VRNA__Primary_Producer__c IN (...)
    // ---------------------------------------------------------------------------
    @isTest
    static void testBuildFilterConditionsWithProducerFilter() {
        String producerId = UserInfo.getUserId();
        RI_PolicyPipelineExtractorDto.PrimaryProducerFilter pf = new RI_PolicyPipelineExtractorDto.PrimaryProducerFilter();
        pf.id = producerId;
        pf.name = 'Test Producer';

        RI_PolicyPipelineExtractorDto params = emptyDto();
        params.primaryProducerFilter = new List<RI_PolicyPipelineExtractorDto.PrimaryProducerFilter>{ pf };

        Test.startTest();
        List<String> conditions = RI_PolicyPipelineFilterBuilder.buildFilterConditions(params);
        Test.stopTest();

        System.assertEquals(1, conditions.size(), 'One condition should be built for the producer filter');
        System.assert(
            conditions[0].startsWith('VRNA__Primary_Producer__c IN'),
            'Condition should reference VRNA__Primary_Producer__c: ' + conditions[0]
        );
        System.assert(conditions[0].contains(producerId), 'Condition should contain the producer ID');
    }

    // ---------------------------------------------------------------------------
    // Account Manager filter -> VRNA__Account_Manager__c IN (...)
    // ---------------------------------------------------------------------------
    @isTest
    static void testBuildFilterConditionsWithAccountManagerFilter() {
        String managerId = UserInfo.getUserId();
        RI_PolicyPipelineExtractorDto.AccountManagerFilter mf = new RI_PolicyPipelineExtractorDto.AccountManagerFilter();
        mf.id = managerId;
        mf.name = 'Test Manager';

        RI_PolicyPipelineExtractorDto params = emptyDto();
        params.accountManagerFilter = new List<RI_PolicyPipelineExtractorDto.AccountManagerFilter>{ mf };

        Test.startTest();
        List<String> conditions = RI_PolicyPipelineFilterBuilder.buildFilterConditions(params);
        Test.stopTest();

        System.assertEquals(1, conditions.size(), 'One condition should be built for the account manager filter');
        System.assert(
            conditions[0].startsWith('VRNA__Account_Manager__c IN'),
            'Condition should reference VRNA__Account_Manager__c: ' + conditions[0]
        );
        System.assert(conditions[0].contains(managerId), 'Condition should contain the manager ID');
    }

    // ---------------------------------------------------------------------------
    // House filter = true -> VRNA__House__c = true
    // ---------------------------------------------------------------------------
    @isTest
    static void testBuildFilterConditionsWithHouseFilterTrue() {
        RI_PolicyPipelineExtractorDto params = emptyDto();
        params.houseFilter = true;

        Test.startTest();
        List<String> conditions = RI_PolicyPipelineFilterBuilder.buildFilterConditions(params);
        Test.stopTest();

        System.assertEquals(1, conditions.size(), 'One condition should be built for houseFilter = true');
        System.assertEquals('VRNA__House__c = true', conditions[0], 'Condition should be VRNA__House__c = true');
    }

    // ---------------------------------------------------------------------------
    // House filter = false -> VRNA__House__c = false
    // ---------------------------------------------------------------------------
    @isTest
    static void testBuildFilterConditionsWithHouseFilterFalse() {
        RI_PolicyPipelineExtractorDto params = emptyDto();
        params.houseFilter = false;

        Test.startTest();
        List<String> conditions = RI_PolicyPipelineFilterBuilder.buildFilterConditions(params);
        Test.stopTest();

        System.assertEquals(1, conditions.size(), 'One condition should be built for houseFilter = false');
        System.assertEquals('VRNA__House__c = false', conditions[0], 'Condition should be VRNA__House__c = false');
    }

    // ---------------------------------------------------------------------------
    // House filter = null -> no house condition generated
    // ---------------------------------------------------------------------------
    @isTest
    static void testBuildFilterConditionsWithHouseFilterNull() {
        RI_PolicyPipelineExtractorDto params = emptyDto();
        params.houseFilter = null;

        Test.startTest();
        List<String> conditions = RI_PolicyPipelineFilterBuilder.buildFilterConditions(params);
        Test.stopTest();

        System.assertEquals(0, conditions.size(), 'Null houseFilter should produce no condition');
    }

    // ---------------------------------------------------------------------------
    // Policy Identifier Tag filter -> Policy_Identifier_Tag__c IN (...)
    // ---------------------------------------------------------------------------
    @isTest
    static void testBuildFilterConditionsWithPolicyIdentifierTag() {
        RI_PolicyPipelineExtractorDto params = emptyDto();
        params.policyIdentifierTagFilter = new List<String>{ 'Winback', 'Anchor' };

        Test.startTest();
        List<String> conditions = RI_PolicyPipelineFilterBuilder.buildFilterConditions(params);
        Test.stopTest();

        System.assertEquals(1, conditions.size(), 'One condition should be built for policyIdentifierTagFilter');
        System.assert(
            conditions[0].startsWith('Policy_Identifier_Tag__c IN'),
            'Condition should reference Policy_Identifier_Tag__c: ' + conditions[0]
        );
        System.assert(conditions[0].contains('Winback'), 'Condition should contain Winback');
        System.assert(conditions[0].contains('Anchor'), 'Condition should contain Anchor');
    }

    @isTest
    static void testPolicyIdentifierTagCrossSellIncludesCreationSource() {
        RI_PolicyPipelineExtractorDto params = emptyDto();
        params.policyIdentifierTagFilter = new List<String>{ 'Cross-Sell' };

        Test.startTest();
        List<String> conditions = RI_PolicyPipelineFilterBuilder.buildFilterConditions(params);
        Test.stopTest();

        System.assertEquals(1, conditions.size(), 'One OR-group for CrossSell');
        System.assert(
            conditions[0].contains('Policy_Identifier_Tag__c'),
            'Should reference tag field: ' + conditions[0]
        );
        System.assert(conditions[0].contains('Cross-Sell'), 'Should match Cross-Sell tag: ' + conditions[0]);
        System.assert(
            conditions[0].contains('Creation_Source__c'),
            'Should reference creation source: ' + conditions[0]
        );
        System.assert(
            conditions[0].contains('Cross-sell'),
            'Should match Cross-sell creation source: ' + conditions[0]
        );
    }

    @isTest
    static void testPolicyIdentifierTagCrossSellCombinedWithOtherTags() {
        RI_PolicyPipelineExtractorDto params = emptyDto();
        params.policyIdentifierTagFilter = new List<String>{ 'Cross-Sell', 'Winback' };

        Test.startTest();
        List<String> conditions = RI_PolicyPipelineFilterBuilder.buildFilterConditions(params);
        Test.stopTest();

        System.assertEquals(1, conditions.size(), 'One grouped OR for tag slice + cross-sell slice');
        System.assert(conditions[0].startsWith('('), 'Should wrap OR of slices: ' + conditions[0]);
        System.assert(conditions[0].contains('Winback'), 'Should include Winback tag filter: ' + conditions[0]);
        System.assert(
            conditions[0].contains('Cross-sell'),
            'CrossSell slice should include creation source: ' + conditions[0]
        );
    }

    // ---------------------------------------------------------------------------
    // Branch filter -> VRNA__Branch__c IN (...)
    // ---------------------------------------------------------------------------
    @isTest
    static void testBuildFilterConditionsWithBranchFilter() {
        RI_PolicyPipelineExtractorDto.BranchFilter bf = new RI_PolicyPipelineExtractorDto.BranchFilter();
        bf.value = 'Platform';
        bf.label = 'Platform';

        RI_PolicyPipelineExtractorDto params = emptyDto();
        params.branchFilter = new List<RI_PolicyPipelineExtractorDto.BranchFilter>{ bf };

        Test.startTest();
        List<String> conditions = RI_PolicyPipelineFilterBuilder.buildFilterConditions(params);
        Test.stopTest();

        System.assertEquals(1, conditions.size(), 'One condition should be built for the branch filter');
        System.assert(
            conditions[0].startsWith('VRNA__Branch__c IN'),
            'Condition should reference VRNA__Branch__c: ' + conditions[0]
        );
        System.assert(conditions[0].contains('Platform'), 'Condition should contain the branch value');
    }

    // ---------------------------------------------------------------------------
    // Department filter -> VRNA__Department__c IN (...)
    // ---------------------------------------------------------------------------
    @isTest
    static void testBuildFilterConditionsWithDepartmentFilter() {
        RI_PolicyPipelineExtractorDto.DepartmentFilter df = new RI_PolicyPipelineExtractorDto.DepartmentFilter();
        df.value = 'Personal';
        df.label = 'Personal';

        RI_PolicyPipelineExtractorDto params = emptyDto();
        params.departmentFilter = new List<RI_PolicyPipelineExtractorDto.DepartmentFilter>{ df };

        Test.startTest();
        List<String> conditions = RI_PolicyPipelineFilterBuilder.buildFilterConditions(params);
        Test.stopTest();

        System.assertEquals(1, conditions.size(), 'One condition should be built for the department filter');
        System.assert(
            conditions[0].startsWith('VRNA__Department__c IN'),
            'Condition should reference VRNA__Department__c: ' + conditions[0]
        );
        System.assert(conditions[0].contains('Personal'), 'Condition should contain the department value');
    }

    // ---------------------------------------------------------------------------
    // CSR filter -> Customer_Service_Representative__c IN (...)
    // ---------------------------------------------------------------------------
    @isTest
    static void testBuildFilterConditionsWithCsrFilter() {
        String csrId = UserInfo.getUserId();
        RI_PolicyPipelineExtractorDto.CSRFilter cf = new RI_PolicyPipelineExtractorDto.CSRFilter();
        cf.id = csrId;
        cf.name = 'Test CSR';

        RI_PolicyPipelineExtractorDto params = emptyDto();
        params.csrFilter = new List<RI_PolicyPipelineExtractorDto.CSRFilter>{ cf };

        Test.startTest();
        List<String> conditions = RI_PolicyPipelineFilterBuilder.buildFilterConditions(params);
        Test.stopTest();

        System.assertEquals(1, conditions.size(), 'One condition should be built for the CSR filter');
        System.assert(
            conditions[0].startsWith('Customer_Service_Representative__c IN'),
            'Condition should reference Customer_Service_Representative__c: ' + conditions[0]
        );
        System.assert(conditions[0].contains(csrId), 'Condition should contain the CSR ID');
    }

    // ---------------------------------------------------------------------------
    // LOB filter -> VRNA__Policy_Type__c IN (...)
    // ---------------------------------------------------------------------------
    @isTest
    static void testBuildFilterConditionsWithLobFilter() {
        RI_PolicyPipelineExtractorDto params = emptyDto();
        params.lobFilter = new List<String>{ 'Homeowners', 'Auto' };

        Test.startTest();
        List<String> conditions = RI_PolicyPipelineFilterBuilder.buildFilterConditions(params);
        Test.stopTest();

        System.assertEquals(1, conditions.size(), 'One condition should be built for lobFilter');
        System.assert(
            conditions[0].startsWith('VRNA__Policy_Type__c IN'),
            'Condition should reference VRNA__Policy_Type__c: ' + conditions[0]
        );
        System.assert(conditions[0].contains('Homeowners'), 'Condition should contain Homeowners');
        System.assert(conditions[0].contains('Auto'), 'Condition should contain Auto');
    }

    // ---------------------------------------------------------------------------
    // Agency Business Type filter -> VRNA__Agency_Business_Type__c IN (...)
    // ---------------------------------------------------------------------------
    @isTest
    static void testBuildFilterConditionsWithAgencyBusinessTypeFilter() {
        RI_PolicyPipelineExtractorDto params = emptyDto();
        params.agencyBusinessTypeFilter = new List<String>{ 'New Business', 'Renewal' };

        Test.startTest();
        List<String> conditions = RI_PolicyPipelineFilterBuilder.buildFilterConditions(params);
        Test.stopTest();

        System.assertEquals(1, conditions.size(), 'One condition should be built for agencyBusinessTypeFilter');
        System.assert(
            conditions[0].startsWith('VRNA__Agency_Business_Type__c IN'),
            'Condition should reference VRNA__Agency_Business_Type__c: ' + conditions[0]
        );
        System.assert(conditions[0].contains('New Business'), 'Condition should contain New Business');
        System.assert(conditions[0].contains('Renewal'), 'Condition should contain Renewal');
    }

    // ---------------------------------------------------------------------------
    // Lead Source filter -> VRNA__Account__r.VRNA__Referral_Source__c IN (...)
    // ---------------------------------------------------------------------------
    @isTest
    static void testBuildFilterConditionsWithLeadSourceFilter() {
        RI_PolicyPipelineExtractorDto params = emptyDto();
        params.leadSourceFilter = new List<String>{ 'Referral', 'Social Media' };

        Test.startTest();
        List<String> conditions = RI_PolicyPipelineFilterBuilder.buildFilterConditions(params);
        Test.stopTest();

        System.assertEquals(1, conditions.size(), 'One condition should be built for leadSourceFilter');
        System.assert(
            conditions[0].startsWith('VRNA__Account__r.VRNA__Referral_Source__c IN'),
            'Condition should reference VRNA__Account__r.VRNA__Referral_Source__c: ' + conditions[0]
        );
        System.assert(conditions[0].contains('Referral'), 'Condition should contain Referral');
        System.assert(conditions[0].contains('Social Media'), 'Condition should contain Social Media');
    }

    // ---------------------------------------------------------------------------
    // Referral Partner filter -> VRNA__Account__r.Partner__c IN (...)
    // ---------------------------------------------------------------------------
    @isTest
    static void testBuildFilterConditionsWithReferralPartnerFilter() {
        String partnerId = UserInfo.getUserId(); // any valid Id-format string
        RI_PolicyPipelineExtractorDto.ReferralPartnerFilter rpf = new RI_PolicyPipelineExtractorDto.ReferralPartnerFilter();
        rpf.id = partnerId;
        rpf.name = 'Test Partner';

        RI_PolicyPipelineExtractorDto params = emptyDto();
        params.referralPartnerFilter = new List<RI_PolicyPipelineExtractorDto.ReferralPartnerFilter>{ rpf };

        Test.startTest();
        List<String> conditions = RI_PolicyPipelineFilterBuilder.buildFilterConditions(params);
        Test.stopTest();

        System.assertEquals(1, conditions.size(), 'One condition should be built for referralPartnerFilter');
        System.assert(
            conditions[0].startsWith('VRNA__Account__r.Partner__c IN'),
            'Condition should reference VRNA__Account__r.Partner__c: ' + conditions[0]
        );
        System.assert(conditions[0].contains(partnerId), 'Condition should contain the partner ID');
    }

    // ---------------------------------------------------------------------------
    // All filters present -> one condition per active filter
    // ---------------------------------------------------------------------------
    @isTest
    static void testBuildFilterConditionsWithAllFilters() {
        String userId = UserInfo.getUserId();

        RI_PolicyPipelineExtractorDto.PrimaryProducerFilter pf = new RI_PolicyPipelineExtractorDto.PrimaryProducerFilter();
        pf.id = userId;

        RI_PolicyPipelineExtractorDto.AccountManagerFilter mf = new RI_PolicyPipelineExtractorDto.AccountManagerFilter();
        mf.id = userId;

        RI_PolicyPipelineExtractorDto.CSRFilter cf = new RI_PolicyPipelineExtractorDto.CSRFilter();
        cf.id = userId;

        RI_PolicyPipelineExtractorDto.BranchFilter bf = new RI_PolicyPipelineExtractorDto.BranchFilter();
        bf.value = 'Platform';

        RI_PolicyPipelineExtractorDto.DepartmentFilter df = new RI_PolicyPipelineExtractorDto.DepartmentFilter();
        df.value = 'Personal';

        RI_PolicyPipelineExtractorDto.ReferralPartnerFilter rpf = new RI_PolicyPipelineExtractorDto.ReferralPartnerFilter();
        rpf.id = userId;

        RI_PolicyPipelineExtractorDto params = emptyDto();
        params.primaryProducerFilter = new List<RI_PolicyPipelineExtractorDto.PrimaryProducerFilter>{ pf };
        params.accountManagerFilter = new List<RI_PolicyPipelineExtractorDto.AccountManagerFilter>{ mf };
        params.houseFilter = true;
        params.policyIdentifierTagFilter = new List<String>{ 'Winback' };
        params.branchFilter = new List<RI_PolicyPipelineExtractorDto.BranchFilter>{ bf };
        params.departmentFilter = new List<RI_PolicyPipelineExtractorDto.DepartmentFilter>{ df };
        params.csrFilter = new List<RI_PolicyPipelineExtractorDto.CSRFilter>{ cf };
        params.lobFilter = new List<String>{ 'Homeowners' };
        params.agencyBusinessTypeFilter = new List<String>{ 'New Business' };
        params.leadSourceFilter = new List<String>{ 'Referral' };
        params.referralPartnerFilter = new List<RI_PolicyPipelineExtractorDto.ReferralPartnerFilter>{ rpf };

        Test.startTest();
        List<String> conditions = RI_PolicyPipelineFilterBuilder.buildFilterConditions(params);
        Test.stopTest();

        // 11 distinct filter types should each produce exactly one condition
        System.assertEquals(11, conditions.size(), 'All 11 active filters should each produce one condition');
    }

    // ---------------------------------------------------------------------------
    // Single-quote characters in picklist values must be escaped
    // ---------------------------------------------------------------------------
    @isTest
    static void testBuildFilterConditionsEscapesSingleQuotes() {
        RI_PolicyPipelineExtractorDto params = emptyDto();
        params.agencyBusinessTypeFilter = new List<String>{ 'Owner\'s Policy' };

        Test.startTest();
        List<String> conditions = RI_PolicyPipelineFilterBuilder.buildFilterConditions(params);
        Test.stopTest();

        System.assertEquals(1, conditions.size(), 'One condition should be built');
        System.assert(
            conditions[0].contains('Owner\\\'s Policy'),
            'Single quotes in picklist values should be escaped: ' + conditions[0]
        );
    }
}
