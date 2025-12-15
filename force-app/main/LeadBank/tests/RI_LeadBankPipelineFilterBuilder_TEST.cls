/**
 * @description Test class for RI_LeadBankPipelineFilterBuilder
 * @author  Lead Bank Team
 * @date 2025
 */
@IsTest
private class RI_LeadBankPipelineFilterBuilder_TEST {
    @IsTest
    static void testBuildBaseWhereClause() {
        Test.startTest();
        String whereClause = RI_LeadBankPipelineFilterBuilder.buildBaseWhereClause();
        Test.stopTest();

        System.assertNotEquals(null, whereClause, 'Where clause should not be null');
        System.assert(whereClause.contains('Lead Bank'), 'Should contain Lead Bank condition');
        System.assert(whereClause.contains('Renegade Website'), 'Should contain Renegade Website condition');
    }

    @IsTest
    static void testBuildUserConditionAdminAssigned() {
        List<String> whereClauses = new List<String>();
        
        Test.startTest();
        RI_LeadBankPipelineFilterBuilder.buildUserCondition('assigned', true, whereClauses);
        Test.stopTest();

        System.assert(!whereClauses.isEmpty(), 'Should add condition');
        System.assert(whereClauses[0].contains('Lead_Assigned_To__c'), 'Should contain Lead_Assigned_To__c');
    }

    @IsTest
    static void testBuildUserConditionAdminUnassigned() {
        List<String> whereClauses = new List<String>();
        
        Test.startTest();
        RI_LeadBankPipelineFilterBuilder.buildUserCondition('unassigned', true, whereClauses);
        Test.stopTest();

        System.assert(!whereClauses.isEmpty(), 'Should add condition');
        System.assert(whereClauses[0].contains('Lead_Assigned_To__c = null'), 'Should check for null assignment');
    }

    @IsTest
    static void testBuildUserConditionRegularUserAssigned() {
        List<String> whereClauses = new List<String>();
        Id userId = UserInfo.getUserId();
        
        Test.startTest();
        RI_LeadBankPipelineFilterBuilder.buildUserCondition('assigned', false, whereClauses);
        Test.stopTest();

        System.assert(!whereClauses.isEmpty(), 'Should add condition');
        System.assert(whereClauses[0].contains(String.valueOf(userId)), 'Should contain user ID');
    }

    @IsTest
    static void testBuildUserConditionRegularUserClaimed() {
        List<String> whereClauses = new List<String>();
        Id userId = UserInfo.getUserId();
        
        Test.startTest();
        RI_LeadBankPipelineFilterBuilder.buildUserCondition('claimed', false, whereClauses);
        Test.stopTest();

        System.assert(!whereClauses.isEmpty(), 'Should add condition');
        System.assert(whereClauses[0].contains(String.valueOf(userId)), 'Should contain user ID');
    }

    @IsTest
    static void testBuildStatusConditions() {
        List<String> whereClauses = new List<String>();
        List<String> statuses = new List<String>{ 'Pre-Qualification', 'Quoting' };
        
        Test.startTest();
        RI_LeadBankPipelineFilterBuilder.buildStatusConditions(statuses, whereClauses);
        Test.stopTest();

        System.assert(!whereClauses.isEmpty(), 'Should add condition');
        System.assert(whereClauses[0].contains('VRNA__Status__c'), 'Should contain Status field');
        System.assert(whereClauses[0].contains('Pre-Qualification'), 'Should contain first status');
    }

    @IsTest
    static void testBuildStatusConditionsEmpty() {
        List<String> whereClauses = new List<String>();
        List<String> statuses = new List<String>();
        
        Test.startTest();
        RI_LeadBankPipelineFilterBuilder.buildStatusConditions(statuses, whereClauses);
        Test.stopTest();

        System.assert(whereClauses.isEmpty(), 'Should not add condition for empty list');
    }

    @IsTest
    static void testBuildStatusConditionsNull() {
        List<String> whereClauses = new List<String>();
        
        Test.startTest();
        RI_LeadBankPipelineFilterBuilder.buildStatusConditions(null, whereClauses);
        Test.stopTest();

        System.assert(whereClauses.isEmpty(), 'Should not add condition for null');
    }

    @IsTest
    static void testBuildEffectiveDateConditions() {
        List<String> whereClauses = new List<String>();
        String fromDate = '2025-01-01';
        String toDate = '2025-12-31';
        
        Test.startTest();
        RI_LeadBankPipelineFilterBuilder.buildEffectiveDateConditions(fromDate, toDate, whereClauses);
        Test.stopTest();

        System.assertEquals(2, whereClauses.size(), 'Should add two conditions');
        System.assert(whereClauses[0].contains('VRNA__Effective_Date__c'), 'Should contain Effective Date field');
        System.assert(whereClauses[0].contains('>='), 'Should contain >= operator');
        System.assert(whereClauses[1].contains('<='), 'Should contain <= operator');
    }

    @IsTest
    static void testBuildEffectiveDateConditionsFromOnly() {
        List<String> whereClauses = new List<String>();
        String fromDate = '2025-01-01';
        
        Test.startTest();
        RI_LeadBankPipelineFilterBuilder.buildEffectiveDateConditions(fromDate, null, whereClauses);
        Test.stopTest();

        System.assertEquals(1, whereClauses.size(), 'Should add one condition');
    }

    @IsTest
    static void testBuildAddedDateConditions() {
        List<String> whereClauses = new List<String>();
        String fromDate = '2025-01-01';
        String toDate = '2025-12-31';
        
        Test.startTest();
        RI_LeadBankPipelineFilterBuilder.buildAddedDateConditions(fromDate, toDate, whereClauses);
        Test.stopTest();

        System.assertEquals(2, whereClauses.size(), 'Should add two conditions');
        System.assert(whereClauses[0].contains('CreatedDate'), 'Should contain CreatedDate field');
        System.assert(whereClauses[0].contains('T00:00:00.000Z'), 'Should contain time component');
    }

    @IsTest
    static void testBuildListFilterConditions() {
        List<String> whereClauses = new List<String>();
        List<String> filterValues = new List<String>{ 'Homeowners', 'Auto' };
        String fieldName = 'VRNA__Policy_Type__c';
        
        Test.startTest();
        RI_LeadBankPipelineFilterBuilder.buildListFilterConditions(filterValues, fieldName, whereClauses);
        Test.stopTest();

        System.assert(!whereClauses.isEmpty(), 'Should add condition');
        System.assert(whereClauses[0].contains(fieldName), 'Should contain field name');
        System.assert(whereClauses[0].contains('Homeowners'), 'Should contain first value');
    }

    @IsTest
    static void testBuildRiskStateConditions() {
        List<String> whereClauses = new List<String>();
        List<String> riskStates = new List<String>{ 'GA', 'FL' };
        
        Test.startTest();
        RI_LeadBankPipelineFilterBuilder.buildRiskStateConditions(riskStates, whereClauses);
        Test.stopTest();

        System.assert(!whereClauses.isEmpty(), 'Should add condition');
        System.assert(whereClauses[0].contains('VRNA__Policy_Issuing_State_picklist__c'), 'Should contain Policy state field');
        System.assert(whereClauses[0].contains('ShippingStateCode'), 'Should contain Account state field');
    }

    @IsTest
    static void testBuildSearchConditions() {
        List<String> whereClauses = new List<String>();
        String searchTerm = 'test@example.com';
        
        Test.startTest();
        RI_LeadBankPipelineFilterBuilder.buildSearchConditions(searchTerm, whereClauses);
        Test.stopTest();

        System.assert(!whereClauses.isEmpty(), 'Should add condition');
        System.assert(whereClauses[0].contains('LIKE'), 'Should use LIKE operator');
        System.assert(whereClauses[0].contains('VRNA__Account__r.Name'), 'Should search Account Name');
        System.assert(whereClauses[0].contains('VRNA__Email__c'), 'Should search Email');
    }

    @IsTest
    static void testBuildSearchConditionsEmpty() {
        List<String> whereClauses = new List<String>();
        
        Test.startTest();
        RI_LeadBankPipelineFilterBuilder.buildSearchConditions('', whereClauses);
        Test.stopTest();

        System.assert(whereClauses.isEmpty(), 'Should not add condition for empty search');
    }

    @IsTest
    static void testBuildAllFilterConditions() {
        RI_LeadBankPipelineExtractorDto params = new RI_LeadBankPipelineExtractorDto();
        params.searchTerm = 'test';
        params.statusFilter = new List<String>{ 'Pre-Qualification' };
        params.lobFilter = new List<String>{ 'Homeowners' };
        params.riskStateFilter = new List<String>{ 'GA' };
        params.effectiveDateFromFilter = '2025-01-01';
        params.effectiveDateToFilter = '2025-12-31';
        params.addedDateFromFilter = '2025-01-01';
        params.addedDateToFilter = '2025-12-31';
        
        Test.startTest();
        List<String> whereClauses = RI_LeadBankPipelineFilterBuilder.buildAllFilterConditions(
            params,
            'unassigned',
            true
        );
        Test.stopTest();

        System.assert(!whereClauses.isEmpty(), 'Should add conditions');
        System.assert(whereClauses.size() > 1, 'Should add multiple conditions');
    }

    @IsTest
    static void testAddUserOwnershipFilter() {
        List<String> whereClauses = new List<String>();
        Id userId = UserInfo.getUserId();
        
        Test.startTest();
        RI_LeadBankPipelineFilterBuilder.addUserOwnershipFilter('unassigned', false, whereClauses);
        Test.stopTest();

        System.assert(!whereClauses.isEmpty(), 'Should add condition for non-admin unassigned');
        // The method uses :userId bind variable, so we check for that pattern
        System.assert(whereClauses[0].contains('userId') || whereClauses[0].contains('OwnerId'), 'Should contain user condition');
    }

    @IsTest
    static void testAddUserOwnershipFilterAdmin() {
        List<String> whereClauses = new List<String>();
        
        Test.startTest();
        RI_LeadBankPipelineFilterBuilder.addUserOwnershipFilter('unassigned', true, whereClauses);
        Test.stopTest();

        System.assert(whereClauses.isEmpty(), 'Should not add condition for admin');
    }
}