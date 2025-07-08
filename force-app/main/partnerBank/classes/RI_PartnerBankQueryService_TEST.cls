/**
 * @description       : Test class for RI_PartnerBankQueryService
 * @author            : Sushant Babu Luitel
 * @group             :
 * @last modified on  : 07-01-2025
 * @last modified by  : Sushant Babu Luitel
 **/
@isTest
private class RI_PartnerBankQueryService_TEST {
    /**
     * @description Test data setup method
     */
    @TestSetup
    static void setupTestData() {
        // Create test partners
        List<Partner__c> testPartners = new List<Partner__c>();

        Partner__c partner1 = RI_TestUtility.createPartner();
        partner1.Name = 'Test Partner A';
        partner1.Stage__c = 'Nurturing';
        partner1.Claim_Status__c = 'Unclaimed';
        partner1.Partner_Type__c = 'Contractor';
        partner1.Lead_Potential__c = 'Gold';
        partner1.Partner_Bank__c = true;
        testPartners.add(partner1);

        Partner__c partner2 = RI_TestUtility.createPartner();
        partner2.Name = 'Test Partner B';
        partner2.Stage__c = 'Nurturing';
        partner2.Claim_Status__c = 'Unclaimed';
        partner2.Partner_Type__c = 'Accountants';
        partner2.Lead_Potential__c = 'Silver';
        partner2.Partner_Full_Address__StateCode__s = 'TX';
        partner2.Partner_Bank__c = true;
        testPartners.add(partner2);

        Partner__c partner3 = RI_TestUtility.createPartner();
        partner3.Name = 'Test Partner C';
        partner3.Stage__c = 'Nurturing';
        partner3.Claim_Status__c = 'Unclaimed';
        partner3.Partner_Type__c = 'Auto Dealer';
        partner3.Lead_Potential__c = 'Gold';
        partner3.Partner_Full_Address__City__s = 'Austin';
        partner3.Partner_Full_Address__StateCode__s = 'TX';
        partner3.Partner_Bank__c = true;
        testPartners.add(partner3);

        Partner__c partner4 = RI_TestUtility.createPartner();
        partner4.Name = 'Test Partner D';
        partner4.OwnerId = UserInfo.getUserId();
        partner4.Stage__c = 'Nurturing';
        partner4.Partner_Bank__c = true;
        testPartners.add(partner4);

        insert testPartners;

        partner4.Claim_Status__c = 'Claimed';
        update partner4;
    }

    /**
     * @description Test the getPartnerBank method
     */
    @IsTest
    static void testGetPartnerBank() {
        // Test basic functionality - should return 3 unclaimed partners
        RI_PartnerBankFilterDTO filterDTO = getDefaultFilterDTO();

        Test.startTest();
        List<Partner__c> partners = RI_PartnerBankQueryService.getPartnerBank(filterDTO);
        Test.stopTest();

        System.assertEquals(3, partners.size(), 'Should return 3 unclaimed partners');
    }

    /**
     * @description Test getPartnerBank with partner type filter
     */
    @IsTest
    static void testGetPartnerBankWithPartnerTypeFilter() {
        RI_PartnerBankFilterDTO filterDTO = getDefaultFilterDTO();
        filterDTO.partnerTypeFilter = new List<String>{ 'Contractor' };
        filterDTO.leadPotentialFilter = new List<String>{ 'Gold' };

        Test.startTest();
        List<Partner__c> partners = RI_PartnerBankQueryService.getPartnerBank(filterDTO);
        Test.stopTest();

        System.assertEquals(1, partners.size(), 'Should return 1 partner with Contractor type');
        System.assertEquals('Contractor', partners[0].Partner_Type__c, 'Partner type should be Contractor');
    }

    /**
     * @description Test getPartnerBank with lead potential filter
     */
    @IsTest
    static void testGetPartnerBankWithLeadPotentialFilter() {
        RI_PartnerBankFilterDTO filterDTO = getDefaultFilterDTO();
        filterDTO.leadPotentialFilter = new List<String>{ 'Gold' };

        Test.startTest();
        List<Partner__c> partners = RI_PartnerBankQueryService.getPartnerBank(filterDTO);
        Test.stopTest();

        System.assertEquals(2, partners.size(), 'Should return 2 partners with Gold lead potential');
        for (Partner__c partner : partners) {
            System.assertEquals('Gold', partner.Lead_Potential__c, 'Lead potential should be Gold');
        }
    }

    /**
     * @description Test getPartnerBank with state filter
     */
    @IsTest
    static void testGetPartnerBankWithStateFilter() {
        RI_PartnerBankFilterDTO filterDTO = getDefaultFilterDTO();
        filterDTO.stateFilter = 'TX';

        Test.startTest();
        List<Partner__c> partners = RI_PartnerBankQueryService.getPartnerBank(filterDTO);
        Test.stopTest();

        System.assertEquals(2, partners.size(), 'Should return 2 partners from TX state');
        for (Partner__c partner : partners) {
            System.assertEquals('TX', partner.Partner_Full_Address__StateCode__s, 'State should be TX');
        }
    }

    /**
     * @description Test getPartnerBank with city filter
     */
    @IsTest
    static void testGetPartnerBankWithCityFilter() {
        RI_PartnerBankFilterDTO filterDTO = getDefaultFilterDTO();
        filterDTO.limitSize = 10;
        filterDTO.offsetSize = 0;
        filterDTO.cityFilter = 'Austin';

        Test.startTest();
        List<Partner__c> partners = RI_PartnerBankQueryService.getPartnerBank(filterDTO);
        Test.stopTest();

        System.assertEquals(1, partners.size(), 'Should return 1 partner from Austin');
        System.assertEquals('Austin', partners[0].Partner_Full_Address__City__s, 'City should be Austin');
    }

    /**
     * @description Test getPartnerBank with search term
     */
    @IsTest
    static void testGetPartnerBankWithSearchTerm() {
        RI_PartnerBankFilterDTO filterDTO = getDefaultFilterDTO();
        filterDTO.searchTerm = 'TX';

        Test.startTest();
        List<Partner__c> partners = RI_PartnerBankQueryService.getPartnerBank(filterDTO);
        Test.stopTest();

        System.assertEquals(2, partners.size(), 'Should return 2 partners matching TX search term');
    }

    /**
     * @description Test getPartnerBank with pagination
     */
    @IsTest
    static void testGetPartnerBankWithPagination() {
        RI_PartnerBankFilterDTO filterDTO = getDefaultFilterDTO();
        filterDTO.limitSize = 2;
        filterDTO.offsetSize = 0;

        Test.startTest();
        List<Partner__c> firstPage = RI_PartnerBankQueryService.getPartnerBank(filterDTO);

        filterDTO.offsetSize = 2;
        List<Partner__c> secondPage = RI_PartnerBankQueryService.getPartnerBank(filterDTO);
        Test.stopTest();

        System.assertEquals(2, firstPage.size(), 'First page should return 2 partners');
        System.assertEquals(1, secondPage.size(), 'Second page should return 1 partner');

        // Verify no duplicates between pages
        Set<Id> firstPageIds = new Set<Id>();
        for (Partner__c p : firstPage) {
            firstPageIds.add(p.Id);
        }

        for (Partner__c p : secondPage) {
            System.assert(!firstPageIds.contains(p.Id), 'Partners should not be duplicated across pages');
        }
    }

    /**
     * @description Test getPartnerBank with multiple filters
     */
    @IsTest
    static void testGetPartnerBankWithMultipleFilters() {
        RI_PartnerBankFilterDTO filterDTO = getDefaultFilterDTO();
        filterDTO.partnerTypeFilter = new List<String>{ 'Auto Dealer' };
        filterDTO.leadPotentialFilter = new List<String>{ 'Gold' };
        filterDTO.stateFilter = 'TX';

        Test.startTest();
        List<Partner__c> partners = RI_PartnerBankQueryService.getPartnerBank(filterDTO);
        Test.stopTest();

        System.assertEquals(1, partners.size(), 'Should return 1 partner matching all filters');
        System.assertEquals('Auto Dealer', partners[0].Partner_Type__c, 'Partner type should be Auto Dealer');
        System.assertEquals('Gold', partners[0].Lead_Potential__c, 'Lead potential should be Gold');
        System.assertEquals('TX', partners[0].Partner_Full_Address__StateCode__s, 'State should be TX');
    }

    /**
     * @description Test getPartnerBank with no results
     */
    @IsTest
    static void testGetPartnerBankWithNoResults() {
        RI_PartnerBankFilterDTO filterDTO = getDefaultFilterDTO();
        filterDTO.partnerTypeFilter = new List<String>{ 'NonExistentType' };

        Test.startTest();
        List<Partner__c> partners = RI_PartnerBankQueryService.getPartnerBank(filterDTO);
        Test.stopTest();

        System.assertEquals(0, partners.size(), 'Should return 0 partners for non-existent filter');
    }

    /**
     * @description Test the claimPartners method
     */
    @IsTest
    static void testGetClaimedPartnersCount() {
        String userId = UserInfo.getUserId();
        Test.startTest();
        Integer claimedPartnersCount = RI_PartnerBankQueryServiceHelper.getClaimedPartnersCount(userId);
        Test.stopTest();
        System.assertEquals(1, claimedPartnersCount, 'Expected 1 claimed partner');
    }

    /**
     * @description Test the claimPartners method
     */
    @IsTest
    static void testClaimPartners() {
        Test.startTest();
        List<Partner__c> partners = [SELECT Id FROM Partner__c WHERE Name = 'Test Partner D' LIMIT 1];
        System.assertEquals(1, partners.size(), 'Expected 1 partner');
        RI_PartnerBankQueryService.claimPartners(new List<String>{ partners[0].Id }, UserInfo.getUserId());
        partners = [SELECT Id, Claim_Status__c FROM Partner__c WHERE Name = 'Test Partner D' LIMIT 1];
        Test.stopTest();
        System.assertEquals('Claimed', partners[0].Claim_Status__c, 'Partner should be claimed');
    }

    /**
     * @description Test createPartner method with basic fields
     */
    @IsTest
    static void testCreatePartner() {
        Map<String, Object> partnerData = new Map<String, Object>{
            'Name' => 'Test Partner E',
            'Email__c' => 'test@example.com',
            'Phone__c' => '+1 (357) 264-9653',
            'Partner_Type__c' => 'Contractor',
            'Company__c' => 'Test Company',
            'Job_Title__c' => 'Manager',
            'Stage__c' => 'Nurturing',
            'Partner_Notes__c' => 'Test notes',
            'Source__c' => 'Social Media',
            'Partner_Profile_Link__c' => 'http://test.com'
        };

        Test.startTest();
        String partnerId = RI_PartnerBankCreatorService.createPartner(partnerData);
        Test.stopTest();

        System.assertNotEquals(null, partnerId, 'Partner ID should not be null');
        System.assert(partnerId instanceof Id, 'Should return valid Salesforce ID');

        // Verify the partner was created with correct data
        Partner__c createdPartner = [
            SELECT
                Id,
                Name,
                Email__c,
                Phone__c,
                Partner_Type__c,
                Company__c,
                Job_Title__c,
                Stage__c,
                Partner_Notes__c,
                Source__c,
                Partner_Profile_Link__c,
                Partner_Bank__c,
                Claim_Status__c,
                Creation_Source__c
            FROM Partner__c
            WHERE Id = :partnerId
            LIMIT 1
        ];

        System.assertEquals('Test Partner E', createdPartner.Name, 'Name should match');
        System.assertEquals('Contractor', createdPartner.Partner_Type__c, 'Partner type should match');

        System.assertEquals(true, createdPartner.Partner_Bank__c, 'Partner_Bank__c should be true');
        System.assertEquals('Unclaimed', createdPartner.Claim_Status__c, 'Claim_Status__c should be Unclaimed');
        System.assertEquals(
            'Partner Bank',
            createdPartner.Creation_Source__c,
            'Creation_Source__c should be Partner Bank'
        );
    }

    /**
     * @description Test the getPartnerBankCount method
     */
    @IsTest
    static void testGetPartnerBankCountWithDefaultFilter() {
        RI_PartnerBankFilterDTO filterDTO = getDefaultFilterDTO();
        Test.startTest();
        Integer partnerBankCount = RI_PartnerBankQueryService.getPartnerBankCount(filterDTO);
        Test.stopTest();
        System.assertEquals(3, partnerBankCount, 'Expected 3 partner banks');
    }

    /**
     * @description Test the getPartnerBankCount method
     */
    @IsTest
    static void testGetPartnerBankCount() {
        RI_PartnerBankFilterDTO filterDTO = getDefaultFilterDTO();
        filterDTO.partnerTypeFilter = new List<String>{ 'Auto Dealer' };
        filterDTO.leadPotentialFilter = new List<String>{ 'Gold' };
        filterDTO.cityFilter = 'Austin';
        filterDTO.stateFilter = 'TX';
        Test.startTest();
        Integer partnerBankCount = RI_PartnerBankQueryService.getPartnerBankCount(filterDTO);
        Test.stopTest();
        System.assertEquals(1, partnerBankCount, 'Expected 1 partner banks');
    }

    /**
     * @description Test the getPartnerClaimableLimit method
     */
    @IsTest
    static void testGetPartnerClaimableLimit() {
        Account account = RI_TestUtility.createEmployeeAccount('Test Employee Account', UserInfo.getUserId());
        account.Partner_Claimable_Limit__c = 10;
        insert account;

        Test.startTest();
        Integer partnerClaimableLimit = RI_PartnerBankQueryServiceHelper.getPartnerClaimableLimit(UserInfo.getUserId());
        Test.stopTest();
        System.assertEquals(10, partnerClaimableLimit, 'Expected 10 partner claimable limit');
    }

    /**
     * @description Creates a new FilterDTO with default values
     * @return RI_PartnerBankFilterDTO FilterDTO with default values
     */
    private static RI_PartnerBankFilterDTO getDefaultFilterDTO() {
        RI_PartnerBankFilterDTO filterDTO = new RI_PartnerBankFilterDTO();
        filterDTO.limitSize = 10;
        filterDTO.offsetSize = 0;
        filterDTO.searchTerm = '';
        filterDTO.partnerTypeFilter = new List<String>();
        filterDTO.leadPotentialFilter = new List<String>();
        filterDTO.stateFilter = '';
        filterDTO.cityFilter = '';
        filterDTO.zipCodeFilter = '';
        return filterDTO;
    }
}
