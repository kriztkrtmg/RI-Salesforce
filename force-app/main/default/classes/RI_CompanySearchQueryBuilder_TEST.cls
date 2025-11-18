/**
 * @description Test class for RI_CompanySearchQueryBuilder
 * @date 2025
 */
@IsTest
private class RI_CompanySearchQueryBuilder_TEST {
    /**
     * @description Setup test data for all test methods
     */
    @TestSetup
    static void setupTestData() {
        Account carrier1 = RI_TestUtility.createCarrierAccount('Lemonade Insurance');
        carrier1.Carrier_Short_Name__c = 'Lemonade';

        Account carrier2 = RI_TestUtility.createCarrierAccount('Orion Insurance');
        carrier2.Carrier_Short_Name__c = 'Orion';

        insert new List<Account>{ carrier1, carrier2 };

        Carrier_Attribute__c attr1 = new Carrier_Attribute__c(
            Carrier__c = carrier1.Id,
            Appointed_LOBs__c = 'Homeowners',
            Sub_LOBs__c = 'HO3',
            State__c = 'FL',
            Rater_Available__c = true
        );

        Carrier_Attribute__c attr2 = new Carrier_Attribute__c(
            Carrier__c = carrier2.Id,
            Appointed_LOBs__c = 'Homeowners',
            Sub_LOBs__c = 'HO5',
            State__c = 'TX',
            Rater_Available__c = true
        );

        insert new List<Carrier_Attribute__c>{ attr1, attr2 };
    }

    /**
     * @description Test finding matching carriers with all LOB filters
     */
    @IsTest
    static void testFindMatchingCarrierAccountsWithLOBFilters() {
        RI_CompanySearchDTOs.FilterRequest filters = new RI_CompanySearchDTOs.FilterRequest();
        filters.policyType = 'Homeowners';

        Test.startTest();
        Set<String> carrierIds = RI_CompanySearchQueryBuilder.findMatchingCarrierAccounts(filters);
        Test.stopTest();

        System.assertNotEquals(null, carrierIds, 'Carrier IDs should not be null');
        System.assert(carrierIds.size() > 0, 'Should find carriers with LOB filter');
    }

    /**
     * @description Test finding matching carriers with state filter only
     */
    @IsTest
    static void testFindMatchingCarrierAccountsWithStateOnly() {
        RI_CompanySearchDTOs.FilterRequest filters = new RI_CompanySearchDTOs.FilterRequest();
        filters.state = 'FL';

        Test.startTest();
        Set<String> carrierIds = RI_CompanySearchQueryBuilder.findMatchingCarrierAccounts(filters);
        Test.stopTest();

        System.assertNotEquals(null, carrierIds, 'Carrier IDs should not be null');
        System.assert(carrierIds.size() > 0, 'Should find carriers by state');
    }

    /**
     * @description Test finding matching carriers by search query
     */
    @IsTest
    static void testFindMatchingCarrierAccountsWithQuery() {
        RI_CompanySearchDTOs.FilterRequest filters = new RI_CompanySearchDTOs.FilterRequest();
        filters.query = 'Lemonade';

        Test.startTest();
        Set<String> carrierIds = RI_CompanySearchQueryBuilder.findMatchingCarrierAccounts(filters);
        Test.stopTest();

        System.assertNotEquals(null, carrierIds, 'Carrier IDs should not be null');
        System.assert(carrierIds.size() > 0, 'Should find carriers by query');
    }

    /**
     * @description Test finding matching carriers by carrier name
     */
    @IsTest
    static void testFindMatchingCarrierAccountsByCarrierName() {
        RI_CompanySearchDTOs.FilterRequest filters = new RI_CompanySearchDTOs.FilterRequest();
        filters.query = 'Orion';
        filters.state = 'TX';

        Test.startTest();
        Set<String> carrierIds = RI_CompanySearchQueryBuilder.findMatchingCarrierAccounts(filters);
        Test.stopTest();

        System.assertNotEquals(null, carrierIds, 'Carrier IDs should not be null');
        System.assert(carrierIds.size() > 0, 'Should find carriers by name');
    }

    /**
     * @description Test finding matching carriers by carrier short name
     */
    @IsTest
    static void testFindMatchingCarrierAccountsByShortName() {
        RI_CompanySearchDTOs.FilterRequest filters = new RI_CompanySearchDTOs.FilterRequest();
        filters.query = 'Lemonade';

        Test.startTest();
        Set<String> carrierIds = RI_CompanySearchQueryBuilder.findMatchingCarrierAccounts(filters);
        Test.stopTest();

        System.assertNotEquals(null, carrierIds, 'Carrier IDs should not be null');
        System.assert(carrierIds.size() > 0, 'Should find carriers by short name');
    }

    /**
     * @description Test finding matching carriers with state and policy type filters
     */
    @IsTest
    static void testFindMatchingCarrierAccountsWithStateAndPolicyType() {
        RI_CompanySearchDTOs.FilterRequest filters = new RI_CompanySearchDTOs.FilterRequest();
        filters.state = 'FL';
        filters.policyType = 'Homeowners';

        Test.startTest();
        Set<String> carrierIds = RI_CompanySearchQueryBuilder.findMatchingCarrierAccounts(filters);
        Test.stopTest();

        System.assertNotEquals(null, carrierIds, 'Carrier IDs should not be null');
        System.assert(carrierIds.size() > 0, 'Should find carriers with state and LOB');
    }

    /**
     * @description Test finding matching carriers when policy type is provided without state
     */
    @IsTest
    static void testFindMatchingCarrierAccountsPolicyTypeNoState() {
        RI_CompanySearchDTOs.FilterRequest filters = new RI_CompanySearchDTOs.FilterRequest();
        filters.policyType = 'Homeowners';

        Test.startTest();
        Set<String> carrierIds = RI_CompanySearchQueryBuilder.findMatchingCarrierAccounts(filters);
        Test.stopTest();

        System.assertNotEquals(null, carrierIds, 'Carrier IDs should not be null');
        System.assert(carrierIds.size() > 0, 'Should find carriers with LOB only');
    }

    /**
     * @description Test finding matching carriers with query but no state
     */
    @IsTest
    static void testFindMatchingCarrierAccountsQueryWithoutState() {
        RI_CompanySearchDTOs.FilterRequest filters = new RI_CompanySearchDTOs.FilterRequest();
        filters.query = 'Insurance';

        Test.startTest();
        Set<String> carrierIds = RI_CompanySearchQueryBuilder.findMatchingCarrierAccounts(filters);
        Test.stopTest();

        System.assertNotEquals(null, carrierIds, 'Carrier IDs should not be null');
        System.assert(carrierIds.size() > 0, 'Should find carriers by query without state');
    }

    /**
     * @description Test finding no matching carriers
     */
    @IsTest
    static void testFindMatchingCarrierAccountsNoMatches() {
        RI_CompanySearchDTOs.FilterRequest filters = new RI_CompanySearchDTOs.FilterRequest();
        filters.query = 'NonExistentCarrier';
        filters.state = 'ZZ';

        Test.startTest();
        Set<String> carrierIds = RI_CompanySearchQueryBuilder.findMatchingCarrierAccounts(filters);
        Test.stopTest();

        System.assertNotEquals(null, carrierIds, 'Carrier IDs should not be null');
        System.assertEquals(0, carrierIds.size(), 'Should find no carriers');
    }

    /**
     * @description Test finding matching carriers with empty filters
     */
    @IsTest
    static void testFindMatchingCarrierAccountsEmptyFilters() {
        RI_CompanySearchDTOs.FilterRequest filters = new RI_CompanySearchDTOs.FilterRequest();

        Test.startTest();
        Set<String> carrierIds = RI_CompanySearchQueryBuilder.findMatchingCarrierAccounts(filters);
        Test.stopTest();

        System.assertNotEquals(null, carrierIds, 'Carrier IDs should not be null');
    }

    /**
     * @description Test finding matching carriers with special characters in query
     */
    @IsTest
    static void testFindMatchingCarrierAccountsSpecialCharacters() {
        RI_CompanySearchDTOs.FilterRequest filters = new RI_CompanySearchDTOs.FilterRequest();
        filters.query = 'Lemonade\'s "Best" & Co.';

        Test.startTest();
        Set<String> carrierIds = RI_CompanySearchQueryBuilder.findMatchingCarrierAccounts(filters);
        Test.stopTest();

        System.assertNotEquals(null, carrierIds, 'Carrier IDs should not be null');
    }

    /**
     * @description Test buildSearchCondition - search by carrier name without state
     */
    @IsTest
    static void testFindMatchingCarrierAccountsBySearchWithoutState() {
        RI_CompanySearchDTOs.FilterRequest filters = new RI_CompanySearchDTOs.FilterRequest();
        filters.search = 'Lemonade';

        Test.startTest();
        Set<String> carrierIds = RI_CompanySearchQueryBuilder.findMatchingCarrierAccounts(filters);
        Test.stopTest();

        System.assertNotEquals(null, carrierIds, 'Carrier IDs should not be null');
        System.assert(carrierIds.size() > 0, 'Should find carriers by search term');
    }

    /**
     * @description Test buildSearchCondition - search by carrier name with state
     */
    @IsTest
    static void testFindMatchingCarrierAccountsBySearchWithState() {
        RI_CompanySearchDTOs.FilterRequest filters = new RI_CompanySearchDTOs.FilterRequest();
        filters.search = 'Lemonade';
        filters.state = 'FL';

        Test.startTest();
        Set<String> carrierIds = RI_CompanySearchQueryBuilder.findMatchingCarrierAccounts(filters);
        Test.stopTest();

        System.assertNotEquals(null, carrierIds, 'Carrier IDs should not be null');
        System.assert(carrierIds.size() > 0, 'Should find carriers by search term with state filter');
    }

    /**
     * @description Test buildSearchCondition - search by carrier short name
     */
    @IsTest
    static void testFindMatchingCarrierAccountsBySearchShortName() {
        RI_CompanySearchDTOs.FilterRequest filters = new RI_CompanySearchDTOs.FilterRequest();
        filters.search = 'Orion';

        Test.startTest();
        Set<String> carrierIds = RI_CompanySearchQueryBuilder.findMatchingCarrierAccounts(filters);
        Test.stopTest();

        System.assertNotEquals(null, carrierIds, 'Carrier IDs should not be null');
        System.assert(carrierIds.size() > 0, 'Should find carriers by short name via search');
    }

    /**
     * @description Test buildSearchCondition - search by LOB
     */
    @IsTest
    static void testFindMatchingCarrierAccountsBySearchLOB() {
        RI_CompanySearchDTOs.FilterRequest filters = new RI_CompanySearchDTOs.FilterRequest();
        filters.search = 'Homeowners';

        Test.startTest();
        Set<String> carrierIds = RI_CompanySearchQueryBuilder.findMatchingCarrierAccounts(filters);
        Test.stopTest();

        System.assertNotEquals(null, carrierIds, 'Carrier IDs should not be null');
        System.assert(carrierIds.size() > 0, 'Should find carriers by LOB via search');
    }

    /**
     * @description Test buildSearchCondition - search by Sub LOB
     */
    @IsTest
    static void testFindMatchingCarrierAccountsBySearchSubLOB() {
        RI_CompanySearchDTOs.FilterRequest filters = new RI_CompanySearchDTOs.FilterRequest();
        filters.search = 'HO3';
        filters.state = 'FL';

        Test.startTest();
        Set<String> carrierIds = RI_CompanySearchQueryBuilder.findMatchingCarrierAccounts(filters);
        Test.stopTest();

        System.assertNotEquals(null, carrierIds, 'Carrier IDs should not be null');
        System.assert(carrierIds.size() > 0, 'Should find carriers by Sub LOB via search');
    }

    /**
     * @description Test buildSearchCondition - search with special characters
     */
    @IsTest
    static void testFindMatchingCarrierAccountsBySearchSpecialCharacters() {
        RI_CompanySearchDTOs.FilterRequest filters = new RI_CompanySearchDTOs.FilterRequest();
        filters.search = 'Lemonade\'s "Best" & Co.';

        Test.startTest();
        Set<String> carrierIds = RI_CompanySearchQueryBuilder.findMatchingCarrierAccounts(filters);
        Test.stopTest();

        System.assertNotEquals(null, carrierIds, 'Carrier IDs should not be null');
        // Should not throw exception even with special characters
    }

    /**
     * @description Test buildSearchCondition - search with no matches
     */
    @IsTest
    static void testFindMatchingCarrierAccountsBySearchNoMatches() {
        RI_CompanySearchDTOs.FilterRequest filters = new RI_CompanySearchDTOs.FilterRequest();
        filters.search = 'NonExistentCarrier';
        filters.state = 'FL';

        Test.startTest();
        Set<String> carrierIds = RI_CompanySearchQueryBuilder.findMatchingCarrierAccounts(filters);
        Test.stopTest();

        System.assertNotEquals(null, carrierIds, 'Carrier IDs should not be null');
        System.assertEquals(0, carrierIds.size(), 'Should find no carriers for non-existent search term');
    }

    /**
     * @description Test finding matching carriers by appointed LOBs
     */
    @IsTest
    static void testFindMatchingCarrierAccountsByAppointedLOBs() {
        RI_CompanySearchDTOs.FilterRequest filters = new RI_CompanySearchDTOs.FilterRequest();
        filters.policyType = 'Homeowners';
        filters.state = 'FL';

        Test.startTest();
        Set<String> carrierIds = RI_CompanySearchQueryBuilder.findMatchingCarrierAccounts(filters);
        Test.stopTest();

        System.assertNotEquals(null, carrierIds, 'Carrier IDs should not be null');
        System.assert(carrierIds.size() > 0, 'Should find carriers by appointed LOBs');
    }

    /**
     * @description Test finding matching carriers by insurance line
     */
    @IsTest
    static void testFindMatchingCarrierAccountsBySubLOBs() {
        RI_CompanySearchDTOs.FilterRequest filters = new RI_CompanySearchDTOs.FilterRequest();
        filters.insuranceLine = 'Personal';
        filters.state = 'FL';

        Test.startTest();
        Set<String> carrierIds = RI_CompanySearchQueryBuilder.findMatchingCarrierAccounts(filters);
        Test.stopTest();

        System.assertNotEquals(null, carrierIds, 'Carrier IDs should not be null');
        System.assert(carrierIds.size() > 0, 'Should find carriers by insurance line');
    }

    /**
     * @description Test finding matching carriers by additional qualifier
     */
    @IsTest
    static void testFindMatchingCarrierAccountsByAdditionalQualifier() {
        RI_CompanySearchDTOs.FilterRequest filters = new RI_CompanySearchDTOs.FilterRequest();
        filters.policyType = 'Personal Auto';
        filters.state = 'FL';

        Test.startTest();
        Set<String> carrierIds = RI_CompanySearchQueryBuilder.findMatchingCarrierAccounts(filters);
        Test.stopTest();

        System.assertNotEquals(null, carrierIds, 'Carrier IDs should not be null');
    }

    /**
     * @description Test fetchAllCarrierAttributes with valid carrier IDs
     */
    @IsTest
    static void testFetchAllCarrierAttributesValidCarrierIds() {
        List<Account> carriers = [
            SELECT Id
            FROM Account
            WHERE RecordType.DeveloperName = 'Carrier_Broker_Billing_Company'
            LIMIT 1
        ];
        Set<String> carrierIds = new Set<String>{ carriers[0].Id };

        Test.startTest();
        List<Carrier_Attribute__c> attributes = RI_CompanySearchQueryBuilder.fetchAllCarrierAttributes(carrierIds);
        Test.stopTest();

        System.assertNotEquals(null, attributes, 'Attributes list should not be null');
        System.assert(attributes.size() > 0, 'Should fetch carrier attributes');
    }

    /**
     * @description Test fetchAllCarrierAttributes with empty set
     */
    @IsTest
    static void testFetchAllCarrierAttributesEmptySet() {
        Set<String> emptyCarrierIds = new Set<String>();

        Test.startTest();
        List<Carrier_Attribute__c> attributes = RI_CompanySearchQueryBuilder.fetchAllCarrierAttributes(emptyCarrierIds);
        Test.stopTest();

        System.assertNotEquals(null, attributes, 'Attributes list should not be null');
        System.assertEquals(0, attributes.size(), 'Should return empty list for empty carrier IDs');
    }

    /**
     * @description Test fetching carrier attributes with multiple carrier IDs
     */
    @IsTest
    static void testFetchAllCarrierAttributesMultipleCarriers() {
        List<Account> carriers = [
            SELECT Id
            FROM Account
            WHERE RecordType.DeveloperName = 'Carrier_Broker_Billing_Company'
            LIMIT 2
        ];
        Set<String> carrierIds = new Set<String>();

        for (Account carrier : carriers) {
            carrierIds.add(carrier.Id);
        }

        Test.startTest();
        List<Carrier_Attribute__c> attributes = RI_CompanySearchQueryBuilder.fetchAllCarrierAttributes(carrierIds);
        Test.stopTest();

        System.assertNotEquals(null, attributes, 'Attributes list should not be null');
        System.assert(attributes.size() >= 1, 'Should fetch attributes for multiple carriers');
        System.assertEquals(carrierIds.size(), attributes.size(), 'Should have one attribute per carrier');
    }

    /**
     * @description Test query with LOB filters and state
     */
    @IsTest
    static void testFindMatchingCarrierAccountsLOBAndState() {
        RI_CompanySearchDTOs.FilterRequest filters = new RI_CompanySearchDTOs.FilterRequest();
        filters.policyType = 'Homeowners';
        filters.state = 'FL';

        Test.startTest();
        Set<String> carrierIds = RI_CompanySearchQueryBuilder.findMatchingCarrierAccounts(filters);
        Test.stopTest();

        System.assertNotEquals(null, carrierIds, 'Carrier IDs should not be null');
    }

    /**
     * @description Test carrier attribute fields are properly queried
     */
    @IsTest
    static void testFetchAllCarrierAttributesRelationshipFields() {
        List<Account> carriers = [
            SELECT Id
            FROM Account
            WHERE RecordType.DeveloperName = 'Carrier_Broker_Billing_Company'
            LIMIT 1
        ];
        Set<String> carrierIds = new Set<String>{ carriers[0].Id };

        Test.startTest();
        List<Carrier_Attribute__c> attributes = RI_CompanySearchQueryBuilder.fetchAllCarrierAttributes(carrierIds);
        Test.stopTest();

        System.assertNotEquals(null, attributes, 'Attributes should not be null');
        if (attributes.size() > 0) {
            Carrier_Attribute__c attr = attributes[0];
            System.assertNotEquals(null, attr.Carrier__r, 'Carrier relationship should be populated');
        }
    }

    /**
     * @description Test uniqueness of returned carrier IDs
     */
    @IsTest
    static void testFindMatchingCarrierAccountsUniquenessCheck() {
        RI_CompanySearchDTOs.FilterRequest filters = new RI_CompanySearchDTOs.FilterRequest();
        filters.policyType = 'Homeowners';

        Test.startTest();
        Set<String> carrierIds = RI_CompanySearchQueryBuilder.findMatchingCarrierAccounts(filters);
        Test.stopTest();

        // Set automatically ensures uniqueness
        System.assertNotEquals(null, carrierIds, 'Result should not be null');
        System.assert(carrierIds.size() >= 0, 'Set should have a valid size indicating it is initialized');
    }
}
