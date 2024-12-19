@IsTest
public class RI_QuickProposal_TEST {
    
	@isTest
    public static void testCreateAccount_withValidData() {
        // Arrange: Create a map with account data
        Map<String, String> accountData = new Map<String, String>();
        accountData.put('Name', 'Test Account');
        accountData.put('VRNA__First_Name__c', 'John');
        accountData.put('VRNA__Last_Name__c', 'Doe');
        accountData.put('Phone', '1234567890');
        accountData.put('VRNA__Cell_Phone__c', '0987654321');
        accountData.put('VRNA__Email__c', 'john.doe@example.com');
        accountData.put('VRNA__Federal_TaxID__c', '123456789');
        accountData.put('VRNA__Date_Business_Started__c', '2022-01-01');
        accountData.put('Lob', 'Personal');
        accountData.put('ShippingStreet', '123 Main St');
        accountData.put('ShippingCity', 'Sample City');
        accountData.put('ShippingStateCode', 'CA');
        accountData.put('ShippingPostalCode', '90001');
        accountData.put('Mailing_County__c', 'Sample County');
        accountData.put('VRNA__Referral_Source__c', 'Referral Source');
        
        // Act: Call the method to create the account and policy
        Test.startTest();
        Id policyId = RI_QuickProposal.createAccount(accountData);
        Test.stopTest();
        
        // Assert: Validate the account and policy were created
        Account createdAccount = [SELECT Name, VRNA__First_Name__c, VRNA__Last_Name__c, Phone FROM Account WHERE Id = :policyId];
        VRNA__Policy__c createdPolicy = [SELECT VRNA__Account__c, VRNA__Status__c, VRNA__Effective_Date__c FROM VRNA__Policy__c WHERE Id = :policyId];
        
        System.assertNotEquals(null, createdAccount, 'Account should be created');
        System.assertEquals('Test Account', createdAccount.Name, 'Account Name should match');
        System.assertEquals('John', createdAccount.VRNA__First_Name__c, 'First Name should match');
        System.assertEquals('Doe', createdAccount.VRNA__Last_Name__c, 'Last Name should match');
        
        System.assertNotEquals(null, createdPolicy, 'Policy should be created');
        System.assertEquals('Pre-Qualification', createdPolicy.VRNA__Status__c, 'Policy Status should be Pre-Qualification');
    }

    @isTest
    public static void testCreateAccount_missingRequiredFields() {
        // Arrange: Create a map with missing required fields (e.g., Name)
        Map<String, String> accountData = new Map<String, String>();
        accountData.put('VRNA__First_Name__c', 'John');
        accountData.put('VRNA__Last_Name__c', 'Doe');
        
        // Act: Call the method to create the account and policy
        Test.startTest();
        Id policyId = RI_QuickProposal.createAccount(accountData);
        Test.stopTest();
        
        // Assert: Ensure no account or policy is created due to missing required fields
        System.assertEquals(null, policyId, 'Policy should not be created due to missing Name field');
    }

    @isTest
    public static void testCreateAccount_withException() {
        // Arrange: Create a map with invalid data to trigger an exception
        Map<String, String> accountData = new Map<String, String>();
        accountData.put('Name', 'Test Account');
        accountData.put('VRNA__First_Name__c', 'John');
        accountData.put('VRNA__Last_Name__c', 'Doe');
        accountData.put('Phone', 'invalidPhoneNumber');  // Invalid phone number
        
        // Act and Assert: Ensure an exception is thrown due to invalid data
        try {
            Test.startTest();
            RI_QuickProposal.createAccount(accountData);
            Test.stopTest();
            System.assert(false, 'Exception should have been thrown due to invalid phone number');
        } catch (AuraHandledException e) {
            System.assert(e.getMessage().contains('Error creating account'), 'Exception message should contain error details');
        }
    }
    
}