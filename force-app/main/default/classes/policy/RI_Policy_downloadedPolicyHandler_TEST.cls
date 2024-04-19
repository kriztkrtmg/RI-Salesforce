@isTest
private class RI_Policy_downloadedPolicyHandler_TEST {
    
    // Prepare test data for 
    // insert
    // update
    // valid criteria
    // invalid criteria
    // bulk insert of 20 test data // valid
    @TestVisible
    private static List<VRNA__Policy__c> preparePolicies() {
        Account testAccount = RI_TestUtility.createAccount('Payment Pending Test Account');
        testAccount.Agency__c = 'Renegade Insurance LLC';
        testAccount.Branch__c = 'Platform';
        insert testAccount;
        
        // DeveloperName = Carrier_Broker_Billing_Company
        Account issuingCarrier = new Account(
            RecordTypeId = '012Hn0000017TVzIAM',
            Name = 'Test Issuing Carrier A',
            Agency__c = 'Renegade Insurance LLC',
            Branch__c = 'Platform',
            VRNA__Issuing_Carrier__c = true,
            Download_Enabled__c = true,
            Bypass_Pending_Payment_on_Downloads__c = false
        );
        insert issuingCarrier;
        System.debug('issuingCarrier = ' + issuingCarrier);

        return createPolicies(testAccount.Id, issuingCarrier.Id, 20);
    }

    @TestVisible
    private static List<VRNA__Policy__c> createPolicies(Id accountId, Id issuingCarrier, Integer numberOfPolicy) {
        User primaryProducer = [SELECT Id FROM User WHERE VRNA__Producer__c = true AND IsActive = true LIMIT 1];
        System.debug('primaryProducer = ' + primaryProducer);
        
        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>();
        for (Integer i = 1; i <= numberOfPolicy; i++) {
            VRNA__Policy__c policy = new VRNA__Policy__c(
                VRNA__Account__c = accountId,
                RecordTypeId = '012Hn0000017TWCIA2',
                VRNA__Effective_Date__c = Date.today(),
                VRNA__Expiration_Date__c = Date.today(),
                VRNA__Agency__c = 'Renegade Insurance LLC',
                VRNA__Branch__c = 'Platform',
                VRNA__Primary_Producer__c = primaryProducer.Id,
                VRNA__Target_Premium__c = 1200,
                VRNA__Annualized_Premium__c = 1200,
                VRNA__Initial_Premium_Amount__c = 1200,
                VRNA__Policy_Type__c = 'Homeowners',
                VRNA__Issuing_Carrier__c = issuingCarrier,
                VRNA__Status__c = 'Renewal'
            );
            policies.add(policy);
        }
        return policies;
    }

    @isTest
    static void policyStatusChangedToPaymentPendingWhenNewPoliciesAreInserted() {
        // I also need to run as a Veruna Admin user.
        /*Id profileId = [SELECT Id FROM Profile WHERE Name = 'Veruna Lite User'].Id;
        User userA = RI_TestUtility.createUser('User', 'UserA', profileId);
        userA.Username = userA.Username + 'a';
        userA.Email = userA.Email + 'a';
        userA.Id = null;
        insert userA;
        System.debug('userA = ' + userA);*/

        User verunaAdmin = [SELECT Id FROM User WHERE Name = 'Veruna Admin'];
        System.debug('verunaAdmin ' + verunaAdmin);
        
        Database.SaveResult[] results;
        List<VRNA__Policy__c> policies = preparePolicies();
        System.debug('test policy' + policies[0]);
        System.debug('number Of Policies = ' + policies.size());
        //Database.SaveResult testResult = Database.insert(policies[0], true);
        //System.debug('testResult ' + testResult.isSuccess());

        Test.startTest();
        
        results = Database.insert(policies, true);

        //System.runAs(verunaAdmin) {
        //    results = Database.insert(policies, true);
        //}

        Test.stopTest();

        for (Database.SaveResult result : results) {
            System.assert(result.isSuccess());
        }

        VRNA__Policy__c anyPolicy = [SELECT RecordTypeId, VRNA__Status__c FROM VRNA__Policy__c WHERE Id = :results[0].Id];
        System.assertEquals('Payment Pending', anyPolicy.VRNA__Status__c, '');
        System.assertEquals('012Hn0000017TVqIAM', anyPolicy.RecordTypeId, '');
    }

    @isTest
    static void policyStatusChangedToPaymentPendingWhenPoliciesAreUpdated() {
        // Add test case logic here
    }

    @isTest
    static void policyStatusNotChangingToPaymentPendingWhenInserted() {
        // Add test case logic here
    }

    @isTest
    static void policyStatusNotChangingToPaymentPendingWhenUpdated(){
        
    }
}
