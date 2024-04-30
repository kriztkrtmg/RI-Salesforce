@IsTest
public class RI_Policy_UpdateStatus_TEST {
  @IsTest
  public static void updateStatusToFlatCancellation() {
    List<User> users = new List<User>();
    User adminUser = RI_TestUtility.createAdminUser();
    adminUser.VRNA__Account_Manager__c = true;
    update adminUser;

    Account testAccount = RI_TestUtility.createAccount('Rengade Test Account');
    System.runAs(adminUser) {
      insert testAccount;
    }

    Account issuingCompany = RI_TestUtility.createAccount('Issuing Carrier');
    issuingCompany.VRNA__Issuing_Carrier__c = true;
    issuingCompany.VRNA__Billing_Company__c = true;
    issuingCompany.RecordTypeId = RI_TestUtility.ACCOUNT_BILLING_COMPANY;
    
    System.runAs(adminUser) {
      insert issuingCompany;
    }

    VRNA__Policy__c policy = RI_TestUtility.createPolicy(testAccount.Id, 'New', false);
    policy.RecordTypeId = RI_TestUtility.POLICY_PERSONAL_WRITTEN_ID;
    policy.VRNA__Account_Manager__c = adminUser.Id;
    policy.VRNA__Primary_Producer__c = adminUser.Id;
  	policy.VRNA__Policy_Number__c = '12345678';
    policy.Payment_Type__c = 'Credit Card';
    policy.Agent_of_Record__c = 'Mid-Term AOR';
    policy.VRNA__Billing_Type__c = 'Agency';
    policy.VRNA__Policy_Issuing_State_picklist__c = 'GA';
    policy.VRNA__Issuing_Carrier__c = issuingCompany.Id;
    policy.VRNA__Billing_Company__c = issuingCompany.Id;
    policy.Approval_Status__c = 'Submitted';
    policy.Date_Bound__c = System.today();
    policy.VRNA__Status__c = 'Non-Renewed';

  	System.runAs(adminUser) {
      insert policy;
    }
    
    //Update cancellation date
    Date yesterday = Date.today().addDays(-1);
    policy.VRNA__Cancellation_Date__c = yesterday;
    System.runAs(adminUser) {
    	update policy;
    }

    VRNA__Policy__c updatedPolicy = [SELECT Id, VRNA__Status__c FROM VRNA__Policy__c WHERE Id = :policy.Id];
    Test.startTest();
    System.assertEquals('Flat Cancelled', updatedPolicy.VRNA__Status__c, 'The status should be flat cancelled.');
    Test.stopTest();
  }
}