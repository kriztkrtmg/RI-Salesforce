@isTest
private class RI_Product_OfferingHandler_TEST {
    @testSetup
    private static void setupTestData() {
        // Setup Profile map for user creation
        Map<String, Id> profileMap = new Map<String, Id>();
        for (Profile p : [SELECT Id, Name FROM Profile WHERE Name IN ('RNG Producer', 'RNG Account Manager')]) {
            profileMap.put(p.Name, p.Id);
        }
        
        // Create Producer and Account Manager users
        User producerUser = RI_TestUtility.createUser('New', 'Producer', profileMap.get('RNG Producer'));
        producerUser.Username = 'producerUser@renegadeinsurance.com';
        producerUser.Email = 'producerUser@renegadeinsurance.com';
        producerUser.Id = null;
        
        User accountManagerUser = RI_TestUtility.createUser('New', 'AccountManager', profileMap.get('RNG Account Manager'));
        accountManagerUser.Username = 'accountManagerUser@renegadeinsurance.com';
        accountManagerUser.Email = 'accountManagerUser@renegadeinsurance.com';
        accountManagerUser.Id = null;
        accountManagerUser.VRNA__Account_Manager__c = true;
        
        insert new List<User>{producerUser, accountManagerUser};
            
            // Create Individual Account
            Account individualAccount = RI_TestUtility.createAccount('Test Individual Account');
        individualAccount.VRNA__Account_Manager__c = accountManagerUser.Id;
        individualAccount.VRNA__Primary_Producer__c = producerUser.Id;
        individualAccount.VRNA__House_Account__c = false;
        
        // Create Business Account
        Account businessAccount = RI_TestUtility.createAccountCL('Test Business Account');
        businessAccount.VRNA__Account_Manager__c = accountManagerUser.Id;
        businessAccount.VRNA__Primary_Producer__c = producerUser.Id;
        businessAccount.VRNA__House_Account__c = false;        
        insert new List<Account>{individualAccount, businessAccount};
            }
    
    @isTest
    static void businessOfferingCreation() {
        // Fetch accounts created in setup
        Account businessAccount = [SELECT Id, Name, RecordType.DeveloperName, VRNA__Primary_Producer__c, VRNA__Account_Manager__c, 
                                   VRNA__House_Account__c
                                   FROM Account WHERE Name = 'Test Business Account' LIMIT 1];
        
        Product_Offering__c businessOffering = new Product_Offering__c(
            Is_it_currently_Insured__c = 'Yes',
            Info_unavailable_needs_instant_quote__c = true,
            Policy_Type__c = 'Surety',
            Master_Account__c = businessAccount.Id
        );
        
        // Trigger the handler by inserting Product Offerings
        Test.startTest();
        insert businessOffering;
        Test.stopTest();
        
        // Fetch the updated Product Offerings
        businessOffering = [SELECT Id, Master_Account__c, Policy_Type__c, Cross_Sell_Policy__c 
                            FROM Product_Offering__c 
                            WHERE Master_Account__c = :businessAccount.Id LIMIT 1];
        
        
        // Fetch the policies created by the handler
        VRNA__Policy__c businessPolicy = [SELECT Id, VRNA__Account__c, VRNA__Policy_Type__c, RecordTypeId, 
                                          VRNA__Department__c, VRNA__Primary_Producer__c, VRNA__Account_Manager__c, 
                                          VRNA__House__c, VRNA__Status__c,
                                          Cross_Sell__c, Cross_Sell_Source__c 
                                          FROM VRNA__Policy__c 
                                          WHERE Id = :businessOffering.Cross_Sell_Policy__c LIMIT 1];
        
        System.assertEquals(businessPolicy.VRNA__Policy_Type__c, businessOffering.Policy_Type__c, 'Business Policy and Business offering policy type should match.');
        
        // Verify offering is linked to correct Policy and Account
        System.assertEquals(businessPolicy.Id, businessOffering.Cross_Sell_Policy__c, 'Business offering should be linked to a policy.');
        System.assertEquals(businessAccount.Id, businessPolicy.VRNA__Account__c, 'Business Policy should be linked to correct Account.');
        System.assertEquals(businessAccount.Id, businessOffering.Master_Account__c, 'Business Offering should be linked to correct Account.');
        
        // Verify record type and department
        System.assertEquals(RI_Product_OfferingHandler.POLICY_PROSPECTIVE_CL, businessPolicy.RecordTypeId, 'Business account should get commercial policy record type.');
        System.assertEquals('Commercial', businessPolicy.VRNA__Department__c, 'Business policy should have Commercial department.');
        
        // Verify that additional fields are populated correctly
        System.assertEquals(businessAccount.VRNA__Primary_Producer__c, businessPolicy.VRNA__Primary_Producer__c, 'Business Policy Primary Producer should match Account.');
        System.assertEquals(businessAccount.VRNA__Account_Manager__c, businessPolicy.VRNA__Account_Manager__c, 'Business Policy Account Manager should match Account.');
        System.assertEquals(businessAccount.VRNA__House_Account__c, businessPolicy.VRNA__House__c, 'Business Policy House flag should match Account.');
        
        // Verify status
        System.assertEquals('Pre-Qualification', businessPolicy.VRNA__Status__c, 'Business Policy should have status set to Pre-Qualification.');
        
        // Verify cross sell flags
        System.assertEquals(true, businessPolicy.Cross_Sell__c, 'Business Policy should have Cross_Sell__c set to true.');
        System.assertEquals('Identified Offering', businessPolicy.Cross_Sell_Source__c, 'Business Policy should have Cross_Sell_Source__c set to "Identified Offering".');
    }
    @isTest
    static void individualOfferingCreation() {
        // Fetch the Individual Account created in setup
        Account individualAccount = [SELECT Id, Name, VRNA__Primary_Producer__c, VRNA__Account_Manager__c, 
                                     VRNA__House_Account__c
                                     FROM Account WHERE Name = 'Test Individual Account' LIMIT 1];
        
        // Create Individual Product Offering
        Product_Offering__c individualOffering = new Product_Offering__c(
            Is_it_currently_Insured__c = 'No',
            Info_unavailable_needs_instant_quote__c = false,
            Policy_Type__c = 'Motorcycle',
            Master_Account__c = individualAccount.Id
        );
        
        // Trigger the handler by inserting the Product Offering
        Test.startTest();
        insert individualOffering;
        Test.stopTest();
        
        // Fetch the updated Product Offering
        individualOffering = [SELECT Id, Master_Account__c, Policy_Type__c, Cross_Sell_Policy__c 
                              FROM Product_Offering__c 
                              WHERE Master_Account__c = :individualAccount.Id LIMIT 1];
        
        // Fetch the policy created by the handler
        VRNA__Policy__c individualPolicy = [SELECT Id, VRNA__Account__c, VRNA__Policy_Type__c, RecordTypeId, 
                                            VRNA__Department__c, VRNA__Primary_Producer__c, VRNA__Account_Manager__c, 
                                            VRNA__House__c, VRNA__Status__c,
                                            Cross_Sell__c, Cross_Sell_Source__c 
                                            FROM VRNA__Policy__c 
                                            WHERE Id = :individualOffering.Cross_Sell_Policy__c LIMIT 1];
        
        // Verify that the created Policy matches the Offering details
        System.assertEquals(individualPolicy.VRNA__Policy_Type__c, individualOffering.Policy_Type__c, 'Individual Policy and Offering policy type should match.');
        
        // Verify offering is linked to correct Policy and Account
        System.assertEquals(individualPolicy.Id, individualOffering.Cross_Sell_Policy__c, 'Individual Offering should be linked to a policy.');
        System.assertEquals(individualAccount.Id, individualPolicy.VRNA__Account__c, 'Individual Policy should be linked to the correct Account.');
        System.assertEquals(individualAccount.Id, individualOffering.Master_Account__c, 'Individual Offering should be linked to the correct Account.');
        
        // Verify record type and department for individual policy
        System.assertEquals(RI_Product_OfferingHandler.POLICY_PROSPECTIVE_PL, individualPolicy.RecordTypeId, 'Individual account should get personal lines policy record type.');
        System.assertEquals('Personal', individualPolicy.VRNA__Department__c, 'Individual policy should have Personal department.');
        
        // Verify additional field mappings
        System.assertEquals(individualAccount.VRNA__Primary_Producer__c, individualPolicy.VRNA__Primary_Producer__c, 'Individual Policy Primary Producer should match Account.');
        System.assertEquals(individualAccount.VRNA__Account_Manager__c, individualPolicy.VRNA__Account_Manager__c, 'Individual Policy Account Manager should match Account.');
        System.assertEquals(individualAccount.VRNA__House_Account__c, individualPolicy.VRNA__House__c, 'Individual Policy House flag should match Account.');
        
        // Verify status
        System.assertEquals('Pre-Qualification', individualPolicy.VRNA__Status__c, 'Individual Policy should have status set to Pre-Qualification.');
        
        // Verify cross-sell flags
        System.assertEquals(true, individualPolicy.Cross_Sell__c, 'Individual Policy should have Cross_Sell__c set to true.');
        System.assertEquals('Identified Offering', individualPolicy.Cross_Sell_Source__c, 'Individual Policy should have Cross_Sell_Source__c set to "Identified Offering".');
    }
    @isTest
    static void personalPolicyRestrictedPicklist() {
        // Fetch the Individual Account created in setup
        Account individualAccount = [SELECT Id, Name, VRNA__Primary_Producer__c, VRNA__Account_Manager__c, 
                                     VRNA__House_Account__c
                                     FROM Account WHERE Name = 'Test Individual Account' LIMIT 1];
        
        // Create Individual Product Offering with Policy Type 'Surety'
        Product_Offering__c individualOffering = new Product_Offering__c(
            Is_it_currently_Insured__c = 'No',
            Info_unavailable_needs_instant_quote__c = false,
            Policy_Type__c = 'Surety',
            Master_Account__c = individualAccount.Id
        );
        
        // Trigger the handler by inserting the Product Offering
        Test.startTest();
        insert individualOffering;
        Test.stopTest();
        
        // Fetch the updated Product Offering
        individualOffering = [SELECT Id, Master_Account__c, Policy_Type__c, Cross_Sell_Policy__c 
                              FROM Product_Offering__c 
                              WHERE Master_Account__c = :individualAccount.Id LIMIT 1];
        
        // Verify that no policy shell was created
        System.assertEquals(null, individualOffering.Cross_Sell_Policy__c, 'No policy should be created for Restricted Picklist.');
    }
    @isTest
    static void commercialPolicyRestrictedPicklist() {
        // Fetch the Business Account created in setup
        Account businessAccount = [SELECT Id, Name, RecordType.DeveloperName, VRNA__Primary_Producer__c, VRNA__Account_Manager__c, 
                                   VRNA__House_Account__c
                                   FROM Account WHERE Name = 'Test Business Account' LIMIT 1];
        
        // Create Business Product Offering with Policy Type 'Homeowners'
        Product_Offering__c businessOffering = new Product_Offering__c(
            Is_it_currently_Insured__c = 'Yes',
            Info_unavailable_needs_instant_quote__c = true,
            Policy_Type__c = 'Homeowners',
            Master_Account__c = businessAccount.Id
        );
        
        // Trigger the handler by inserting the Product Offering
        Test.startTest();
        insert businessOffering;
        Test.stopTest();
        
        // Fetch the updated Product Offering
        businessOffering = [SELECT Id, Master_Account__c, Policy_Type__c, Cross_Sell_Policy__c 
                            FROM Product_Offering__c 
                            WHERE Master_Account__c = :businessAccount.Id LIMIT 1];
        
        // Verify that no policy shell was created
        System.assertEquals(null, businessOffering.Cross_Sell_Policy__c, 'No policy should be created for Restricted Picklist.');
    }
    
    @isTest
    static void testNullAccountHandling() {
        // Create Product Offering with null account
        Product_Offering__c nullAccountOffering = new Product_Offering__c(
            Is_it_currently_Insured__c = 'Yes',
            Policy_Type__c = 'Auto',
            Master_Account__c = null
        );
        
        Test.startTest();
        insert nullAccountOffering;
        Test.stopTest();
        
        // Verify no cross-sell policy was created
        nullAccountOffering = [SELECT Id, Cross_Sell_Policy__c FROM Product_Offering__c WHERE Id = :nullAccountOffering.Id];
        System.assertEquals(null, nullAccountOffering.Cross_Sell_Policy__c, 'No policy should be created when Master_Account__c is null');
    }
}