/**
 * @description Test class for RI_PolicyRemarketScheduler class.
 * This class contains test methods to verify the functionality of policy remarketing scheduler
 * for both monoline and package policies.
 * @author Suman
 * @LastModifiedBy: Sandeep
 * @date 2025-06-02
 */
@IsTest
public class RI_PolicyRemarketScheduler_TEST {
    /**
     * @description Record type ID for Prospective Personal Lines policy
     */
    @TestVisible
    static final Id POLICY_PROSPECTIVE_PL = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
        .get('Prospective_PL')
        .getRecordTypeId();

    /**
     * @description Record type ID for Prospective Personal Lines LOB policy
     */
    @TestVisible
    static final Id POLICY_PROSPECTIVE_PL_LOB = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
        .get('Prospective_PL_LOB')
        .getRecordTypeId();

    /**
     * @description Test method to verify the remarketing functionality for a monoline policy.
     * Creates a test auto policy and verifies that it is properly cloned during the remarketing process.
     * @see RI_PolicyRemarketScheduler
     */
    @IsTest
    static void testMonolinePolicyRenewal() {
        // Verify object access before proceeding
        if (
            !Schema.SObjectType.VRNA__Policy__c.isAccessible() ||
            !Schema.SObjectType.VRNA__Policy__c.isCreateable() ||
            !Schema.SObjectType.VRNA__Policy__c.isUpdateable()
        ) {
            System.assert(false, 'Insufficient access to Policy object');
            return;
        }

        User user = RI_TestUtility.createAdminUser();
        user.VRNA__Account_Manager__c = true;
        update user;
        System.runAs(user) {
            AcctSeed__Billing_Format__c billingFormat = RI_TestUtility.createBillingFormat();
            insert billingFormat;

            AcctSeed__GL_Account__c bank = RI_TestUtility.createBankAccount();
            insert bank;

            AcctSeed__Ledger__c ledger = RI_TestUtility.createLedger(billingFormat.Id, bank.Id);
            ledger.Name = 'Renegade Insurance LLC';
            insert ledger;

            Account billingCompany = RI_TestUtility.createCarrierAccount('TestCarrier');
            insert billingCompany;

            Account testAccount = RI_TestUtility.createAccount('Test Account');
            testAccount.Agency__c = 'Renegade Insurance LLC';
            testAccount.Branch__c = 'Platform';
            insert testAccount;

            VRNA__Policy__c autoPolicy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
            autoPolicy.RecordTypeId = POLICY_PROSPECTIVE_PL;
            autoPolicy.VRNA__Status__c = 'Pre-Qualification';
            autoPolicy.VRNA__Effective_Date__c = Date.today();
            autoPolicy.VRNA__Expiration_Date__c = Date.today().addDays(90);
            autoPolicy.Policy_Term__c = 'Other';
            autoPolicy.VRNA__Billing_Frequency__c = 'Full Payment';
            autoPolicy.VRNA__Policy_Type__c = 'Personal Auto';
            autoPolicy.VRNA__Account_Manager__c = user.Id;
            //autoPolicy.VRNA__Primary_Producer__c = user.Id;
            autoPolicy.VRNA__Agency__c = 'Renegade Insurance LLC';
            autoPolicy.VRNA__Branch__c = 'Platform';
            autoPolicy.VRNA__Department__c = 'Personal';
            autoPolicy.VRNA__House__c = true;

            insert autoPolicy;

            Proposed_Carrier__c proposedCarrier = RI_TestUtility.createProposedCarrier(
                billingCompany.Id,
                autoPolicy.Id
            );
            proposedCarrier.Status__c = 'Won';
            insert proposedCarrier;

            autoPolicy.RecordTypeId = RI_PolicyHelper.PL_TO_RTID.get(RI_PolicyHelper.WRITTEN_PL);
            autoPolicy.Approval_Status__c = 'Submitted';
            autoPolicy.VRNA__Status__c = 'New';
            autoPolicy.Date_Bound__c = Date.today();
            autoPolicy.VRNA__Agency_Code__c = 'AGC123';
            autoPolicy.VRNA__Policy_Number__c = 'POL1234567';
            autoPolicy.VRNA__Billing_Company__c = billingCompany.Id;
            autoPolicy.VRNA__Billing_Type__c = 'Agency';
            autoPolicy.Payment_Type__c = 'ACH / EFT';
            autoPolicy.VRNA__Address_1__c = '655 Unisia Drive';
            autoPolicy.VRNA__City__c = 'Monroe';
            autoPolicy.VRNA__Postal_Code__c = '30655';
            autoPolicy.VRNA__State_txt__c = 'GA';
            autoPolicy.VRNA__Policy_Issuing_State_picklist__c = 'GA';
            update autoPolicy;

            // Execute the batch
            Test.startTest();
            RI_PolicyRemarketScheduler policyRemarketBatch = new RI_PolicyRemarketScheduler();
            Database.executeBatch(policyRemarketBatch);
            Test.stopTest();

            // Verify that new policies are created
            Integer renewalAutoPolicy = [
                SELECT COUNT()
                FROM VRNA__Policy__c
                WHERE VRNA__Prior_Expired_Policy__c = :autoPolicy.Id
            ];
            System.assertEquals(1, renewalAutoPolicy, 'Policy could not be cloned');
        }
    }

    /**
     * @description Test method to verify the remarketing functionality for a package policy.
     * Creates a test package policy with multiple LOB policies and verifies that all policies
     * are properly cloned during the remarketing process.
     * @see RI_PolicyRemarketScheduler
     */
    @IsTest
    static void testPackagePolicyRenewal() {
        // Verify object access before proceeding
        if (
            !Schema.SObjectType.VRNA__Policy__c.isAccessible() ||
            !Schema.SObjectType.VRNA__Policy__c.isCreateable() ||
            !Schema.SObjectType.VRNA__Policy__c.isUpdateable()
        ) {
            System.assert(false, 'Insufficient access to Policy object');
            return;
        }

        List<Id> expiringPolicyIds = new List<Id>();

        User user = RI_TestUtility.createAdminUser();
        user.VRNA__Account_Manager__c = true;
        update user;
        System.runAs(user) {
            AcctSeed__Billing_Format__c billingFormat = RI_TestUtility.createBillingFormat();
            insert billingFormat;

            AcctSeed__GL_Account__c bank = RI_TestUtility.createBankAccount();
            insert bank;

            AcctSeed__Ledger__c ledger = RI_TestUtility.createLedger(billingFormat.Id, bank.Id);
            ledger.Name = 'Renegade Insurance LLC';
            insert ledger;

            Account billingCompany = RI_TestUtility.createCarrierAccount('TestCarrier');
            insert billingCompany;

            Account testAccount = RI_TestUtility.createAccount('Test Account');
            testAccount.Agency__c = 'Renegade Insurance LLC';
            testAccount.Branch__c = 'Platform';
            insert testAccount;

            VRNA__Policy__c packagePolicy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
            packagePolicy.VRNA__Policy_Type__c = 'Personal Package';
            packagePolicy.RecordTypeId = POLICY_PROSPECTIVE_PL;
            packagePolicy.VRNA__Status__c = 'Pre-Qualification';
            packagePolicy.VRNA__Package_Type__c = 'Package Parent';
            packagePolicy.VRNA__Effective_Date__c = Date.today();
            packagePolicy.VRNA__Expiration_Date__c = Date.today().addDays(90);
            packagePolicy.Policy_Term__c = 'Other';
            packagePolicy.VRNA__Account_Manager__c = user.Id;
            //packagePolicy.VRNA__Primary_Producer__c = user.Id;
            packagePolicy.VRNA__Agency__c = 'Renegade Insurance LLC';
            packagePolicy.VRNA__Branch__c = 'Platform';
            packagePolicy.VRNA__Department__c = 'Personal';
            packagePolicy.VRNA__House__c = true;

            insert packagePolicy;
            expiringPolicyIds.add(packagePolicy.Id);

            VRNA__Policy__c childPolicyFlood = RI_TestUtility.createPolicy(testAccount.Id, null, false);
            childPolicyFlood.VRNA__Policy_Type__c = 'Flood';
            childPolicyFlood.RecordTypeId = POLICY_PROSPECTIVE_PL_LOB;
            childPolicyFlood.VRNA__Status__c = 'Pre-Qualification';
            childPolicyFlood.VRNA__Effective_Date__c = Date.today();
            childPolicyFlood.VRNA__Expiration_Date__c = Date.today().addDays(90);
            childPolicyFlood.VRNA__Package_Type__c = 'Package LOB';
            childPolicyFlood.VRNA__Account_Manager__c = user.Id;
            //childPolicyFlood.VRNA__Primary_Producer__c = user.Id;
            childPolicyFlood.VRNA__LOBs_Parent_Policy__c = packagePolicy.Id;
            childPolicyFlood.VRNA__House__c = true;

            insert childPolicyFlood;
            expiringPolicyIds.add(childPolicyFlood.Id);

            VRNA__Policy__c childPolicyEarthquake = RI_TestUtility.createPolicy(testAccount.Id, null, false);
            childPolicyEarthquake.VRNA__Policy_Type__c = 'Earthquake';
            childPolicyEarthquake.RecordTypeId = POLICY_PROSPECTIVE_PL_LOB;
            childPolicyEarthquake.VRNA__Status__c = 'Pre-Qualification';
            childPolicyEarthquake.VRNA__Effective_Date__c = Date.today();
            childPolicyEarthquake.VRNA__Expiration_Date__c = Date.today().addDays(90);
            childPolicyEarthquake.VRNA__Package_Type__c = 'Package LOB';
            childPolicyEarthquake.VRNA__Account_Manager__c = user.Id;
            //childPolicyEarthquake.VRNA__Primary_Producer__c = user.Id;
            childPolicyEarthquake.VRNA__LOBs_Parent_Policy__c = packagePolicy.Id;
            childPolicyEarthquake.VRNA__House__c = true;

            insert childPolicyEarthquake;
            expiringPolicyIds.add(childPolicyEarthquake.Id);

            Proposed_Carrier__c proposedCarrier = RI_TestUtility.createProposedCarrier(
                billingCompany.Id,
                packagePolicy.Id
            );
            proposedCarrier.Status__c = 'Won';
            insert proposedCarrier;

            packagePolicy.RecordTypeId = RI_PolicyHelper.PL_TO_RTID.get(RI_PolicyHelper.WRITTEN_PL);
            //packagePolicy.Approval_Status__c = 'Submitted';
            packagePolicy.VRNA__Status__c = 'New';
            packagePolicy.Date_Bound__c = Date.today();
            packagePolicy.VRNA__Agency_Code__c = 'AGC123';
            packagePolicy.VRNA__Policy_Number__c = 'POL1234567';
            packagePolicy.VRNA__Billing_Company__c = billingCompany.Id;
            packagePolicy.VRNA__Billing_Type__c = 'Agency';
            packagePolicy.Payment_Type__c = 'ACH / EFT';
            packagePolicy.VRNA__Address_1__c = '655 Unisia Drive';
            packagePolicy.VRNA__City__c = 'Monroe';
            packagePolicy.VRNA__Postal_Code__c = '30655';
            packagePolicy.VRNA__State_txt__c = 'GA';
            packagePolicy.VRNA__Policy_Issuing_State_picklist__c = 'GA';
            update packagePolicy;

            childPolicyFlood.RecordTypeId = RI_PolicyHelper.PL_TO_RTID.get(RI_PolicyHelper.WRITTEN_PL_LOB);
            //childPolicyFlood.Approval_Status__c = 'Submitted';
            childPolicyFlood.VRNA__Status__c = 'New';
            childPolicyFlood.Date_Bound__c = Date.today();
            childPolicyFlood.VRNA__Agency_Code__c = 'AGC123';
            childPolicyFlood.VRNA__Policy_Number__c = 'POL1234567';
            childPolicyFlood.VRNA__Billing_Company__c = billingCompany.Id;
            childPolicyFlood.VRNA__Billing_Type__c = 'Agency';
            childPolicyFlood.Payment_Type__c = 'ACH / EFT';
            childPolicyFlood.VRNA__Address_1__c = '655 Unisia Drive';
            childPolicyFlood.VRNA__City__c = 'Monroe';
            childPolicyFlood.VRNA__Postal_Code__c = '30655';
            childPolicyFlood.VRNA__State_txt__c = 'GA';
            childPolicyFlood.VRNA__Policy_Issuing_State_picklist__c = 'GA';
            update childPolicyFlood;

            childPolicyEarthquake.RecordTypeId = RI_PolicyHelper.PL_TO_RTID.get(RI_PolicyHelper.WRITTEN_PL_LOB);
            childPolicyEarthquake.Approval_Status__c = 'Submitted';
            childPolicyEarthquake.VRNA__Status__c = 'New';
            childPolicyEarthquake.Date_Bound__c = Date.today();
            childPolicyEarthquake.VRNA__Agency_Code__c = 'AGC123';
            childPolicyEarthquake.VRNA__Policy_Number__c = 'POL1234567';
            childPolicyEarthquake.VRNA__Billing_Company__c = billingCompany.Id;
            childPolicyEarthquake.VRNA__Billing_Type__c = 'Agency';
            childPolicyEarthquake.Payment_Type__c = 'ACH / EFT';
            childPolicyEarthquake.VRNA__Address_1__c = '655 Unisia Drive';
            childPolicyEarthquake.VRNA__City__c = 'Monroe';
            childPolicyEarthquake.VRNA__Postal_Code__c = '30655';
            childPolicyEarthquake.VRNA__State_txt__c = 'GA';
            childPolicyEarthquake.VRNA__Policy_Issuing_State_picklist__c = 'GA';
            update childPolicyEarthquake;

            // Execute the batch
            Test.startTest();
            RI_PolicyRemarketScheduler policyRemarketBatch = new RI_PolicyRemarketScheduler();
            Database.executeBatch(policyRemarketBatch);
            Test.stopTest();

            // Verify that new policies are created
            Integer renewalPolicies = [
                SELECT COUNT()
                FROM VRNA__Policy__c
                WHERE VRNA__Prior_Expired_Policy__c IN :expiringPolicyIds
            ];
            System.assertEquals(3, renewalPolicies, 'Policies could not be cloned');
        }
    }
}
