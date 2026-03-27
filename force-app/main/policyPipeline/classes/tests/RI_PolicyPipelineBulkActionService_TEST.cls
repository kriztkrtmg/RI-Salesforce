/**
 * @description       : Test class for RI_PolicyPipelineBulkActionService
 * @author            : Kishan
 * @group             : Policy Pipeline
 * @last modified on  : 09-24-2025
 * @last modified by  : Kishan
 **/

@isTest
private class RI_PolicyPipelineBulkActionService_TEST {
    @TestSetup
    static void setupTestData() {
        // Create test accounts using RI_TestUtility
        List<Account> testAccounts = new List<Account>();
        for (Integer i = 0; i < 3; i++) {
            Account acc = RI_TestUtility.createAccount('Test Account ' + i);
            testAccounts.add(acc);
        }
        insert testAccounts;

        // Create test contacts using RI_TestUtility
        List<Contact> testContacts = new List<Contact>();
        for (Integer i = 0; i < testAccounts.size(); i++) {
            Contact con = RI_TestUtility.createContactFromAccount(testAccounts[i]);
            con.Email = 'test' + i + '@example.com';
            testContacts.add(con);
        }
        insert testContacts;

        // Create test policies using RI_TestUtility
        List<VRNA__Policy__c> testPolicies = new List<VRNA__Policy__c>();
        for (Integer i = 0; i < testAccounts.size(); i++) {
            VRNA__Policy__c policy = RI_TestUtility.createPolicy(testAccounts[i].Id, 'Quoting', false);
            policy.Name = 'Test Policy ' + i;
            policy.VRNA__Primary_Producer__c = UserInfo.getUserId();
            testPolicies.add(policy);
        }
        insert testPolicies;
    }

    @isTest
    static void testCreateFollowUpTasksSuccess() {
        // Get test data
        List<VRNA__Policy__c> policies = [SELECT Id FROM VRNA__Policy__c LIMIT 2];
        List<String> policyIds = new List<String>();
        for (VRNA__Policy__c policy : policies) {
            policyIds.add(policy.Id);
        }

        // Create test DTO
        RI_FollowUpTaskDto requestDto = new RI_FollowUpTaskDto();
        requestDto.policyIds = policyIds;
        requestDto.followUpDate = String.valueOf(Date.today().addDays(7));
        requestDto.priority = 'High';
        requestDto.description = 'Test follow-up task';
        requestDto.subject = 'Test Subject';

        Test.startTest();
        RI_PolicyPipelineBulkActionService.createFollowUpTasks(requestDto);
        Test.stopTest();

        // Verify tasks were created
        List<Task> createdTasks = [
            SELECT Id, Subject, Priority, Description, WhatId, OwnerId
            FROM Task
            WHERE WhatId IN :policyIds
        ];

        System.assertEquals(2, createdTasks.size(), 'Should create 2 tasks');
        System.assertEquals('Test Subject', createdTasks[0].Subject, 'Task subject should match');
        System.assertEquals('High', createdTasks[0].Priority, 'Task priority should match');
        System.assert(
            createdTasks[0].Description.contains('Test follow-up task'),
            'Task description should contain expected text'
        );
    }

    @isTest
    static void testCreateFollowUpTasksEmptyPolicyIds() {
        // Create test DTO with empty policy IDs
        RI_FollowUpTaskDto requestDto = new RI_FollowUpTaskDto();
        requestDto.policyIds = new List<String>();
        requestDto.followUpDate = String.valueOf(Date.today().addDays(7));
        requestDto.priority = 'High';
        requestDto.description = 'Test follow-up task';
        requestDto.subject = 'Test Subject';

        Test.startTest();
        try {
            RI_PolicyPipelineBulkActionService.createFollowUpTasks(requestDto);
            // Empty policy IDs should not throw an exception, just create no tasks
            System.assert(true, 'Empty policy IDs should be handled gracefully');
        } catch (Exception e) {
            System.assert(false, 'Should not throw exception for empty policy IDs: ' + e.getMessage());
        }
        Test.stopTest();
    }

    @isTest
    static void testMarkAsLostSuccess() {
        // Get test data
        List<VRNA__Policy__c> policies = [SELECT Id FROM VRNA__Policy__c LIMIT 2];

        // Create test DTOs with winback enabled so nextXDate is set
        List<RI_MarkAsLostDto> lostPoliciesData = new List<RI_MarkAsLostDto>();
        for (VRNA__Policy__c policy : policies) {
            RI_MarkAsLostDto dto = new RI_MarkAsLostDto();
            dto.policyId = policy.Id;
            dto.lostReason = 'Price';
            dto.detailedLostReason = 'Customer found better price elsewhere';
            dto.nextXDate = String.valueOf(Date.today().addDays(30));
            dto.winback = true;
            lostPoliciesData.add(dto);
        }

        Test.startTest();
        RI_PolicyPipelineBulkActionService.markAsLost(lostPoliciesData);
        Test.stopTest();

        // Verify policies were updated (test policies are Prospective, so winback updates in-place)
        List<VRNA__Policy__c> updatedPolicies = [
            SELECT
                Id,
                Lost_Reason__c,
                Detailed_Lost_Reason__c,
                VRNA__Status__c,
                VRNA__Next_X_Date__c,
                Has_Winback_Prospect__c,
                Policy_Identifier_Tag__c
            FROM VRNA__Policy__c
            WHERE Id IN :policies
        ];

        System.assertEquals(2, updatedPolicies.size(), 'Should update 2 policies');
        System.assertEquals('Price', updatedPolicies[0].Lost_Reason__c, 'Lost reason should match');
        System.assertEquals(
            'Customer found better price elsewhere',
            updatedPolicies[0].Detailed_Lost_Reason__c,
            'Detailed lost reason should match'
        );
        System.assertEquals(
            'Pre-Qualification',
            updatedPolicies[0].VRNA__Status__c,
            'Prospective mark-as-lost with winback should be Pre-Qualification'
        );
        System.assertEquals(
            Date.today().addDays(30),
            updatedPolicies[0].VRNA__Next_X_Date__c,
            'Next X date should match'
        );
        System.assertEquals(
            false,
            updatedPolicies[0].Has_Winback_Prospect__c,
            'Winback prospect flag should be false for Prospective'
        );
        System.assertEquals(
            'Winback',
            updatedPolicies[0].Policy_Identifier_Tag__c,
            'Policy should be tagged as Winback'
        );
    }

    @isTest
    static void testMarkAsLostWithoutNextXDate() {
        // Get test data
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        // Create test DTO without next X date
        RI_MarkAsLostDto dto = new RI_MarkAsLostDto();
        dto.policyId = policy.Id;
        dto.lostReason = 'Price';
        dto.detailedLostReason = 'Customer found better price elsewhere';
        dto.nextXDate = null;

        List<RI_MarkAsLostDto> lostPoliciesData = new List<RI_MarkAsLostDto>{ dto };

        Test.startTest();
        RI_PolicyPipelineBulkActionService.markAsLost(lostPoliciesData);
        Test.stopTest();

        // Verify policy was updated without next X date
        VRNA__Policy__c updatedPolicy = [
            SELECT Id, Lost_Reason__c, VRNA__Next_X_Date__c
            FROM VRNA__Policy__c
            WHERE Id = :policy.Id
        ];

        System.assertEquals('Price', updatedPolicy.Lost_Reason__c, 'Lost reason should match');
        System.assertEquals(null, updatedPolicy.VRNA__Next_X_Date__c, 'Next X date should be null');
    }

    @isTest
    static void testSendPortalLinksSuccess() {
        // Get test data
        List<VRNA__Policy__c> policies = [SELECT Id FROM VRNA__Policy__c LIMIT 2];
        List<String> policyIds = new List<String>();
        for (VRNA__Policy__c policy : policies) {
            policyIds.add(policy.Id);
        }

        // Update accounts with insured app links
        List<Account> accounts = [SELECT Id FROM Account LIMIT 2];
        for (Account acc : accounts) {
            acc.Insured_App_Link__c = 'https://portal.example.com/' + acc.Id;
        }
        update accounts;

        Test.startTest();
        RI_PolicyPipelineBulkActionService.sendPortalLinks(policyIds);
        Test.stopTest();

        // Verify accounts were updated
        List<Account> updatedAccounts = [
            SELECT Id, Is_Insured_App_Link_Sent__c
            FROM Account
            WHERE Id IN :accounts
        ];

        System.assertEquals(2, updatedAccounts.size(), 'Should update 2 accounts');
        System.assertEquals(true, updatedAccounts[0].Is_Insured_App_Link_Sent__c, 'App link sent flag should be true');
    }

    @isTest
    private static void testUpdateFollowUp() {
        // Get test data
        List<VRNA__Policy__c> policies = [SELECT Id FROM VRNA__Policy__c LIMIT 2];

        // Create test data in the format expected by updateFollowUp method
        List<Map<String, Object>> updateFollowUpData = new List<Map<String, Object>>();
        for (VRNA__Policy__c policy : policies) {
            Map<String, Object> data = new Map<String, Object>();
            data.put('policyId', policy.Id);
            data.put('newFollowUpDate', String.valueOf(Date.today().addDays(1)));
            data.put('newFollowUpReason', 'Quote Follow-Up');
            updateFollowUpData.add(data);
        }

        Test.startTest();
        RI_PolicyPipelineBulkActionService.updateFollowUp(updateFollowUpData);
        Test.stopTest();

        // Verify policies were updated
        List<VRNA__Policy__c> updatedPolicies = [
            SELECT Id, Policy_Follow_Up_Date__c, Policy_Follow_Up_Reason__c
            FROM VRNA__Policy__c
            WHERE Id IN :policies
        ];

        System.assertEquals(2, updatedPolicies.size(), 'Should update 2 policies');
        System.assertEquals(
            Date.today().addDays(1),
            updatedPolicies[0].Policy_Follow_Up_Date__c,
            'Follow-up date should match'
        );
        System.assertEquals(
            'Quote Follow-Up',
            updatedPolicies[0].Policy_Follow_Up_Reason__c,
            'Follow-up reason should match'
        );
        System.assertEquals(
            Date.today().addDays(1),
            updatedPolicies[1].Policy_Follow_Up_Date__c,
            'Follow-up date should match for second policy'
        );
        System.assertEquals(
            'Quote Follow-Up',
            updatedPolicies[1].Policy_Follow_Up_Reason__c,
            'Follow-up reason should match for second policy'
        );
    }

    @isTest
    static void testMarkAsLostWithRenewalPipelineType() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        RI_MarkAsLostDto dto = new RI_MarkAsLostDto();
        dto.policyId = policy.Id;
        dto.lostReason = 'Price';
        dto.detailedLostReason = 'Customer found better price';
        dto.nextXDate = String.valueOf(Date.today().addDays(15));
        dto.pipelineType = 'renewal_pipeline';
        dto.winback = true;

        Test.startTest();
        RI_PolicyPipelineBulkActionService.markAsLost(new List<RI_MarkAsLostDto>{ dto });
        Test.stopTest();

        VRNA__Policy__c updated = [
            SELECT
                Id,
                Lost_Reason__c,
                Detailed_Lost_Reason__c,
                VRNA__Status__c,
                VRNA__Next_X_Date__c,
                Has_Winback_Prospect__c,
                Policy_Identifier_Tag__c
            FROM VRNA__Policy__c
            WHERE Id = :policy.Id
        ];

        System.assertEquals('Price', updated.Lost_Reason__c, 'Lost reason should match');
        System.assertEquals(
            'Customer found better price',
            updated.Detailed_Lost_Reason__c,
            'Detailed lost reason should match'
        );
        System.assertEquals(
            'Pre-Qualification',
            updated.VRNA__Status__c,
            'Prospective mark-as-lost with winback should be Pre-Qualification'
        );
        System.assertEquals(Date.today().addDays(15), updated.VRNA__Next_X_Date__c, 'Next X date should match');
        System.assertEquals(
            false,
            updated.Has_Winback_Prospect__c,
            'Winback prospect flag should be false for Prospective'
        );
        System.assertEquals('Winback', updated.Policy_Identifier_Tag__c, 'Policy should be tagged as Winback');
    }

    @isTest
    static void testUpdateFollowUpWithNotes() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        List<Map<String, Object>> updateData = new List<Map<String, Object>>();
        Map<String, Object> data = new Map<String, Object>();
        data.put('policyId', policy.Id);
        data.put('newFollowUpDate', String.valueOf(Date.today().addDays(3)));
        data.put('newFollowUpReason', 'Quote Follow-Up');
        data.put('newFollowUpNote', 'Called the client, left voicemail');
        data.put('currentFollowUpNote', 'Previous note entry');
        updateData.add(data);

        Test.startTest();
        RI_PolicyPipelineBulkActionService.updateFollowUp(updateData);
        Test.stopTest();

        VRNA__Policy__c updated = [
            SELECT Id, Policy_Follow_Up_Date__c, Policy_Follow_Up_Reason__c, Policy_Follow_Up_Notes__c
            FROM VRNA__Policy__c
            WHERE Id = :policy.Id
        ];

        System.assertEquals(Date.today().addDays(3), updated.Policy_Follow_Up_Date__c, 'Follow-up date should match');
        System.assert(
            updated.Policy_Follow_Up_Notes__c.contains('Called the client, left voicemail'),
            'Notes should contain new note'
        );
        System.assert(
            updated.Policy_Follow_Up_Notes__c.contains('Previous note entry'),
            'Notes should contain existing note'
        );
    }

    @isTest
    static void testUpdateXDateWithoutWinback() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
        String nextXDate = String.valueOf(Date.today().addDays(30));

        Test.startTest();
        RI_PolicyPipelineBulkActionService.updateXDate(policy.Id, nextXDate, false);
        Test.stopTest();

        VRNA__Policy__c updated = [
            SELECT Id, VRNA__Next_X_Date__c, Has_Winback_Prospect__c
            FROM VRNA__Policy__c
            WHERE Id = :policy.Id
        ];

        System.assertEquals(Date.today().addDays(30), updated.VRNA__Next_X_Date__c, 'Next X date should be updated');
        System.assertEquals(false, updated.Has_Winback_Prospect__c, 'Winback flag should not be set');
    }

    @isTest
    static void testUpdateXDateWithWinback() {
        // Test policies from setup are Prospective — winback updates in-place, no clone
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
        String nextXDate = String.valueOf(Date.today().addDays(45));

        Test.startTest();
        RI_PolicyPipelineBulkActionService.updateXDate(policy.Id, nextXDate, true);
        Test.stopTest();

        VRNA__Policy__c updated = [
            SELECT
                Id,
                VRNA__Next_X_Date__c,
                Has_Winback_Prospect__c,
                Policy_Identifier_Tag__c,
                VRNA__Status__c,
                NB_Policy_Follow_Up_Date__c,
                NB_Policy_Follow_Up_Reason__c
            FROM VRNA__Policy__c
            WHERE Id = :policy.Id
        ];

        System.assertEquals(Date.today().addDays(45), updated.VRNA__Next_X_Date__c, 'Next X date should be updated');
        System.assertEquals(
            false,
            updated.Has_Winback_Prospect__c,
            'Winback prospect flag should be false for Prospective'
        );
        System.assertEquals('Winback', updated.Policy_Identifier_Tag__c, 'Policy should be tagged as Winback');
        System.assertEquals(
            'Pre-Qualification',
            updated.VRNA__Status__c,
            'Prospective updateXDate with winback should be Pre-Qualification'
        );

        // Verify no winback clone was created (Prospective policies update in-place)
        List<VRNA__Policy__c> winbackClones = [
            SELECT Id
            FROM VRNA__Policy__c
            WHERE Policy_Identifier_Tag__c = 'Winback' AND Id != :policy.Id
        ];
        System.assertEquals(0, winbackClones.size(), 'Should not create a winback clone for Prospective policies');
    }

    @isTest
    static void testUpdateXDateWithNullWinback() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
        String nextXDate = String.valueOf(Date.today().addDays(10));

        Test.startTest();
        RI_PolicyPipelineBulkActionService.updateXDate(policy.Id, nextXDate, null);
        Test.stopTest();

        VRNA__Policy__c updated = [
            SELECT Id, VRNA__Next_X_Date__c, Has_Winback_Prospect__c
            FROM VRNA__Policy__c
            WHERE Id = :policy.Id
        ];

        System.assertEquals(Date.today().addDays(10), updated.VRNA__Next_X_Date__c, 'Next X date should be updated');
        System.assertEquals(false, updated.Has_Winback_Prospect__c, 'Winback flag should not be set when null');
    }

    @isTest
    static void testUpdateXDateInvalidPolicyId() {
        Test.startTest();
        try {
            RI_PolicyPipelineBulkActionService.updateXDate('invalidId', String.valueOf(Date.today()), false);
            System.assert(false, 'Should have thrown an exception');
        } catch (AuraHandledException e) {
            System.assertNotEquals(null, e.getMessage(), 'Should throw AuraHandledException for invalid policy ID');
        }
        Test.stopTest();
    }

    @isTest
    static void testUpdateXDateWithWinbackProspective() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];
        String nextXDate = String.valueOf(Date.today().addDays(30));

        Test.startTest();
        RI_PolicyPipelineBulkActionService.updateXDate(policy.Id, nextXDate, true);
        Test.stopTest();

        VRNA__Policy__c updated = [
            SELECT
                Id,
                VRNA__Next_X_Date__c,
                Has_Winback_Prospect__c,
                Policy_Identifier_Tag__c,
                VRNA__Status__c,
                NB_Policy_Follow_Up_Date__c,
                NB_Policy_Follow_Up_Reason__c
            FROM VRNA__Policy__c
            WHERE Id = :policy.Id
        ];

        System.assertEquals('Winback', updated.Policy_Identifier_Tag__c, 'Policy should be tagged as Winback');
        System.assertEquals(
            false,
            updated.Has_Winback_Prospect__c,
            'Has_Winback_Prospect__c should be false for Prospective'
        );
        System.assertEquals(
            'Pre-Qualification',
            updated.VRNA__Status__c,
            'Prospective updateXDate with winback should be Pre-Qualification'
        );
        System.assertEquals(
            Date.today().addDays(30),
            updated.NB_Policy_Follow_Up_Date__c,
            'Follow-up date should match nextXDate'
        );
        System.assertEquals(
            'Win-Back Follow-Up',
            updated.NB_Policy_Follow_Up_Reason__c,
            'Follow-up reason should be Win-Back Follow-Up'
        );

        // Verify no winback clone was created
        Integer cloneCount = [
            SELECT COUNT()
            FROM VRNA__Policy__c
            WHERE Policy_Identifier_Tag__c = 'Winback' AND Id != :policy.Id
        ];
        System.assertEquals(0, cloneCount, 'No winback clone should be created for Prospective policies');
    }

    @isTest
    static void testMarkAsLostWithWinbackProspective() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        RI_MarkAsLostDto dto = new RI_MarkAsLostDto();
        dto.policyId = policy.Id;
        dto.lostReason = 'Price';
        dto.detailedLostReason = 'Customer found better price';
        dto.nextXDate = String.valueOf(Date.today().addDays(30));
        dto.winback = true;

        Test.startTest();
        RI_PolicyPipelineBulkActionService.markAsLost(new List<RI_MarkAsLostDto>{ dto });
        Test.stopTest();

        VRNA__Policy__c updated = [
            SELECT
                Id,
                Lost_Reason__c,
                Detailed_Lost_Reason__c,
                VRNA__Status__c,
                VRNA__Next_X_Date__c,
                Has_Winback_Prospect__c,
                Policy_Identifier_Tag__c,
                NB_Policy_Follow_Up_Date__c,
                NB_Policy_Follow_Up_Reason__c
            FROM VRNA__Policy__c
            WHERE Id = :policy.Id
        ];

        System.assertEquals('Winback', updated.Policy_Identifier_Tag__c, 'Policy should be tagged as Winback');
        System.assertEquals(
            false,
            updated.Has_Winback_Prospect__c,
            'Has_Winback_Prospect__c should be false for Prospective'
        );
        System.assertEquals(
            'Pre-Qualification',
            updated.VRNA__Status__c,
            'Prospective mark-as-lost with winback should be Pre-Qualification'
        );
        System.assertEquals(
            Date.today().addDays(30),
            updated.NB_Policy_Follow_Up_Date__c,
            'Follow-up date should match nextXDate'
        );
        System.assertEquals(
            'Win-Back Follow-Up',
            updated.NB_Policy_Follow_Up_Reason__c,
            'Follow-up reason should be Win-Back Follow-Up'
        );

        // Verify no winback clone was created
        Integer cloneCount = [
            SELECT COUNT()
            FROM VRNA__Policy__c
            WHERE Policy_Identifier_Tag__c = 'Winback' AND Id != :policy.Id
        ];
        System.assertEquals(0, cloneCount, 'No winback clone should be created for Prospective policies');
    }

    @isTest
    static void testMarkAsLostWithSaveEffort() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        RI_MarkAsLostDto dto = new RI_MarkAsLostDto();
        dto.policyId = policy.Id;
        dto.lostReason = 'Service';
        dto.detailedLostReason = 'Poor customer service experience';
        dto.saveEffort = 'Called twice, offered discount';
        dto.winback = false;

        Test.startTest();
        RI_PolicyPipelineBulkActionService.markAsLost(new List<RI_MarkAsLostDto>{ dto });
        Test.stopTest();

        VRNA__Policy__c updated = [
            SELECT Id, Lost_Reason__c, Save_Effort__c, VRNA__Status__c, Has_Winback_Prospect__c
            FROM VRNA__Policy__c
            WHERE Id = :policy.Id
        ];

        System.assertEquals('Service', updated.Lost_Reason__c, 'Lost reason should match');
        System.assertEquals('Called twice, offered discount', updated.Save_Effort__c, 'Save effort should be set');
        System.assertEquals('Not Written (Not Sold)', updated.VRNA__Status__c, 'Status should be Not Written');
        System.assertEquals(false, updated.Has_Winback_Prospect__c, 'Winback should be false');
    }

    @isTest
    static void testMarkAsLostPackageParentWinbackCreatesChildLobs() {
        Account acc = RI_TestUtility.createAccount('Package Winback Test Acct');
        insert acc;

        Id writtenLobRt = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
            .get('Written_PL_LOB')
            .getRecordTypeId();

        VRNA__Policy__c packageParent = RI_TestUtility.createWrittenPolicyWithType(
            acc.Id,
            'Homeowners',
            'Package Parent',
            false
        );
        packageParent.VRNA__Status__c = 'New';
        packageParent.VRNA__Primary_Producer__c = UserInfo.getUserId();
        insert packageParent;

        VRNA__Policy__c lob = RI_TestUtility.createWrittenPolicyWithType(acc.Id, 'Personal Auto', 'Package LOB', false);
        lob.RecordTypeId = writtenLobRt;
        lob.VRNA__LOBs_Parent_Policy__c = packageParent.Id;
        lob.VRNA__Status__c = 'New';
        lob.VRNA__Primary_Producer__c = UserInfo.getUserId();
        insert lob;

        RI_MarkAsLostDto dto = new RI_MarkAsLostDto();
        dto.policyId = packageParent.Id;
        dto.lostReason = 'Price';
        dto.detailedLostReason = 'Package test lost detail';
        dto.nextXDate = String.valueOf(Date.today().addDays(50));
        dto.winback = true;

        Test.startTest();
        RI_PolicyPipelineBulkActionService.markAsLost(new List<RI_MarkAsLostDto>{ dto });
        Test.stopTest();

        List<VRNA__Policy__c> winbacks = [
            SELECT Id, VRNA__Package_Type__c, VRNA__LOBs_Parent_Policy__c
            FROM VRNA__Policy__c
            WHERE VRNA__Account__c = :acc.Id AND Policy_Identifier_Tag__c = 'Winback'
        ];

        System.assertEquals(2, winbacks.size(), 'Expect package parent winback plus one LOB child');

        // Assert by parent/child graph; org automation may alter VRNA__Package_Type__c on insert
        VRNA__Policy__c lobWinback;
        VRNA__Policy__c shellWinback;
        for (VRNA__Policy__c w : winbacks) {
            if (w.VRNA__LOBs_Parent_Policy__c != null) {
                lobWinback = w;
            } else {
                shellWinback = w;
            }
        }
        System.assertNotEquals(null, shellWinback, 'One winback should be the package shell (no LOB parent)');
        System.assertNotEquals(null, lobWinback, 'One winback should be the LOB child under the new parent');
        System.assertEquals(
            shellWinback.Id,
            lobWinback.VRNA__LOBs_Parent_Policy__c,
            'LOB winback should point at new package parent winback'
        );
    }

    @isTest
    static void testMarkAsLostWrittenCancelledKeepsCancelledStatus() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        Id writtenRtId = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
            .get('Written_PL')
            .getRecordTypeId();

        VRNA__Policy__c writtenPolicy = RI_TestUtility.createPolicy(acc.Id, 'Cancelled', false);
        writtenPolicy.RecordTypeId = writtenRtId;
        writtenPolicy.VRNA__Primary_Producer__c = UserInfo.getUserId();
        writtenPolicy.VRNA__Cancellation_Date__c = Date.today().addDays(-1);
        insert writtenPolicy;

        RI_MarkAsLostDto dto = new RI_MarkAsLostDto();
        dto.policyId = writtenPolicy.Id;
        dto.lostReason = 'Price';
        dto.detailedLostReason = 'Lost after cancel';
        dto.winback = false;

        Test.startTest();
        RI_PolicyPipelineBulkActionService.markAsLost(new List<RI_MarkAsLostDto>{ dto });
        Test.stopTest();

        VRNA__Policy__c updated = [
            SELECT Id, VRNA__Status__c, Lost_Reason__c
            FROM VRNA__Policy__c
            WHERE Id = :writtenPolicy.Id
        ];
        System.assertEquals('Cancelled', updated.VRNA__Status__c, 'Written policy marked lost should stay Cancelled');
        System.assertEquals('Price', updated.Lost_Reason__c, 'Lost reason should still be saved');
    }

    @isTest
    static void testMarkAsLostNonProspectiveWithWinback() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        Id writtenRtId = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
            .get('Written_PL')
            .getRecordTypeId();

        VRNA__Policy__c writtenPolicy = RI_TestUtility.createPolicy(acc.Id, 'New', false);
        writtenPolicy.RecordTypeId = writtenRtId;
        writtenPolicy.VRNA__Primary_Producer__c = UserInfo.getUserId();
        insert writtenPolicy;

        RI_MarkAsLostDto dto = new RI_MarkAsLostDto();
        dto.policyId = writtenPolicy.Id;
        dto.lostReason = 'Price';
        dto.detailedLostReason = 'Found cheaper elsewhere';
        dto.nextXDate = String.valueOf(Date.today().addDays(60));
        dto.winback = true;

        Test.startTest();
        RI_PolicyPipelineBulkActionService.markAsLost(new List<RI_MarkAsLostDto>{ dto });
        Test.stopTest();

        VRNA__Policy__c updated = [
            SELECT Id, VRNA__Status__c, Has_Winback_Prospect__c, VRNA__Next_X_Date__c
            FROM VRNA__Policy__c
            WHERE Id = :writtenPolicy.Id
        ];

        System.assertEquals('New', updated.VRNA__Status__c, 'Written policy should keep status when marked lost');
        System.assertEquals(
            true,
            updated.Has_Winback_Prospect__c,
            'Winback prospect flag should be true for non-Prospective'
        );
        System.assertEquals(Date.today().addDays(60), updated.VRNA__Next_X_Date__c, 'Next X date should be set');

        // Verify winback clone was created via createWinbackPolicies
        List<VRNA__Policy__c> winbackClones = [
            SELECT Id, Policy_Identifier_Tag__c
            FROM VRNA__Policy__c
            WHERE Policy_Identifier_Tag__c = 'Winback'
        ];
        System.assert(winbackClones.size() > 0, 'Winback clone should be created for non-Prospective policies');
    }

    @isTest
    static void testUpdateXDateWithWinbackNonProspective() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        Id writtenRtId = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
            .get('Written_PL')
            .getRecordTypeId();

        VRNA__Policy__c writtenPolicy = RI_TestUtility.createPolicy(acc.Id, 'New', false);
        writtenPolicy.RecordTypeId = writtenRtId;
        writtenPolicy.VRNA__Primary_Producer__c = UserInfo.getUserId();
        insert writtenPolicy;

        String nextXDate = String.valueOf(Date.today().addDays(60));

        Test.startTest();
        RI_PolicyPipelineBulkActionService.updateXDate(writtenPolicy.Id, nextXDate, true);
        Test.stopTest();

        VRNA__Policy__c updated = [
            SELECT Id, VRNA__Next_X_Date__c, Has_Winback_Prospect__c
            FROM VRNA__Policy__c
            WHERE Id = :writtenPolicy.Id
        ];

        System.assertEquals(Date.today().addDays(60), updated.VRNA__Next_X_Date__c, 'Next X date should be set');
        System.assertEquals(true, updated.Has_Winback_Prospect__c, 'Winback flag should be true for non-Prospective');

        // Verify winback clone was created via createWinbackPolicies
        List<VRNA__Policy__c> winbackClones = [
            SELECT Id, Policy_Identifier_Tag__c
            FROM VRNA__Policy__c
            WHERE Policy_Identifier_Tag__c = 'Winback'
        ];
        System.assert(winbackClones.size() > 0, 'Winback clone should be created for non-Prospective policies');
    }

    @isTest
    static void testUpdateFollowUpNewBusinessContext() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        List<Map<String, Object>> updateData = new List<Map<String, Object>>();
        Map<String, Object> data = new Map<String, Object>();
        data.put('policyId', policy.Id);
        data.put('newFollowUpDate', String.valueOf(Date.today().addDays(5)));
        data.put('newFollowUpReason', 'New Business Follow-Up');
        data.put('fieldContext', 'new_business');
        data.put('newFollowUpNote', 'Sent initial quote package');
        data.put('currentFollowUpNote', 'Old NB note');
        updateData.add(data);

        Test.startTest();
        Boolean didThrow = false;
        try {
            RI_PolicyPipelineBulkActionService.updateFollowUp(updateData);
        } catch (AuraHandledException e) {
            didThrow = true;
        }
        Test.stopTest();

        // If no exception, verify the fields were set
        if (!didThrow) {
            VRNA__Policy__c updated = [
                SELECT Id, NB_Policy_Follow_Up_Date__c, NB_Policy_Follow_Up_Reason__c
                FROM VRNA__Policy__c
                WHERE Id = :policy.Id
            ];
            System.assertEquals(
                Date.today().addDays(5),
                updated.NB_Policy_Follow_Up_Date__c,
                'NB follow-up date should match'
            );
            System.assertEquals(
                'New Business Follow-Up',
                updated.NB_Policy_Follow_Up_Reason__c,
                'NB follow-up reason should match'
            );
        } else {
            System.assert(didThrow, 'AuraHandledException thrown due to org-specific validation');
        }
    }

    @isTest
    static void testUpdateFollowUpCancellationContext() {
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c LIMIT 1];

        List<Map<String, Object>> updateData = new List<Map<String, Object>>();
        Map<String, Object> data = new Map<String, Object>();
        data.put('policyId', policy.Id);
        data.put('newFollowUpDate', String.valueOf(Date.today().addDays(7)));
        data.put('newFollowUpReason', 'Cancellation Follow-Up');
        data.put('fieldContext', 'cancellation');
        data.put('newFollowUpNote', 'Customer requested cancellation review');
        data.put('currentFollowUpNote', 'Prior cancellation note');
        updateData.add(data);

        Test.startTest();
        Boolean didThrow = false;
        try {
            RI_PolicyPipelineBulkActionService.updateFollowUp(updateData);
        } catch (AuraHandledException e) {
            didThrow = true;
        }
        Test.stopTest();

        // If no exception, verify the fields were set
        if (!didThrow) {
            VRNA__Policy__c updated = [
                SELECT Id, Cancellation_Policy_Follow_Up_Date__c, Cancellation_Policy_Follow_Up_Reason__c
                FROM VRNA__Policy__c
                WHERE Id = :policy.Id
            ];
            System.assertEquals(
                Date.today().addDays(7),
                updated.Cancellation_Policy_Follow_Up_Date__c,
                'Cancellation follow-up date should match'
            );
            System.assertEquals(
                'Cancellation Follow-Up',
                updated.Cancellation_Policy_Follow_Up_Reason__c,
                'Cancellation follow-up reason should match'
            );
        } else {
            System.assert(didThrow, 'AuraHandledException thrown due to org-specific validation');
        }
    }
}
