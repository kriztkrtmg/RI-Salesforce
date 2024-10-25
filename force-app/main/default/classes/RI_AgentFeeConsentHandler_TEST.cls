@IsTest
public class with sharing RI_AgentFeeConsentHandler_TEST {

    // @IsTest
    // public static void testSendConsentForm_Success() {
    //     // Setup test data
    //     VRNA__Policy__c policy = new VRNA__Policy__c(
    //         VRNA__Primary_Producer__r = new Contact(Email = 'producer@example.com')
    //     );
    //     insert policy;

    //     // Mock the method to return the policy
    //     Test.startTest();
    //     // Assuming RI_PolicySelector.getPolicyById is a static method that needs to be mocked
    //     // You would need to implement a mock class or use a mocking framework
    //     // For example:
    //     // Test.setMock(RI_PolicySelector.class, new MockPolicySelector(policy.Id, policy));

    //     // Create a contact to associate with the policy
    //     Contact contact = new Contact(Email = 'contact@example.com');
    //     insert contact;

    //     // Call the method
    //     String result = RI_AgentFeeConsentHandler.sendConsentForm(policy.Id);
    //     Test.stopTest();

    //     // Verify the result
    //     System.assertEquals('Consent Fee is sent successfully', result);
    // }

    // @IsTest
    // static void testSendConsentForm_NullRecordId() {
    //     Test.startTest();
    //     String result = RI_AgentFeeConsentHandler.sendConsentForm(null);
    //     Test.stopTest();

    //     // Verify that the method handles null gracefully
    //     System.assertEquals(null, result);
    // }

    // @IsTest
    // static void testSendConsentForm_BlankRecordId() {
    //     Test.startTest();
    //     String result = RI_AgentFeeConsentHandler.sendConsentForm('');
    //     Test.stopTest();

    //     // Verify that the method handles blank record ID gracefully
    //     System.assertEquals(null, result);
    // }

    // @IsTest
    // static void testSendConsentForm_NoPoliciesFound() {
    //     // Setup test data
    //     Id recordId = '001XXXXXXXXXXXX'; // Use a dummy Id that doesn't correspond to any policy

    //     Test.startTest();
    //     String result = RI_AgentFeeConsentHandler.sendConsentForm(recordId);
    //     Test.stopTest();

    //     // Verify that the method handles no policies found gracefully
    //     System.assertEquals(null, result);
    // }

    // @IsTest
    // static void testGetAgentFeeConsentFormEmailTemplate_Success() {
    //     // Setup test data
    //     EmailTemplate emailTemplate = new EmailTemplate(
    //         DeveloperName = 'Agent_Fee_Consent_Form_A',
    //         Subject = 'Test Subject',
    //         Body = 'Test Body',
    //         IsActive = true
    //     );
    //     insert emailTemplate;

    //     // Call the method
    //     Id templateId = RI_AgentFeeConsentHandler.getAgentFeeConsentFormEmailTemplate();

    //     // Verify the result
    //     System.assertNotEquals(null, templateId);
    // }

    // @IsTest
    // static void testGetAgentFeeConsentFormEmailTemplate_NoTemplateFound() {
    //     // Test the scenario where no template is found
    //     Test.startTest();
    //     try {
    //         Id templateId = RI_AgentFeeConsentHandler.getAgentFeeConsentFormEmailTemplate();
    //         System.assert(false, 'Expected an exception to be thrown');
    //     } catch (AuraHandledException e) {
    //         System.assert(e.getMessage().contains('No rows found'));
    //     }
    //     Test.stopTest();
    // }
}