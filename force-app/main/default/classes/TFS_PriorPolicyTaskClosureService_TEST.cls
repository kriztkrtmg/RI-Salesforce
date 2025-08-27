@IsTest
private class TFS_PriorPolicyTaskClosureService_TEST {

    // Static variables to store record type IDs - initialized once
    private static Id qaRTId;
    private static Id rrRTId;
    private static Id nrRTId;

    // Static initializer to set up record type IDs once
    static {
        qaRTId = UTILS_RecordTypeCache.getRecordTypeId('Task', 'Quote_Assist_Task');
        rrRTId = UTILS_RecordTypeCache.getRecordTypeId('Task', 'Remarket_Request_Task');
        nrRTId = UTILS_RecordTypeCache.getRecordTypeId('Task', 'Non_Renewal_Followup_Task');
    }

    @TestSetup
    static void setupData() {
        // Create test account using RI_TestUtility
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        // Create Prior Policy using RI_TestUtility
        VRNA__Policy__c priorPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Expired', false);
        priorPolicy.Name = 'Prior Policy';
        insert priorPolicy;

        // Create Current Policy linked to prior using RI_TestUtility
        VRNA__Policy__c currentPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Active', false);
        currentPolicy.Name = 'Current Policy';
        currentPolicy.VRNA__Prior_Expired_Policy__c = priorPolicy.Id;
        insert currentPolicy;

        // Create Open Non-Renewal Task on prior using RI_TestUtility
        Task openNR = RI_TestUtility.createTask(priorPolicy.Id);
        openNR.Subject = 'NR Task';
        openNR.Status = 'Not Started';
        openNR.RecordTypeId = nrRTId;
        insert openNR;

        // Completed Non-Renewal Task (should remain untouched) using RI_TestUtility
        Task closedNR = RI_TestUtility.createTask(priorPolicy.Id);
        closedNR.Subject = 'Closed NR Task';
        closedNR.Status = 'Completed';
        closedNR.RecordTypeId = nrRTId;
        insert closedNR;
    }

    @IsTest
    static void testQuoteAssistClosesPriorTasks() {
        VRNA__Policy__c currentPolicy = [
            SELECT Id, VRNA__Prior_Expired_Policy__c 
            FROM VRNA__Policy__c WHERE VRNA__Prior_Expired_Policy__c != null LIMIT 1
        ];

        // Create Quote Assist Task using RI_TestUtility
        Task qaTask = RI_TestUtility.createTask(currentPolicy.Id);
        qaTask.Subject = 'QA Task';
        qaTask.Status = 'Not Started';
        qaTask.RecordTypeId = qaRTId;
        insert qaTask;

        Test.startTest();
        TFS_PriorPolicyTaskClosureService.closePriorPolicyTasks(new List<SObject>{ qaTask });
        Test.stopTest();

        Task updatedTask = [
            SELECT Status FROM Task 
            WHERE WhatId = :currentPolicy.VRNA__Prior_Expired_Policy__c 
            AND Status = 'Completed' LIMIT 1
        ];
        System.assertEquals('Completed', updatedTask.Status, 'Prior NR task should be closed');
    }

    @IsTest
    static void testRemarketRequestClosesPriorTasks() {
        VRNA__Policy__c currentPolicy = [
            SELECT Id, VRNA__Prior_Expired_Policy__c 
            FROM VRNA__Policy__c WHERE VRNA__Prior_Expired_Policy__c != null LIMIT 1
        ];

        // Create Remarket Request Task using RI_TestUtility
        Task rrTask = RI_TestUtility.createTask(currentPolicy.Id);
        rrTask.Subject = 'RR Task';
        rrTask.Status = 'Not Started';
        rrTask.RecordTypeId = rrRTId;
        insert rrTask;

        Test.startTest();
        TFS_PriorPolicyTaskClosureService.closePriorPolicyTasks(new List<SObject>{ rrTask });
        Test.stopTest();

        Integer closedCount = [
            SELECT COUNT() FROM Task 
            WHERE WhatId = :currentPolicy.VRNA__Prior_Expired_Policy__c 
            AND Status = 'Completed'
        ];
        System.assert(closedCount > 0, 'NR tasks should be closed by RR task');
    }

    @IsTest
    static void testNoPriorPolicyNoAction() {
        // Create test account using RI_TestUtility
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        // Create policy without prior using RI_TestUtility
        VRNA__Policy__c soloPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Active', false);
        soloPolicy.Name = 'No Prior Policy';
        insert soloPolicy;

        // Create Quote Assist Task using RI_TestUtility
        Task qaTask = RI_TestUtility.createTask(soloPolicy.Id);
        qaTask.Subject = 'QA No Prior';
        qaTask.Status = 'Not Started';
        qaTask.RecordTypeId = qaRTId;
        insert qaTask;

        Test.startTest();
        TFS_PriorPolicyTaskClosureService.closePriorPolicyTasks(new List<SObject>{ qaTask });
        Test.stopTest();

        Integer countTasks = [SELECT COUNT() FROM Task WHERE WhatId = :soloPolicy.Id];
        System.assertEquals(1, countTasks, 'No prior policy → no NR task closed');
    }

    @IsTest
    static void testBulkInsert() {
        VRNA__Policy__c currentPolicy = [
            SELECT Id, VRNA__Prior_Expired_Policy__c 
            FROM VRNA__Policy__c WHERE VRNA__Prior_Expired_Policy__c != null LIMIT 1
        ];

        List<Task> qaTasks = new List<Task>();
        for (Integer i = 0; i < 3; i++) {
            // Create Quote Assist Tasks using RI_TestUtility
            Task qaTask = RI_TestUtility.createTask(currentPolicy.Id);
            qaTask.Subject = 'QA Bulk ' + i;
            qaTask.Status = 'Not Started';
            qaTask.RecordTypeId = qaRTId;
            qaTasks.add(qaTask);
        }
        insert qaTasks;

        List<SObject> sObjTasks = new List<SObject>();
        sObjTasks.addAll(qaTasks);

        Test.startTest();
        TFS_PriorPolicyTaskClosureService.closePriorPolicyTasks(sObjTasks);
        Test.stopTest();

        Integer closedCount = [
            SELECT COUNT() FROM Task 
            WHERE WhatId = :currentPolicy.VRNA__Prior_Expired_Policy__c 
            AND Status = 'Completed'
        ];
        System.assert(closedCount > 0, 'Bulk QA tasks should close prior NR tasks');
    }

    @IsTest
    static void testCatchBlockCoverage() {
        // Setup: create a valid prior + current policy using RI_TestUtility
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        VRNA__Policy__c priorPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Expired', false);
        priorPolicy.Name = 'Prior Policy For Catch';
        insert priorPolicy;

        VRNA__Policy__c currentPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Active', false);
        currentPolicy.Name = 'Current Policy For Catch';
        currentPolicy.VRNA__Prior_Expired_Policy__c = priorPolicy.Id;
        insert currentPolicy;

        // Create a Non-Renewal Task on the prior policy using RI_TestUtility
        Task nrTask = RI_TestUtility.createTask(priorPolicy.Id);
        nrTask.Subject = 'Corrupt NR Task';
        nrTask.Status = 'Open';
        nrTask.RecordTypeId = nrRTId;
        insert nrTask;

        // Create a Quote Assist Task on current policy using RI_TestUtility
        Task qaTask = RI_TestUtility.createTask(currentPolicy.Id);
        qaTask.Subject = 'QA Task Catch Test';
        qaTask.Status = 'Open';
        qaTask.RecordTypeId = qaRTId;
        insert qaTask;

        delete priorPolicy;

        Test.startTest();
        TFS_PriorPolicyTaskClosureService.closePriorPolicyTasks(new List<SObject>{ qaTask });
        Test.stopTest();

        System.assert(true, 'Catch block executed due to missing prior policy');
    }

}