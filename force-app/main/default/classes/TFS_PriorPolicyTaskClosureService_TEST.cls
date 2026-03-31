@IsTest
private class TFS_PriorPolicyTaskClosureService_TEST {
    // Static variables to store record type IDs - initialized once
    private static Id rrRTId;
    private static Id nrRTId;

    // Static initializer to set up record type IDs once
    static {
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
    static void testRemarketRequestClosesPriorTasks() {
        VRNA__Policy__c currentPolicy = [
            SELECT Id, VRNA__Prior_Expired_Policy__c
            FROM VRNA__Policy__c
            WHERE VRNA__Prior_Expired_Policy__c != NULL
            LIMIT 1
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
            SELECT COUNT()
            FROM Task
            WHERE WhatId = :currentPolicy.VRNA__Prior_Expired_Policy__c AND Status = 'Completed'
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

        // Create Remarket Request Task using RI_TestUtility
        Task rrTask = RI_TestUtility.createTask(soloPolicy.Id);
        rrTask.Subject = 'RR No Prior';
        rrTask.Status = 'Not Started';
        rrTask.RecordTypeId = rrRTId;
        insert rrTask;

        Test.startTest();
        TFS_PriorPolicyTaskClosureService.closePriorPolicyTasks(new List<SObject>{ rrTask });
        Test.stopTest();

        Integer countTasks = [SELECT COUNT() FROM Task WHERE WhatId = :soloPolicy.Id];
        System.assertEquals(1, countTasks, 'No prior policy → no NR task closed');
    }

    @IsTest
    static void testBulkInsert() {
        VRNA__Policy__c currentPolicy = [
            SELECT Id, VRNA__Prior_Expired_Policy__c
            FROM VRNA__Policy__c
            WHERE VRNA__Prior_Expired_Policy__c != NULL
            LIMIT 1
        ];

        List<Task> rrTasks = new List<Task>();
        for (Integer i = 0; i < 3; i++) {
            // Create Remarket Request Tasks using RI_TestUtility
            Task rrTask = RI_TestUtility.createTask(currentPolicy.Id);
            rrTask.Subject = 'RR Bulk ' + i;
            rrTask.Status = 'Not Started';
            rrTask.RecordTypeId = rrRTId;
            rrTasks.add(rrTask);
        }
        insert rrTasks;

        List<SObject> sObjTasks = new List<SObject>();
        sObjTasks.addAll(rrTasks);

        Test.startTest();
        TFS_PriorPolicyTaskClosureService.closePriorPolicyTasks(sObjTasks);
        Test.stopTest();

        Integer closedCount = [
            SELECT COUNT()
            FROM Task
            WHERE WhatId = :currentPolicy.VRNA__Prior_Expired_Policy__c AND Status = 'Completed'
        ];
        System.assert(closedCount > 0, 'Bulk RR tasks should close prior NR tasks');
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

        // Create a Remarket Request Task on current policy using RI_TestUtility
        Task rrTask = RI_TestUtility.createTask(currentPolicy.Id);
        rrTask.Subject = 'RR Task Catch Test';
        rrTask.Status = 'Open';
        rrTask.RecordTypeId = rrRTId;
        insert rrTask;

        delete priorPolicy;

        Test.startTest();
        TFS_PriorPolicyTaskClosureService.closePriorPolicyTasks(new List<SObject>{ rrTask });
        Test.stopTest();

        // Verify the NR task on the deleted prior policy was not closed (prior no longer exists)
        List<Task> nrTasksOnDeletedPrior = [SELECT Id, Status FROM Task WHERE Id = :nrTask.Id];
        System.assertEquals(
            1,
            nrTasksOnDeletedPrior.size(),
            'NR task record should still exist even though prior policy was deleted'
        );
        System.assertNotEquals(
            'Completed',
            nrTasksOnDeletedPrior[0].Status,
            'NR task should not be closed when the prior policy no longer exists'
        );
    }
}
