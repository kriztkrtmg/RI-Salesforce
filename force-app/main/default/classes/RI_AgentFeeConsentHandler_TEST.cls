@SuppressWarnings('PMD.MethodNamingConventions,PMD.ApexAssertionsShouldIncludeMessage,PMD.ExcessiveParameterList')
@IsTest
public class RI_AgentFeeConsentHandler_TEST {
    // Create User Profile
    private static Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer'].Id;

    private static User createTestUser (String firstName, String lastName, String email) {
        User user = RI_TestUtility.createUser (firstName, lastName, profileId);
        user.Username = email;
        user.Email = email;
        user.Id = null; // Resetting Id to ensure it's a new user
        return user;
    }
    
    private static User createTestUser (String firstName, String lastName, String email, Boolean producer) {
        User user = RI_TestUtility.createUser (firstName, lastName, profileId);
        user.Username = email;
        user.Email = email;
        user.Id = null; // Resetting Id to ensure it's a new user
        if(producer){
            user.VRNA__Producer__c = true;
        }else{
            user.VRNA__Account_Manager__c = true;
        }
        return user;
    }


    private static VRNA__Policy__c createTestPolicy(Id producerId, Id accountId, Decimal agentFee) {
        VRNA__Policy__c policy = new VRNA__Policy__c();
        policy.VRNA__Primary_Producer__c = producerId;
        policy.VRNA__Account__c = accountId;
        policy.VRNA__Custom_Fee_2__c = agentFee;
        return policy;
    }
    
     private static VRNA__Policy__c createProspectiveTestPolicy(Id producerId, Id accountId, Decimal agentFee) {
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(accountId,'Pending',false);
        policy.VRNA__Primary_Producer__c = producerId;
        policy.VRNA__Custom_Fee_2__c = agentFee;
        return policy;
    }

    /*private static VRNA__Policy__c createRemarketTestPolicy(Id accountManager, Id accountId, Decimal agentFee) {
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(accountId,'Pending',false);
        policy.recordTypeId = RI_TestUtility.POLICY_REMARKET;
        policy.VRNA__Account_Manager__c = accountManager;
        policy.VRNA__Custom_Fee_2__c = agentFee;
        return policy;
    }*/

    private static void createTestContact(Id accountId, String lastName, String email) {
        Contact contact = new Contact(LastName = lastName, Email = email, AccountId = accountId);
        insert contact;
    }

    @IsTest
    static void testSendConsentForm_Success() {
        User userA = createTestUser ('Test', 'User  A', 'test.user.a@yopmail.com');
        insert userA;

        Account accountA = RI_TestUtility.createAccount('Rengade Test Account');
        insert accountA;

        VRNA__Policy__c policy = createTestPolicy(userA.Id, accountA.Id, 100);
        insert policy;

        createTestContact(accountA.Id, 'TestContact', 'contact@example.com');

        Test.startTest();
        String result = RI_AgentFeeConsentHandler.sendConsentForm(policy.Id);
        Test.stopTest();

        System.assertEquals('Consent Form is sent successfully', result);
    }

    @IsTest
    static void testSendConsentForm_NoContact() {
        User userA = createTestUser ('Test', 'User  A', 'test.user.a@yopmail.com');
        insert userA;

        Account accountA = RI_TestUtility.createAccount('Rengade Test Account');
        insert accountA;

        VRNA__Policy__c policy = createTestPolicy(userA.Id, accountA.Id, 100);
        insert policy;

        Test.startTest();
        delete [SELECT Id FROM Contact WHERE AccountId = :accountA.Id];

        try {
            RI_AgentFeeConsentHandler.sendConsentForm(policy.Id);
            System.assert(false, 'Expected AuraHandledException was not thrown');
        } catch (AuraHandledException e) {
            System.assertEquals('No contacts found for this policy. Please ensure there is at least one contact associated with an email address.', e.getMessage());
        }
        Test.stopTest();
    }


    @IsTest
    static void testSendConsentForm_PolicyNotFound() {
        Test.startTest();
        try {
            RI_AgentFeeConsentHandler.sendConsentForm(null);
            System.assert(false, 'Expected AuraHandledException was not thrown');
        } catch (AuraHandledException e) {
            System.assertEquals('Policy Id is needed for sending Agent Fee Consent Fee', e.getMessage());
        }
        Test.stopTest();
    }

    @IsTest
    static void testPatchAgentFee_Success() {
        User userA = createTestUser ('Test', 'User  A', 'test.user.a@yopmail.com');
        insert userA;

        Account accountA = RI_TestUtility.createAccount('Rengade Test Account');
        insert accountA;

        VRNA__Policy__c policy = createTestPolicy(userA.Id, accountA.Id, 100);
        insert policy;

        Decimal originalFee = policy.VRNA__Custom_Fee_2__c;
        Decimal newFee = 150;

        Test.startTest();
        String result = RI_AgentFeeConsentHandler.patchAgentFee(policy.Id, newFee);
        Test.stopTest();

        System.assertEquals('Agent Fee is patched', result);

        policy = [SELECT VRNA__Custom_Fee_2__c FROM VRNA__Policy__c WHERE Id = :policy.Id];
        System.assertNotEquals(originalFee, policy.VRNA__Custom_Fee_2__c, 'Agent Fee should have changed');
        System.assertEquals(newFee, policy.VRNA__Custom_Fee_2__c, 'Agent Fee should be updated to the new value');
    }


   @IsTest
    static void testPatchAgentFee_ZeroAgentFee() {
        User userA = createTestUser  ('Test', 'User   A', 'test.user.a@yopmail.com');
        insert userA;

        Account accountA = RI_TestUtility.createAccount('Rengade Test Account');
        insert accountA;

        VRNA__Policy__c policy = createTestPolicy(userA.Id, accountA.Id, 100);
        insert policy;

        Test.startTest();
        try {
            RI_AgentFeeConsentHandler.patchAgentFee(policy.Id, 0);
            System.assert(false, 'Expected AuraHandledException was not thrown');
        } catch (AuraHandledException e) {
            System.assertEquals('Policy ID or new Agent Fee is null or zero.', e.getMessage());
        }
        Test.stopTest();
    }

    @IsTest
static void testPatchAgentFee_PolicyNotFound() {
    Test.startTest();
    try {
        RI_AgentFeeConsentHandler.patchAgentFee(null, 100);
        System.assert(false, 'Expected AuraHandledException was not thrown');
    } catch (AuraHandledException e) {
        System.assertEquals('Policy ID or new Agent Fee is null or zero.', 
            e.getMessage());
    }
    Test.stopTest();
}
}