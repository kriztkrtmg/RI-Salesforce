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
        policy.Agent_of_Record__c = 'Mid-Term AOR';
        policy.VRNA__Billing_Type__c = 'Agency';
        policy.VRNA__Policy_Issuing_State_picklist__c = 'GA';
        policy.VRNA__Issuing_Carrier__c = issuingCompany.Id;
        policy.VRNA__Billing_Company__c = issuingCompany.Id;
        policy.Approval_Status__c = 'Submitted';
        policy.Date_Bound__c = System.today();
        policy.VRNA__Status__c = 'Non-Renewed';
        policy.VRNA__Effective_Date__c = Date.today(); // Add effective date for the test
        policy.VRNA__Expiration_Date__c = Date.today().addYears(1); // Add expiration date for validation

        System.runAs(adminUser) {
            insert policy;
        }

        // Create old policy record for comparison
        VRNA__Policy__c oldPolicy = policy.clone(true, true, true, true);

        //Update cancellation date to yesterday (before effective date)
        Date yesterday = Date.today().addDays(-1);
        policy.VRNA__Cancellation_Date__c = yesterday;

        // Call the method directly instead of relying on trigger
        List<VRNA__Policy__c> oldPolicies = new List<VRNA__Policy__c>{ oldPolicy };
        List<VRNA__Policy__c> newPolicies = new List<VRNA__Policy__c>{ policy };

        RI_PolicyUpdateHelper.updatePolicyStatus(oldPolicies, newPolicies);

        // Verify the status was updated to 'Flat Cancelled'
        System.assertEquals(
            'Flat Cancelled',
            policy.VRNA__Status__c,
            'The status should be flat cancelled when cancellation date is before effective date.'
        );
    }

    @IsTest
    public static void updateStatusToFlatCancellationWithEffectiveDateChange() {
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
        policy.Agent_of_Record__c = 'Mid-Term AOR';
        policy.VRNA__Billing_Type__c = 'Agency';
        policy.VRNA__Policy_Issuing_State_picklist__c = 'GA';
        policy.VRNA__Issuing_Carrier__c = issuingCompany.Id;
        policy.VRNA__Billing_Company__c = issuingCompany.Id;
        policy.Approval_Status__c = 'Submitted';
        policy.Date_Bound__c = System.today();
        policy.VRNA__Status__c = 'Non-Renewed';
        policy.VRNA__Effective_Date__c = Date.today().addDays(5); // Future effective date
        policy.VRNA__Expiration_Date__c = Date.today().addYears(1); // Add expiration date for validation
        policy.VRNA__Cancellation_Date__c = Date.today().addDays(3); // Cancellation date before effective date

        System.runAs(adminUser) {
            insert policy;
        }

        // Create old policy record for comparison
        VRNA__Policy__c oldPolicy = policy.clone(true, true, true, true);
        oldPolicy.VRNA__Effective_Date__c = Date.today(); // Old effective date was today

        // Update effective date to a date after cancellation date
        policy.VRNA__Effective_Date__c = Date.today().addDays(5);

        // Call the method directly
        List<VRNA__Policy__c> oldPolicies = new List<VRNA__Policy__c>{ oldPolicy };
        List<VRNA__Policy__c> newPolicies = new List<VRNA__Policy__c>{ policy };

        RI_PolicyUpdateHelper.updatePolicyStatus(oldPolicies, newPolicies);

        // Verify the status was updated to 'Flat Cancelled'
        System.assertEquals(
            'Flat Cancelled',
            policy.VRNA__Status__c,
            'The status should be flat cancelled when effective date changes to after cancellation date.'
        );
    }

    @IsTest
    public static void noStatusChangeWhenCancellationDateAfterEffectiveDate() {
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
        policy.Agent_of_Record__c = 'Mid-Term AOR';
        policy.VRNA__Billing_Type__c = 'Agency';
        policy.VRNA__Policy_Issuing_State_picklist__c = 'GA';
        policy.VRNA__Issuing_Carrier__c = issuingCompany.Id;
        policy.VRNA__Billing_Company__c = issuingCompany.Id;
        policy.Approval_Status__c = 'Submitted';
        policy.Date_Bound__c = System.today();
        policy.VRNA__Status__c = 'Non-Renewed';
        policy.VRNA__Effective_Date__c = Date.today(); // Effective date today
        policy.VRNA__Expiration_Date__c = Date.today().addYears(1); // Add expiration date for validation
        policy.VRNA__Cancellation_Date__c = Date.today().addDays(5); // Cancellation date after effective date

        System.runAs(adminUser) {
            insert policy;
        }

        // Create old policy record for comparison
        VRNA__Policy__c oldPolicy = policy.clone(true, true, true, true);
        oldPolicy.VRNA__Cancellation_Date__c = null; // No cancellation date before

        // Call the method directly
        List<VRNA__Policy__c> oldPolicies = new List<VRNA__Policy__c>{ oldPolicy };
        List<VRNA__Policy__c> newPolicies = new List<VRNA__Policy__c>{ policy };

        RI_PolicyUpdateHelper.updatePolicyStatus(oldPolicies, newPolicies);

        // Verify the status was NOT changed to 'Flat Cancelled'
        System.assertEquals(
            'Non-Renewed',
            policy.VRNA__Status__c,
            'The status should not change when cancellation date is after effective date.'
        );
    }

    @IsTest
    public static void noStatusChangeWhenDatesNotChanged() {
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
        policy.Agent_of_Record__c = 'Mid-Term AOR';
        policy.VRNA__Billing_Type__c = 'Agency';
        policy.VRNA__Policy_Issuing_State_picklist__c = 'GA';
        policy.VRNA__Issuing_Carrier__c = issuingCompany.Id;
        policy.VRNA__Billing_Company__c = issuingCompany.Id;
        policy.Approval_Status__c = 'Submitted';
        policy.Date_Bound__c = System.today();
        policy.VRNA__Status__c = 'Non-Renewed';
        policy.VRNA__Effective_Date__c = Date.today();
        policy.VRNA__Expiration_Date__c = Date.today().addYears(1); // Add expiration date for validation
        policy.VRNA__Cancellation_Date__c = Date.today().addDays(-1);

        System.runAs(adminUser) {
            insert policy;
        }

        // Create old policy record with same dates
        VRNA__Policy__c oldPolicy = policy.clone(true, true, true, true);

        // Call the method directly - no date changes
        List<VRNA__Policy__c> oldPolicies = new List<VRNA__Policy__c>{ oldPolicy };
        List<VRNA__Policy__c> newPolicies = new List<VRNA__Policy__c>{ policy };

        RI_PolicyUpdateHelper.updatePolicyStatus(oldPolicies, newPolicies);

        // Verify the status was NOT changed
        System.assertEquals(
            'Non-Renewed',
            policy.VRNA__Status__c,
            'The status should not change when dates are not modified.'
        );
    }
}
