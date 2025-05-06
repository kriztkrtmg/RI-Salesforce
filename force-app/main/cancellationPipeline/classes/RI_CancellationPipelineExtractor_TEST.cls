/**
 * @description       : Test class for Cancellation Pipeline Extractor
 * @author            : Sankalpa KC
 * @group             : Cancellation Pipeline
 * @last modified on  : 05-06-2025
 * @last modified by  : Sankalpa KC
**/
@isTest
public class RI_CancellationPipelineExtractor_TEST {
    private static final String FRESH_TAG = 'Fresh';
    private static final String CROSS_SELL_TAG = 'Cross-sell';
    private static final String WIN_BACK_TAG = 'Win-back';
    
    @testSetup
    static void setupTestData() {
        // Create test Account using RI_TestUtility
        Account testAccount = RI_TestUtility.createAccount('TestAccount One');
        insert testAccount;

        // Get Record Types
        Id prospectivePL = RI_TestUtility.POLICY_PERSONAL_RT_ID;
        Id prospectiveCL = RI_TestUtility.POLICY_COMMERCIAL_RT_ID;

        // Create test Policies using RI_TestUtility
        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>{
            
            // Fresh Policies
            RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false),
            RI_TestUtility.createPolicy(testAccount.Id, 'Quoting', false),

            // Cross-sell Policies  
            RI_TestUtility.createPolicy(testAccount.Id, 'Submission to Carrier(s)', false),
            RI_TestUtility.createPolicy(testAccount.Id, 'Proposal', false),

            // Win-back Policies
            RI_TestUtility.createPolicy(testAccount.Id, 'Not Written (Not Sold)', false),
            RI_TestUtility.createPolicy(testAccount.Id, 'Not Written (Not Sold)', false)
        };

        // Update additional fields for policies

        // Fresh for PL & CL
        policies[0].VRNA__Policy_Type__c = 'Homeowners';
        policies[0].RecordTypeId = prospectivePL;
        policies[0].VRNA__House__c = true;
		policies[0].VRNA__Expiration_Date__c = System.today().addDays(10);

        policies[1].VRNA__Policy_Type__c = 'Flood';
        policies[1].RecordTypeId = prospectiveCL;
        policies[1].VRNA__House__c = true;
		policies[1].VRNA__Expiration_Date__c = System.today().addDays(10);


        // Cross-sell for PL & CL
        policies[2].VRNA__Policy_Type__c = 'Homeowners';
        policies[2].Cross_Sell__c = true;
        policies[2].RecordTypeId = prospectivePL;
        policies[2].VRNA__House__c = true;
		policies[2].VRNA__Expiration_Date__c = System.today().addDays(10);



        policies[3].VRNA__Policy_Type__c = 'Flood';
        policies[3].Cross_Sell__c = true;
        policies[3].RecordTypeId = prospectiveCL;
        policies[3].VRNA__House__c = true;
		policies[3].VRNA__Expiration_Date__c = System.today().addDays(10);



        // Win-back for PL & CL
        policies[4].VRNA__Policy_Type__c = 'Homeowners';
        policies[4].VRNA__Next_X_Date__c = System.today().addDays(5);
        policies[4].RecordTypeId = prospectivePL;
        policies[4].VRNA__House__c = true;
		policies[4].VRNA__Expiration_Date__c = System.today().addDays(10);
        policies[4].Lost_Reason__c = 'Failed Inspection';



        policies[5].VRNA__Policy_Type__c = 'Flood';
        policies[5].VRNA__Next_X_Date__c = System.today().addDays(5);
        policies[5].RecordTypeId = prospectiveCL;
        policies[5].VRNA__House__c = true;
		policies[5].VRNA__Expiration_Date__c = System.today().addDays(10);
        policies[5].Lost_Reason__c = 'Failed Inspection';



        insert policies;
    }
    
    /**
     * @description Creates a DTO with the specified parameters
     * @param limitSize The limit size for pagination
     * @param offsetSize The offset size for pagination
     * @param tagFilter The tag filter to apply, can be a single tag or null
     * @param searchTerm The search term to apply
     * @return RI_CancellationPipelineExtractorDto The populated DTO
     */
    private static RI_CancellationPipelineExtractorDto createParams(Integer limitSize, Integer offsetSize, String tagFilter, String searchTerm) {
        RI_CancellationPipelineExtractorDto params = new RI_CancellationPipelineExtractorDto();
        params.limitSize = limitSize;
        params.offsetSize = offsetSize;
        params.tagFilter = tagFilter != null ? new String[]{tagFilter} : null;
        params.searchTerm = searchTerm;
        return params;
    }

    @isTest
    static void testGetCancellationPipelineDataNoFilter() {
        // Act
        Test.startTest();
        List<VRNA__Policy__c> policies = RI_CancellationPipelineExtractor.getCancellationPipelineData(
            createParams(10, 0, null, null)
        );
        Test.stopTest();

        // Assert
        System.assertEquals(6, policies.size(), 'Should return all 6 policies when no filter is applied');
        
        // Verify Fresh policies
        Integer freshCount = 0;
        for(VRNA__Policy__c pol : policies) {
            if(pol.Tag__c == FRESH_TAG) 
            {
                freshCount++;
            }
        }
        System.assertEquals(2, freshCount, 'Should have 2 Fresh policies');

        // Verify Cross-sell policies
        Integer crossSellCount = 0;
        for(VRNA__Policy__c pol : policies) {
            if(pol.Tag__c == CROSS_SELL_TAG) 
            {
                crossSellCount++;
            }
        }
        System.assertEquals(2, crossSellCount, 'Should have 2 Cross-sell policies');

        // Verify Win-back policies
        Integer winBackCount = 0;
        for(VRNA__Policy__c pol : policies) {
            if(pol.Tag__c == WIN_BACK_TAG) 
            {
                winBackCount++;
            }
        }
        System.assertEquals(2, winBackCount, 'Should have 2 Win-back policies');
    }

    @isTest
    static void testGetCancellationPipelineDataWithFilter() {
        // Act
        Test.startTest();
        List<VRNA__Policy__c> freshPolicies = RI_CancellationPipelineExtractor.getCancellationPipelineData(
            createParams(10, 0, FRESH_TAG, null)
        );
        List<VRNA__Policy__c> crossSellPolicies = RI_CancellationPipelineExtractor.getCancellationPipelineData(
            createParams(10, 0, CROSS_SELL_TAG, null)
        );
        List<VRNA__Policy__c> winBackPolicies = RI_CancellationPipelineExtractor.getCancellationPipelineData(
            createParams(10, 0, WIN_BACK_TAG, null)
        );
        Test.stopTest();

        // Assert
        System.assertEquals(2, freshPolicies.size(), 'Should return 2 Fresh policies');
        for(VRNA__Policy__c pol : freshPolicies) {
            System.assertEquals(FRESH_TAG, pol.Tag__c, 'Policy should have Fresh tag');
        }
        
        System.assertEquals(2, crossSellPolicies.size(), 'Should return 2 Cross-sell policies');
        for(VRNA__Policy__c pol : crossSellPolicies) {
            System.assertEquals(CROSS_SELL_TAG, pol.Tag__c, 'Policy should have Cross-sell tag');
        }

        System.assertEquals(2, winBackPolicies.size(), 'Should return 2 Win-back policies');
        for(VRNA__Policy__c pol : winBackPolicies) {
            System.assertEquals(WIN_BACK_TAG, pol.Tag__c, 'Policy should have Win-back tag');
        }
    }

    @isTest
    static void testGetCancellationPipelineDataPagination() {
        // Act
        Test.startTest();
        List<VRNA__Policy__c> firstPage = RI_CancellationPipelineExtractor.getCancellationPipelineData(
            createParams(3, 0, null, null)
        );
        List<VRNA__Policy__c> secondPage = RI_CancellationPipelineExtractor.getCancellationPipelineData(
            createParams(3, 3, null, null)
        );
        Test.stopTest();

        // Assert
        System.assertEquals(3, firstPage.size(), 'First page should return 3 policies');
        System.assertEquals(3, secondPage.size(), 'Second page should return 3 policies');
        
        // Verify no duplicate policies between pages
        Set<Id> firstPageIds = new Set<Id>();
        for(VRNA__Policy__c pol : firstPage) {
            firstPageIds.add(pol.Id);
        }
        for(VRNA__Policy__c pol : secondPage) {
            System.assert(!firstPageIds.contains(pol.Id), 'Policies should not repeat across pages');
        }
    }

    @isTest
    static void testGetCancellationPipelineCount() {
        // Act
        Test.startTest();
        
        // Create count DTO with no filters
        RI_CancellationPipelineExtractorDto nullParams = new RI_CancellationPipelineExtractorDto();
        Integer totalCount = RI_CancellationPipelineExtractor.getCancellationPipelineCount(nullParams);
        
        // Create count DTO with Fresh tag filter
        RI_CancellationPipelineExtractorDto freshParams = new RI_CancellationPipelineExtractorDto();
        freshParams.tagFilter = new String[]{FRESH_TAG};
        Integer freshCount = RI_CancellationPipelineExtractor.getCancellationPipelineCount(freshParams);
        
        // Create count DTO with Cross-sell tag filter
        RI_CancellationPipelineExtractorDto crossSellParams = new RI_CancellationPipelineExtractorDto();
        crossSellParams.tagFilter = new String[]{CROSS_SELL_TAG};
        Integer crossSellCount = RI_CancellationPipelineExtractor.getCancellationPipelineCount(crossSellParams);
        
        // Create count DTO with Win-back tag filter
        RI_CancellationPipelineExtractorDto winBackParams = new RI_CancellationPipelineExtractorDto();
        winBackParams.tagFilter = new String[]{WIN_BACK_TAG};
        Integer winBackCount = RI_CancellationPipelineExtractor.getCancellationPipelineCount(winBackParams);
        
        Test.stopTest();

        // Assert
        System.assertEquals(6, totalCount, 'Total count should be 6 when no filter is applied');
        System.assertEquals(2, freshCount, 'Fresh policy count should be 2');
        System.assertEquals(2, crossSellCount, 'Cross-sell policy count should be 2');
        System.assertEquals(2, winBackCount, 'Win-back policy count should be 2');
    }

    @isTest
    static void testInvalidTagFilter() {
        // Act
        Test.startTest();
        
        // Create DTO with invalid tag filter for policies
        List<VRNA__Policy__c> policies = RI_CancellationPipelineExtractor.getCancellationPipelineData(
            createParams(10, 0, 'InvalidTag', null)
        );
        
        // Create count DTO with invalid tag filter
        RI_CancellationPipelineExtractorDto invalidTagParams = new RI_CancellationPipelineExtractorDto();
        invalidTagParams.tagFilter = new String[]{'InvalidTag'};
        Integer count = RI_CancellationPipelineExtractor.getCancellationPipelineCount(invalidTagParams);
        
        Test.stopTest();

        // Assert
        System.assertEquals(0, policies.size(), 'Should return empty list for invalid tag');
        System.assertEquals(0, count, 'Count should be 0 for invalid tag');
    }

    @isTest
    static void testOrderPoliciesByTag() {
        // Arrange
        List<VRNA__Policy__c> unorderedPolicies = [
            SELECT Id, Tag__c 
            FROM VRNA__Policy__c 
            ORDER BY CreatedDate DESC
        ];

        // Act
        Test.startTest();
        List<VRNA__Policy__c> orderedPolicies = RI_CancellationPipelineUtils.orderPoliciesByTag(unorderedPolicies);
        Test.stopTest();

        // Assert
        System.assertEquals(6, orderedPolicies.size(), 'Should return all policies');
        
        // Verify ordering: Fresh -> Cross-sell -> Win-back
        Integer currentIndex = 0;
        for(Integer i = 0; i < 2; i++) {
            System.assertEquals(FRESH_TAG, orderedPolicies[currentIndex++].Tag__c, 'Should be Fresh policy');
        }
        for(Integer i = 0; i < 2; i++) {
            System.assertEquals(CROSS_SELL_TAG, orderedPolicies[currentIndex++].Tag__c, 'Should be Cross-sell policy');
        }
        for(Integer i = 0; i < 2; i++) {
            System.assertEquals(WIN_BACK_TAG, orderedPolicies[currentIndex++].Tag__c, 'Should be Win-back policy');
        }
    }

    @isTest
    static void testMultipleTagFilters() {
        // Act
        Test.startTest();
        
        // Create extractor DTO with multiple tag filters
        RI_CancellationPipelineExtractorDto params = new RI_CancellationPipelineExtractorDto();
        params.limitSize = 10;
        params.offsetSize = 0;
        params.tagFilter = new String[]{FRESH_TAG, CROSS_SELL_TAG};
        List<VRNA__Policy__c> policies = RI_CancellationPipelineExtractor.getCancellationPipelineData(params);
        
        // Create count DTO with multiple tag filters
        RI_CancellationPipelineExtractorDto countParams = new RI_CancellationPipelineExtractorDto();
        countParams.tagFilter = new String[]{FRESH_TAG, CROSS_SELL_TAG};
        Integer count = RI_CancellationPipelineExtractor.getCancellationPipelineCount(countParams);
        
        Test.stopTest();

        // Assert
        System.assertEquals(4, policies.size(), 'Should return policies with Fresh and Cross-sell tags');
        System.assertEquals(4, count, 'Count should match the number of Fresh and Cross-sell policies');
        
        // Verify only Fresh and Cross-sell policies are returned
        for(VRNA__Policy__c pol : policies) {
            System.assert(pol.Tag__c == FRESH_TAG || pol.Tag__c == CROSS_SELL_TAG, 'Policy should have either Fresh or Cross-sell tag');
        }
    }
}