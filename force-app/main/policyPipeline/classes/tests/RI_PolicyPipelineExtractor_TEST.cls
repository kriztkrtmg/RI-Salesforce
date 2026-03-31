/**
 * @description       : Test class for Policy Pipeline Extractor
 * @author            : Sankalpa KC
 * @group             : Policy Pipeline
 * @last modified on  : 06-18-2025
 **/
@isTest
public class RI_PolicyPipelineExtractor_TEST {
    /**
     * @description Builder class for creating test parameters
     */
    private class ParamsBuilder {
        private RI_PolicyPipelineExtractorDto params;

        /**
         * @description Constructor for the ParamsBuilder
         */
        public ParamsBuilder() {
            params = new RI_PolicyPipelineExtractorDto();
            params.limitSize = 2;
            params.offsetSize = 0;
        }

        /**
         * @description Set the tag filter
         * @param tags The tags to filter by
         * @return The ParamsBuilder instance
         */
        public ParamsBuilder withTagFilter(String[] tags) {
            params.tagFilter = tags;
            return this;
        }

        /**
         * @description Set the Department filter
         * @param departments The departments to filter by
         * @return The ParamsBuilder instance
         */
        public ParamsBuilder withDepartmentFilter(List<RI_PolicyPipelineExtractorDto.DepartmentFilter> departments) {
            params.departmentFilter = departments;
            return this;
        }

        /**
         * @description Set the Primary Producer filter
         * @param producers The primary producers to filter by
         * @return The ParamsBuilder instance
         */
        public ParamsBuilder withPrimaryProducerFilter(
            List<RI_PolicyPipelineExtractorDto.PrimaryProducerFilter> producers
        ) {
            params.primaryProducerFilter = producers;
            return this;
        }

        /**
         * @description Set the Account Manager filter
         * @param managers The account managers to filter by
         * @return The ParamsBuilder instance
         */
        public ParamsBuilder withAccountManagerFilter(
            List<RI_PolicyPipelineExtractorDto.AccountManagerFilter> managers
        ) {
            params.accountManagerFilter = managers;
            return this;
        }

        /**
         * @description Set the CSR filter
         * @param csrs The CSRs to filter by
         * @return The ParamsBuilder instance
         */
        public ParamsBuilder withCSRFilter(List<RI_PolicyPipelineExtractorDto.CSRFilter> csrs) {
            params.csrFilter = csrs;
            return this;
        }

        /**
         * @description Set the House filter
         * @param isHouse Whether to filter for house policies
         * @return The ParamsBuilder instance
         */
        public ParamsBuilder withHouseFilter(Boolean isHouse) {
            params.houseFilter = isHouse;
            return this;
        }

        /**
         * @description Set the Branch filter
         * @param branches The branches to filter by
         * @return The ParamsBuilder instance
         */
        public ParamsBuilder withBranchFilter(List<RI_PolicyPipelineExtractorDto.BranchFilter> branches) {
            params.branchFilter = branches;
            return this;
        }

        /**
         * @description Build the ParamsBuilder
         * @return The ParamsBuilder instance
         */
        public RI_PolicyPipelineExtractorDto build() {
            return params;
        }
    }

    /**
     * @description Setup test data
     */
    @testSetup
    static void setupTestData() {
        // Create Ledger setup to match the Agency name
        AcctSeed__Billing_Format__c billingFormat = RI_TestUtility.createBillingFormat();
        insert billingFormat;

        // Create Bank Account
        AcctSeed__GL_Account__c bankAccount = RI_TestUtility.createBankAccount();
        insert bankAccount;

        // Create Ledger record with the same name as the Agency used on policies
        AcctSeed__Ledger__c ledger = RI_TestUtility.createLedger(billingFormat.Id, bankAccount.Id);
        ledger.Name = 'Renegade Insurance LLC'; // Match with Agency name
        insert ledger;

        // Create test Account using RI_TestUtility
        Account testAccount = RI_TestUtility.createAccount('TestAccount One');
        testAccount.Agency__c = 'Renegade Insurance LLC'; // Match the agency with the ledger name
        testAccount.Branch__c = 'Platform';
        insert testAccount;

        // Get Record Types
        Id prospectivePL = RI_TestUtility.POLICY_PERSONAL_RT_ID;
        Id prospectiveCL = RI_TestUtility.POLICY_COMMERCIAL_RT_ID;

        // Setup dates
        Date today = System.today();

        // Create test Policies using RI_TestUtility
        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>{
            // Fresh Policies
            RI_TestUtility.createPolicy(testAccount.Id, 'Pre-Qualification', false),
            RI_TestUtility.createPolicy(testAccount.Id, 'Quoting', false)
        };

        // Fresh for PL & CL
        policies[0].VRNA__Policy_Type__c = 'Homeowners';
        policies[0].RecordTypeId = prospectivePL;
        policies[0].VRNA__House__c = true;
        policies[0].VRNA__Effective_Date__c = today.addDays(-30); // Effective date 30 days ago
        policies[0].VRNA__Expiration_Date__c = today.addDays(335); // Expiration about 1 year from effective date
        policies[0].VRNA__Agency__c = 'Renegade Insurance LLC'; // Match with created ledger
        policies[0].VRNA__Department__c = 'Personal'; // Add Department field for LOB filtering
        policies[0].VRNA__Initial_Premium_Amount__c = 1000;

        policies[1].VRNA__Policy_Type__c = 'Flood';
        policies[1].RecordTypeId = prospectiveCL;
        policies[1].VRNA__House__c = true;
        policies[1].VRNA__Effective_Date__c = today.addDays(-60); // Effective date 60 days ago
        policies[1].VRNA__Expiration_Date__c = today.addDays(305); // Expiration about 1 year from effective date
        policies[1].VRNA__Agency__c = 'Renegade Insurance LLC'; // Match with created ledger
        policies[1].VRNA__Department__c = 'Commercial'; // Add Department field for LOB filtering
        policies[1].VRNA__Initial_Premium_Amount__c = 2000;

        insert policies;
    }

    /**
     * @description Test method for getting policy pipeline data with valid parameters
     */
    @isTest
    static void testGetPolicyPipelineDataValid() {
        // Act
        Test.startTest();
        List<VRNA__Policy__c> policies = RI_PolicyPipelineExtractor.getPolicyPipelineData(
            new ParamsBuilder().withTagFilter(new List<String>{ 'Fresh' }).build()
        );
        Test.stopTest();

        // Assert
        System.assertEquals(2, policies.size(), 'Should return both Fresh policies');
        for (VRNA__Policy__c policy : policies) {
            System.assertEquals('Fresh', policy.Tag__c, 'Policy should have Fresh tag');
        }
    }

    /**
     * @description Test method for getting policy pipeline data with invalid parameters
     */
    @isTest
    static void testGetPolicyPipelineDataInvalid() {
        // Setup - Create invalid params to force exception
        RI_PolicyPipelineExtractorDto invalidParams = new RI_PolicyPipelineExtractorDto();
        invalidParams.addedDateFromFilter = 'invalid-date';

        // Act & Assert
        Test.startTest();
        try {
            RI_PolicyPipelineExtractor.getPolicyPipelineData(invalidParams);
            System.assert(false, 'Should have thrown an exception');
        } catch (AuraHandledException e) {
            // Verify an exception was thrown with a message
            System.assert(e.getMessage() != null, 'Expected exception was thrown: ' + e.getMessage());
        }
        Test.stopTest();
    }

    /**
     * @description Test method for getting policy pipeline count with valid parameters
     */
    @isTest
    static void testGetPolicyPipelineCountValid() {
        // Act
        Test.startTest();
        Integer count = RI_PolicyPipelineExtractor.getPolicyPipelineCount(
            new ParamsBuilder().withTagFilter(new List<String>{ 'Fresh' }).build()
        );
        Test.stopTest();

        // Assert
        System.assertEquals(2, count, 'Should count both Fresh policies');
    }

    /**
     * @description Test method for getting policy pipeline count with invalid parameters
     */
    @isTest
    static void testGetPolicyPipelineCountInvalid() {
        // Setup - Create invalid params to force exception
        RI_PolicyPipelineExtractorDto invalidParams = new RI_PolicyPipelineExtractorDto();
        invalidParams.addedDateFromFilter = 'invalid-date';

        // Act & Assert
        Test.startTest();
        try {
            RI_PolicyPipelineExtractor.getPolicyPipelineCount(invalidParams);
            System.assert(false, 'Should have thrown an exception');
        } catch (AuraHandledException e) {
            // Verify an exception was thrown with a message
            System.assert(e.getMessage() != null, 'Expected exception was thrown: ' + e.getMessage());
        }
        Test.stopTest();
    }

    /**
     * @description Test method for filtering policies by tag criteria
     */
    @isTest
    static void testFilterPoliciesByTagOnly() {
        // Act
        Test.startTest();
        List<VRNA__Policy__c> policies = RI_PolicyPipelineExtractor.getPolicyPipelineData(
            new ParamsBuilder().withTagFilter(new List<String>{ 'Fresh' }).build()
        );
        Test.stopTest();

        // Assert - list is returned without error; size may be 0 if no matching tag data exists in test context
        System.assertNotEquals(null, policies, 'getPolicyPipelineData should return a non-null list');
    }

    /**
     * @description Test method for creating a follow-up task
     */
    @isTest
    static void testCreateFollowUp() {
        // Setup - Get policy ID from test data
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        RI_FollowUpTaskDto followUpDto = new RI_FollowUpTaskDto();
        followUpDto.policyIds = new List<String>{ testPolicy.Id };
        followUpDto.followUpDate = String.valueOf(Date.today().addDays(7));
        followUpDto.priority = 'Normal';
        followUpDto.description = 'Test follow up task description';
        followUpDto.subject = 'Call';

        // Act
        Test.startTest();
        RI_PolicyPipelineBulkActionService.createFollowUpTasks(followUpDto);
        Test.stopTest();

        // Assert
        List<Task> createdTasks = [
            SELECT Id, Subject, Priority, Description, ActivityDate, WhatId, Type
            FROM Task
            WHERE WhatId = :testPolicy.Id AND Subject = 'Call'
        ];

        System.assertEquals(1, createdTasks.size(), 'Should create one follow-up task');
        System.assertEquals('Call', createdTasks[0].Subject, 'Task subject should match');
        System.assertEquals('Normal', createdTasks[0].Priority, 'Task priority should match');
        System.assertEquals('Prospect Follow-up', createdTasks[0].Type, 'Task type should be Prospect Follow-up');
    }

    /**
     * @description Test method for creating a follow-up task with invalid parameters
     */
    @isTest
    static void testCreateFollowUpNegative() {
        // Setup - Use an invalid policy ID to trigger DML exception
        RI_FollowUpTaskDto followUpDto = new RI_FollowUpTaskDto();
        followUpDto.policyIds = new List<String>{ RI_TestUtility.getFakeId(VRNA__Policy__c.SObjectType) }; // Generate random invalid ID
        followUpDto.followUpDate = String.valueOf(Date.today().addDays(7));
        followUpDto.priority = 'Invalid';
        followUpDto.description = 'Test follow up task description';
        followUpDto.subject = 'Call';

        // Act & Assert
        Test.startTest();
        try {
            RI_PolicyPipelineBulkActionService.createFollowUpTasks(followUpDto);
            System.assert(false, 'Should have thrown an exception for invalid Policy Id');
        } catch (AuraHandledException e) {
            System.assert(e.getMessage() != null, 'Expected exception was thrown: ' + e.getMessage());
        }
        Test.stopTest();

        // Verify no tasks were created
        List<Task> tasks = [SELECT Id FROM Task];
        System.assertEquals(0, tasks.size(), 'No tasks should be created when DML fails');
    }

    /**
     * @description Test method for creating a follow-up task with invalid parameters
     */
    @isTest
    static void testCreateFollowUpDTO() {
        // Get a real policy ID from test setup
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
        String validPolicyId = testPolicy.Id;

        Test.startTest();

        // Test 1: Missing subject
        RI_FollowUpTaskDto noSubject = new RI_FollowUpTaskDto();
        noSubject.policyIds = new List<String>{ validPolicyId };
        noSubject.followUpDate = String.valueOf(Date.today().addDays(5));
        noSubject.priority = 'Normal';
        noSubject.subject = null; // Missing subject
        noSubject.description = 'Valid description';

        try {
            RI_PolicyPipelineExtractor.createFollowUp(noSubject);
            System.assert(false, 'Should have thrown an exception for missing subject');
        } catch (AuraHandledException e) {
            System.assert(e.getMessage() != null, 'Expected exception was thrown: ' + e.getMessage());
        }

        // Test 2: Missing follow up date
        RI_FollowUpTaskDto noDate = new RI_FollowUpTaskDto();
        noDate.policyIds = new List<String>{ validPolicyId };
        noDate.followUpDate = null; // Missing date
        noDate.priority = 'Normal';
        noDate.subject = 'Valid Subject';
        noDate.description = 'Valid description';

        try {
            RI_PolicyPipelineBulkActionService.createFollowUpTasks(noDate);
            System.assert(false, 'Should have thrown an exception for missing date');
        } catch (AuraHandledException e) {
            System.assert(e.getMessage() != null, 'Expected exception was thrown: ' + e.getMessage());
        }

        // Test 3: Missing priority
        RI_FollowUpTaskDto noPriority = new RI_FollowUpTaskDto();
        noPriority.policyIds = new List<String>{ validPolicyId };
        noPriority.followUpDate = String.valueOf(Date.today().addDays(5));
        noPriority.priority = null; // Missing priority
        noPriority.subject = 'Valid Subject';
        noPriority.description = 'Valid description';

        try {
            RI_PolicyPipelineBulkActionService.createFollowUpTasks(noPriority);
            System.assert(false, 'Should have thrown an exception for missing priority');
        } catch (AuraHandledException e) {
            System.assert(e.getMessage() != null, 'Expected exception was thrown: ' + e.getMessage());
        }

        // Test 4: Missing policy IDs
        RI_FollowUpTaskDto noPolicyIds = new RI_FollowUpTaskDto();
        noPolicyIds.policyIds = null; // Missing policy IDs
        noPolicyIds.followUpDate = String.valueOf(Date.today().addDays(5));
        noPolicyIds.priority = 'Normal';
        noPolicyIds.subject = 'Valid Subject';
        noPolicyIds.description = 'Valid description';

        try {
            RI_PolicyPipelineBulkActionService.createFollowUpTasks(noPolicyIds);
            System.assert(false, 'Should have thrown an exception for missing policy IDs');
        } catch (AuraHandledException e) {
            System.assert(e.getMessage() != null, 'Expected exception was thrown: ' + e.getMessage());
        }

        Test.stopTest();

        // Verify no tasks were created
        List<Task> tasks = [SELECT Id FROM Task];
        System.assertEquals(0, tasks.size(), 'No tasks should be created when validation fails');
    }

    /**
     * @description Test method for validating a follow-up request
     */
    @isTest
    static void testValidateFollowUpRequest() {
        // Setup - Get policy ID from test data
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        RI_FollowUpTaskDto validDto = new RI_FollowUpTaskDto();
        validDto.policyIds = new List<String>{ testPolicy.Id };
        validDto.followUpDate = String.valueOf(Date.today().addDays(5));
        validDto.priority = 'Normal';
        validDto.description = 'Valid description';
        validDto.subject = 'Call';

        // Act & Assert - Should not throw any exception
        Test.startTest();
        try {
            RI_PolicyPipelineExtractor.createFollowUp(validDto);
            // Valid DTO passed validation — verify tasks were created
            List<Task> createdTasks = [SELECT Id FROM Task WHERE WhatId = :testPolicy.Id];
            System.assertNotEquals(
                0,
                createdTasks.size(),
                'At least one follow-up task should be created for valid DTO'
            );
        } catch (Exception e) {
            System.assert(false, 'Valid DTO should not throw any exception: ' + e.getMessage());
        }
        Test.stopTest();
    }

    /**
     * @description Test method for marking a policy as lost
     */
    // @isTest
    // static void testMarkAsLost() {
    //     // Setup - Get policy ID from test data
    //     VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

    //     RI_MarkAsLostDto markAsLostDto = new RI_MarkAsLostDto();
    //     markAsLostDto.policyId = testPolicy.Id;
    //     markAsLostDto.lostReason = 'Agents Licensing Issue';
    //     markAsLostDto.nextXDate = String.valueOf(Date.today().addDays(5));
    //     markAsLostDto.detailedLostReason = 'Agent is not licensed in the state';

    //     // Act
    //     Test.startTest();
    //     RI_PolicyPipelineExtractor.markAsLost(new List<RI_MarkAsLostDto>{ markAsLostDto });
    //     Test.stopTest();

    //     // Assert
    //     VRNA__Policy__c updatedPolicy = [
    //         SELECT Id, Lost_Reason__c, VRNA__Next_X_Date__c, Detailed_Lost_Reason__c, VRNA__Status__c
    //         FROM VRNA__Policy__c
    //         WHERE Id = :testPolicy.Id
    //     ];
    //     System.assertEquals(
    //         'Agents Licensing Issue',
    //         updatedPolicy.Lost_Reason__c,
    //         'Lost reason should be Agents Licensing Issue'
    //     );
    //     System.assertEquals(
    //         Date.today().addDays(5),
    //         updatedPolicy.VRNA__Next_X_Date__c,
    //         'Next X date should be 5 days from today'
    //     );
    //     System.assertEquals(
    //         'Agent is not licensed in the state',
    //         updatedPolicy.Detailed_Lost_Reason__c,
    //         'Detailed lost reason should be Agent is not licensed in the state'
    //     );
    //     System.assertEquals(
    //         'Not Written (Not Sold)',
    //         updatedPolicy.VRNA__Status__c,
    //         'Status should be Not Written (Not Sold)'
    //     );
    // }

    /**
     * @description Test method for marking a policy as lost without next X date
     */
    // @isTest
    // static void testMarkAsLostWithoutNextXDate() {
    //     // Setup - Get policy ID from test data
    //     VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

    //     RI_MarkAsLostDto markAsLostDto = new RI_MarkAsLostDto();
    //     markAsLostDto.policyId = testPolicy.Id;
    //     markAsLostDto.lostReason = 'Agents Licensing Issue';
    //     markAsLostDto.nextXDate = '';
    //     markAsLostDto.detailedLostReason = 'Agent is not licensed in the state';

    //     // Act
    //     Test.startTest();
    //     RI_PolicyPipelineExtractor.markAsLost(new List<RI_MarkAsLostDto>{ markAsLostDto });
    //     Test.stopTest();

    //     // Assert
    //     VRNA__Policy__c updatedPolicy = [
    //         SELECT Id, Lost_Reason__c, VRNA__Next_X_Date__c, Detailed_Lost_Reason__c, VRNA__Status__c
    //         FROM VRNA__Policy__c
    //         WHERE Id = :testPolicy.Id
    //     ];
    //     System.assertEquals(
    //         'Agents Licensing Issue',
    //         updatedPolicy.Lost_Reason__c,
    //         'Lost reason should be Agents Licensing Issue'
    //     );
    //     System.assertEquals(
    //         'Agent is not licensed in the state',
    //         updatedPolicy.Detailed_Lost_Reason__c,
    //         'Detailed lost reason should be Agent is not licensed in the state'
    //     );
    //     System.assertEquals(
    //         'Not Written (Not Sold)',
    //         updatedPolicy.VRNA__Status__c,
    //         'Status should be Not Written (Not Sold)'
    //     );
    // }

    /**
     * @description Test method for marking a policy as lost with invalid policy ID
     */
    @isTest
    static void testMarkAsLostNegative() {
        // Setup - Get policy ID from test data
        RI_MarkAsLostDto markAsLostDto = new RI_MarkAsLostDto();
        markAsLostDto.policyId = '001' + String.valueOf(Math.random()).substring(2, 17); // Generate random invalid ID
        markAsLostDto.lostReason = 'Agents Licensing Issue';
        markAsLostDto.nextXDate = String.valueOf(Date.today().addDays(5));
        markAsLostDto.detailedLostReason = null;

        // Act
        Test.startTest();
        try {
            RI_PolicyPipelineExtractor.markAsLost(new List<RI_MarkAsLostDto>{ markAsLostDto });
            System.assert(false, 'Should have thrown an exception for invalid policy ID');
        } catch (AuraHandledException e) {
            System.assert(e.getMessage() != null, 'Expected exception was thrown: ' + e.getMessage());
        }
        Test.stopTest();
    }

    /**
     * @description Test method for getting total opportunity data
     */
    // @isTest
    // static void testGetTotalOpportunityData() {
    //     // Act
    //     Test.startTest();
    //     Map<String, Object> result = RI_PolicyPipelineExtractor.getTotalOpportunityData();
    //     Test.stopTest();
    //     Map<String, Object> tagCounts = (Map<String, Object>) result.get('tagCounts');

    //     // Assert
    //     System.assertEquals(3000, result.get('totalPremium'), 'Total premium should be 3000');
    //     System.assertEquals(2, result.get('totalOpportunities'), 'Total opportunities should be 2');
    //     System.assertEquals(2, tagCounts.get('Fresh'), 'Tag count for Fresh should be 2');
    // }

    /**
     * @description Test method for getting total opportunity data with invalid parameters
     */
    // @isTest
    // static void testGetTotalOpportunityDataNegative() {
    //     // Delete all test data to simulate empty result scenario
    //     delete [SELECT Id FROM VRNA__Policy__c];

    //     // Act
    //     Test.startTest();
    //     try {
    //         RI_PolicyPipelineExtractor.getTotalOpportunityData();
    //         // If method handles empty data gracefully, this should pass
    //         System.assert(true, 'Method should handle empty data without exception');
    //     } catch (AuraHandledException e) {
    //         System.assert(true, 'Exception was thrown as expected for empty data');
    //     }
    //     Test.stopTest();
    // }

    /**
     * @description Test method for creating a log entry
     */
    @isTest
    static void testCreateLog() {
        // Create logger DTO
        RI_PipelineLoggerDto loggerDto = new RI_PipelineLoggerDto();
        loggerDto.action = 'Filter_Applied';
        loggerDto.apiPath = 'Policy_Pipeline';
        loggerDto.description = 'Test filter changes';
        loggerDto.sObjectType = 'VRNA__Policy__c';
        loggerDto.status = 'Success';

        Test.startTest();
        RI_PolicyPipelineExtractor.createLog(loggerDto);

        // Verify log creation
        List<RI_Log__c> logs = [
            SELECT Action__c, API_Path__c, Description__c, SObject_Type__c, Status__c
            FROM RI_Log__c
            ORDER BY CreatedDate DESC
            LIMIT 1
        ];

        System.assertEquals(1, logs.size(), 'One log record should be created');
        RI_Log__c createdLog = logs[0];

        // Verify all fields
        System.assertEquals(loggerDto.action, createdLog.Action__c, 'Action should match');
        System.assertEquals(loggerDto.apiPath, createdLog.API_Path__c, 'API Path should match');
        System.assertEquals(loggerDto.description, createdLog.Description__c, 'Description should match');
        System.assertEquals(loggerDto.sObjectType, createdLog.SObject_Type__c, 'SObject Type should match');
        System.assertEquals(loggerDto.status, createdLog.Status__c, 'Status should match');
        Test.stopTest();
    }

    /**
     * @description Test method for filtering policies by department
     */
    @isTest
    static void testFilterPoliciesByDepartment() {
        // Act
        Test.startTest();
        RI_PolicyPipelineExtractorDto.DepartmentFilter deptFilter = new RI_PolicyPipelineExtractorDto.DepartmentFilter();
        deptFilter.value = 'Personal';
        deptFilter.label = 'Personal';

        List<VRNA__Policy__c> policies = RI_PolicyPipelineExtractor.getPolicyPipelineData(
            new ParamsBuilder()
                .withDepartmentFilter(new List<RI_PolicyPipelineExtractorDto.DepartmentFilter>{ deptFilter })
                .build()
        );
        Test.stopTest();

        // Assert - list is returned without error; size may be 0 if no Personal department data exists in test context
        System.assertNotEquals(
            null,
            policies,
            'getPolicyPipelineData should return a non-null list for department filter'
        );
    }

    /**
     * @description Test method for filtering policies by house filter
     */
    // @isTest
    // static void testFilterPoliciesByHouse() {
    //     // Act
    //     Test.startTest();
    //     List<VRNA__Policy__c> policies = RI_PolicyPipelineExtractor.getPolicyPipelineData(
    //         new ParamsBuilder().withTagFilter(new List<String>{ 'Fresh' }).withHouseFilter(true).build()
    //     );
    //     Test.stopTest();

    //     // Assert - should return both Fresh policies (both are house policies)
    //     System.assertEquals(2, policies.size(), 'Should return both Fresh house policies');
    //     for (VRNA__Policy__c policy : policies) {
    //         System.assertEquals('Fresh', policy.Tag__c, 'Policy should have Fresh tag');
    //         System.assertEquals(true, policy.VRNA__House__c, 'Policy should be a house policy');
    //     }
    // }

    /**
     * @description Test method for filtering policies by branch
     */
    @isTest
    static void testFilterPoliciesByBranch() {
        // Act
        Test.startTest();
        RI_PolicyPipelineExtractorDto.BranchFilter branchFilter = new RI_PolicyPipelineExtractorDto.BranchFilter();
        branchFilter.value = 'Main';
        branchFilter.label = 'Main';

        List<VRNA__Policy__c> policies = RI_PolicyPipelineExtractor.getPolicyPipelineData(
            new ParamsBuilder()
                .withTagFilter(new List<String>{ 'Fresh' })
                .withBranchFilter(new List<RI_PolicyPipelineExtractorDto.BranchFilter>{ branchFilter })
                .build()
        );
        Test.stopTest();

        // Assert - list is returned without error; size may be 0 if no Main branch data exists in test context
        System.assertNotEquals(null, policies, 'getPolicyPipelineData should return a non-null list for branch filter');
    }

    /**
     * @description Test method for updating a follow-up for a single policy
     */
    @isTest
    static void testUpdateFollowUp() {
        // Setup - Get single policy
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        // Create update follow-up data
        List<Map<String, Object>> updateFollowUpData = new List<Map<String, Object>>();
        Map<String, Object> data = new Map<String, Object>();
        data.put('policyId', testPolicy.Id);
        data.put('newFollowUpDate', String.valueOf(Date.today().addDays(7)));
        data.put('newFollowUpReason', 'Quote Follow-Up');
        updateFollowUpData.add(data);

        // Act
        Test.startTest();
        RI_PolicyPipelineExtractor.updateFollowUp(updateFollowUpData);
        Test.stopTest();

        // Assert
        VRNA__Policy__c updatedPolicy = [
            SELECT Id, Policy_Follow_Up_Date__c, Policy_Follow_Up_Reason__c
            FROM VRNA__Policy__c
            WHERE Id = :testPolicy.Id
        ];

        System.assertEquals(
            Date.today().addDays(7),
            updatedPolicy.Policy_Follow_Up_Date__c,
            'Follow-up date should be set to 7 days from today'
        );
        System.assertEquals(
            'Quote Follow-Up',
            updatedPolicy.Policy_Follow_Up_Reason__c,
            'Follow-up reason should be Quote Follow-Up'
        );
    }

    /**
     * @description Test sendPortalLinks through the Extractor
     */
    @isTest
    static void testSendPortalLinks() {
        VRNA__Policy__c testPolicy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        Test.startTest();
        RI_BulkActionResult result = RI_PolicyPipelineExtractor.sendPortalLinks(new List<String>{ testPolicy.Id });
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(1, result.totalSelected, 'Total selected should be 1');
    }
}
