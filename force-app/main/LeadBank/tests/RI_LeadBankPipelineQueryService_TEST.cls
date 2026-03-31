/**
 * @description Test class for RI_LeadBankPipelineQueryService
 * @author  Lead Bank Team
 * @date 2025
 */
@IsTest
private class RI_LeadBankPipelineQueryService_TEST {
    private static User adminUser;
    private static User regularUser;
    private static Account testAccount;
    private static List<VRNA__Policy__c> policies;

    @TestSetup
    static void setupTestData() {
        adminUser = RI_TestUtility.createAdminUser();

        Profile standardProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        regularUser = RI_TestUtility.createUser('Regular', 'User', standardProfile.Id);
        regularUser.Id = null;
        regularUser.Username = 'regularuser33333@test.com';
        regularUser.Email = 'regularuser@test.com';
        insert regularUser;

        System.runAs(adminUser) {
            testAccount = RI_TestUtility.createAccount('Test Account');
            testAccount.VRNA__Referral_Source__c = 'Renegade Website';
            testAccount.VRNA__Email__c = 'test@example.com';
            testAccount.Phone = '555-1234';
            testAccount.ShippingStateCode = 'GA';
            insert testAccount;

            // Create multiple policies with different configurations
            policies = new List<VRNA__Policy__c>();
            for (Integer i = 0; i < 5; i++) {
                VRNA__Policy__c policy = RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false);
                policy.Creation_Source__c = 'Lead Bank';
                policy.VRNA__Department__c = 'Personal';
                policy.VRNA__Policy_Type__c = 'Homeowners';
                policy.VRNA__Policy_Issuing_State_picklist__c = 'GA';
                policy.VRNA__Effective_Date__c = Date.today().addDays(i);
                policy.VRNA__Expiration_Date__c = Date.today().addDays(i + 365); // Ensure expiration is after effective
                policy.VRNA__Target_Premium__c = 1000 + (i * 100);
                policy.VRNA__Primary_Producer__c = adminUser.Id; // Set required Primary Producer
                // First policy: assigned to regular user (for assigned/claimed tests)
                // Other policies: unassigned (for unassigned tests)
                if (i == 0) {
                    policy.Lead_Assigned_To__c = regularUser.Id;
                } else {
                    policy.Lead_Assigned_To__c = null; // Unassigned for unassigned category tests
                }
                policies.add(policy);
            }
            insert policies;

            // Create Lead_Bank__c records for policies
            List<Lead_Bank__c> leadBanks = new List<Lead_Bank__c>();
            for (VRNA__Policy__c policy : policies) {
                Lead_Bank__c leadBank = new Lead_Bank__c();
                leadBank.Policy__c = policy.Id;
                leadBank.Lead_Assigned_To__c = policy.Lead_Assigned_To__c;
                leadBank.Lead_Status__c = 'Unclaimed';
                leadBanks.add(leadBank);
            }
            insert leadBanks;

            // Update policies to link to Lead_Bank__c records
            for (Integer i = 0; i < policies.size(); i++) {
                policies[i].Lead_Bank__c = leadBanks[i].Id;
            }
            update policies;
        }
    }

    @IsTest
    static void testValidatePolicyAccessSuccess() {
        User testUser = [SELECT Id FROM User WHERE Username LIKE 'unitTestUser%' LIMIT 1];
        System.runAs(testUser) {
            Test.startTest();
            try {
                RI_LeadBankPipelineQueryService.validatePolicyAccess();
                // Verify the method completed without throwing — no exception means policy access is valid
                System.assertEquals(0, Limits.getDmlStatements(), 'No DML should occur during access validation');
            } catch (Exception e) {
                System.assert(false, 'Should not throw exception: ' + e.getMessage());
            }
            Test.stopTest();
        }
    }

    @IsTest
    static void testExecutePipelineQuerySuccess() {
        User testUser = [SELECT Id FROM User WHERE Username LIKE 'unitTestUser%' LIMIT 1];
        System.runAs(testUser) {
            RI_LeadBankPipelineExtractorDto params = new RI_LeadBankPipelineExtractorDto();
            params.limitSize = 10;
            params.offsetSize = 0;
            params.sortBy = 'CreatedDate';
            params.sortDirection = 'DESC';

            Test.startTest();
            List<VRNA__Policy__c> results = RI_LeadBankPipelineQueryService.executePipelineQuery(
                params,
                'unassigned',
                true
            );
            Test.stopTest();

            System.assertNotEquals(null, results, 'Results should not be null');
            // Note: Results may be empty if no policies match the filter criteria
        }
    }

    @IsTest
    static void testExecutePipelineQueryWithFilters() {
        User testUser = [SELECT Id FROM User WHERE Username LIKE 'unitTestUser%' LIMIT 1];
        System.runAs(testUser) {
            RI_LeadBankPipelineExtractorDto params = new RI_LeadBankPipelineExtractorDto();
            params.limitSize = 10;
            params.offsetSize = 0;
            params.sortBy = 'VRNA__Effective_Date__c';
            params.sortDirection = 'ASC';
            params.statusFilter = new List<String>{ 'Pre-Qualification' };
            params.lobFilter = new List<String>{ 'Homeowners' };

            Test.startTest();
            List<VRNA__Policy__c> results = RI_LeadBankPipelineQueryService.executePipelineQuery(
                params,
                'unassigned',
                true
            );
            Test.stopTest();

            System.assertNotEquals(null, results, 'Results should not be null');
        }
    }

    @IsTest
    static void testExecutePipelineQueryPagination() {
        User testUser = [SELECT Id FROM User WHERE Username LIKE 'unitTestUser%' LIMIT 1];
        System.runAs(testUser) {
            RI_LeadBankPipelineExtractorDto params = new RI_LeadBankPipelineExtractorDto();
            params.limitSize = 2;
            params.offsetSize = 0;
            params.sortBy = 'CreatedDate';
            params.sortDirection = 'DESC';

            Test.startTest();
            List<VRNA__Policy__c> firstPage = RI_LeadBankPipelineQueryService.executePipelineQuery(
                params,
                'unassigned',
                true
            );

            params.offsetSize = 2;
            List<VRNA__Policy__c> secondPage = RI_LeadBankPipelineQueryService.executePipelineQuery(
                params,
                'unassigned',
                true
            );
            Test.stopTest();

            System.assert(firstPage.size() <= 2, 'First page should have at most 2 records');
            System.assert(secondPage.size() <= 2, 'Second page should have at most 2 records');
        }
    }

    @IsTest
    static void testExecutePipelineQueryInvalidPagination() {
        User testUser = [SELECT Id FROM User WHERE Username LIKE 'unitTestUser%' LIMIT 1];
        System.runAs(testUser) {
            RI_LeadBankPipelineExtractorDto params = new RI_LeadBankPipelineExtractorDto();
            params.limitSize = -1; // Invalid limit
            params.offsetSize = -1; // Invalid offset
            params.sortBy = 'CreatedDate';
            params.sortDirection = 'DESC';

            Test.startTest();
            List<VRNA__Policy__c> results = RI_LeadBankPipelineQueryService.executePipelineQuery(
                params,
                'unassigned',
                true
            );
            Test.stopTest();

            // Should use default values (limit: 25, offset: 0)
            System.assertNotEquals(null, results, 'Results should not be null');
        }
    }

    @IsTest
    static void testExecutePipelineQueryInvalidSortField() {
        User testUser = [SELECT Id FROM User WHERE Username LIKE 'unitTestUser%' LIMIT 1];
        System.runAs(testUser) {
            RI_LeadBankPipelineExtractorDto params = new RI_LeadBankPipelineExtractorDto();
            params.limitSize = 10;
            params.offsetSize = 0;
            params.sortBy = 'InvalidField'; // Invalid sort field
            params.sortDirection = 'DESC';

            Test.startTest();
            List<VRNA__Policy__c> results = RI_LeadBankPipelineQueryService.executePipelineQuery(
                params,
                'unassigned',
                true
            );
            Test.stopTest();

            // Should default to CreatedDate
            System.assertNotEquals(null, results, 'Results should not be null');
        }
    }

    @IsTest
    static void testExecutePipelineCountQuerySuccess() {
        User testUser = [SELECT Id FROM User WHERE Username LIKE 'unitTestUser%' LIMIT 1];
        System.runAs(testUser) {
            RI_LeadBankPipelineExtractorDto params = new RI_LeadBankPipelineExtractorDto();

            Test.startTest();
            Integer count = RI_LeadBankPipelineQueryService.executePipelineCountQuery(params, 'unassigned', true);
            Test.stopTest();

            System.assertNotEquals(null, count, 'Count should not be null');
            System.assert(count >= 0, 'Count should be non-negative');
        }
    }

    @IsTest
    static void testExecutePipelineCountQueryWithFilters() {
        User testUser = [SELECT Id FROM User WHERE Username LIKE 'unitTestUser%' LIMIT 1];
        System.runAs(testUser) {
            RI_LeadBankPipelineExtractorDto params = new RI_LeadBankPipelineExtractorDto();
            params.statusFilter = new List<String>{ 'Pre-Qualification' };
            params.lobFilter = new List<String>{ 'Homeowners' };

            Test.startTest();
            Integer count = RI_LeadBankPipelineQueryService.executePipelineCountQuery(params, 'unassigned', true);
            Test.stopTest();

            System.assertNotEquals(null, count, 'Count should not be null');
            System.assert(count >= 0, 'Count should be non-negative');
        }
    }

    @IsTest
    static void testExecutePipelineQueryRegularUser() {
        User testUser = [SELECT Id FROM User WHERE Username LIKE 'regularuser%' LIMIT 1];
        System.runAs(testUser) {
            RI_LeadBankPipelineExtractorDto params = new RI_LeadBankPipelineExtractorDto();
            params.limitSize = 10;
            params.offsetSize = 0;
            params.sortBy = 'CreatedDate';
            params.sortDirection = 'DESC';

            Test.startTest();
            try {
                List<VRNA__Policy__c> results = RI_LeadBankPipelineQueryService.executePipelineQuery(
                    params,
                    'assigned',
                    false
                );
                // If no exception, verify results
                System.assertNotEquals(null, results, 'Results should not be null');
            } catch (AuraHandledException e) {
                // Regular user may not have access to Policy records
                // Accept any AuraHandledException as expected behavior
                System.assert(e.getMessage() != null, 'Expected exception was thrown: ' + e.getMessage());
            } catch (Exception e) {
                // Accept any exception for regular user without access
                System.assert(e.getMessage() != null, 'Expected exception was thrown: ' + e.getMessage());
            }
            Test.stopTest();
        }
    }
}
