@isTest
private class RI_CancellationPolicyHandler_TEST {
    
    private static Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer'].Id;

    @testSetup
    static void setupData() {
        insert new RI_Crypto_Key__c(Key__c = 'ahQG8T9cIqXGXUw6HmT88E7qu24kYKi4RCjEVqVBoik=');
        
        // Create Users
        User producer = RI_TestUtility.createUser('Producer', 'User', profileId);
        producer.VRNA__Producer__c = true;
        producer.Phone = '7645689860';
        producer.Email = 'producer@example.com';
        insert producer;
        
        User am = RI_TestUtility.createUser('AM', 'User', profileId);
        am.VRNA__Account_Manager__c = true;
        am.Phone = '9864589081';
        am.Email = 'am@example.com';
        insert am;
        
        User csr = RI_TestUtility.createUser('CSR', 'User', profileId);
        csr.CSR__c = true;
        csr.Phone = '6544569807';
        csr.Email = 'csr@example.com';
        insert csr;
        
        Account accountCustomer = RI_TestUtility.createAccount('Customer Account');
        insert accountCustomer;
        
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(accountCustomer.Id, null, false);
        policy.VRNA__Primary_Producer__c = producer.Id;
        policy.VRNA__Account_Manager__c = am.Id;
        policy.Customer_Service_Representative__c = csr.Id;
        insert policy;
    }

    @isTest
    static void testProcessRequestCreatesTask() {
        VRNA__Policy__c policy = [SELECT Id, Name FROM VRNA__Policy__c LIMIT 1];

        RI_ServiceRequestDto dto = new RI_ServiceRequestDto();
        dto.associatedId = policy.Id;
        dto.serviceType = 'Cancellation';
        dto.serviceSubType = 'Insured Request';
        dto.additionalDetails = 'Please cancel my policy';
        dto.cancellationDate = Date.newInstance(2025, 4, 25);
        dto.cancellationReason = 'Unhappy';

        RI_ServiceRequestHandler handler = RI_ServiceRequestHandlerFactory.createHandler(dto.serviceType, dto.serviceSubType);

        Test.startTest();
        String taskId = handler.processRequest(dto);
        Test.stopTest();

        Task createdTask = [SELECT Id, Subject, Type, OwnerId, Policy__c FROM Task WHERE Id = :taskId];

        System.assertEquals('SR - Cancellation/Insured Request : ' + policy.Name, createdTask.Subject, 'Subject should be correctly set');
        System.assertEquals('Service Request - Cancellation', createdTask.Type, 'Type should be correctly set');
        System.assertEquals(policy.Id, createdTask.Policy__c, 'Policy ID should match');
        System.assertNotEquals(null, createdTask.OwnerId, 'Owner should be assigned');
    }
}