@SuppressWarnings('PMD.ApexUnitTestClassShouldHaveAsserts,PMD.ApexAssertionsShouldIncludeMessage')

@IsTest
public with sharing class AscendVRNSubscriptionControllerTest {

    private static final AscendHttpMock CALLOUT_MOCK = new AscendHttpMock();

    @TestSetup
    private static void createTestData() {
        AcctSeed__GL_Account__c bank = (AcctSeed__GL_Account__c) AscendVRNFactory.getFactory(AcctSeed__GL_Account__c.SObjectType)
            .createRecord(AscendGLAccountFactory.CASH_TRUST_GL_ACCOUNT);
        AcctSeed__Ledger__c ledger = (AcctSeed__Ledger__c) AscendVRNFactory.getFactory(AcctSeed__Ledger__c.getSObjectType())
            .withOverride('AcctSeed__Default_Bank_Account__c', bank.Id)
            .createRecord();

        AscendVRNFactory.getFactory(AcctSeed__Accounting_Settings__c.getSObjectType())
            .createRecord();

        VRNA__Policy__c policy = (VRNA__Policy__c) AscendVRNFactory.getFactory(VRNA__Policy__c.SObjectType)
            .withOverride('VRNA__Agency__c', ledger.Name)
            .withOverride('VRNA__Effective_Date__c', AscendUtils.timestampToPTZDate('2023-03-28T03:12:08.323Z'))
            .withOverride('VRNA__Expiration_Date__c', AscendUtils.timestampToPTZDate('2024-03-28T03:12:08.323Z'))
            .withOverride('VRNA__Billing_Frequency__c', 'Installments')
            .createRecord();

        AcctSeed__Billing__c billing = (AcctSeed__Billing__c) AscendVRNFactory.getFactory(AcctSeed__Billing__c.SObjectType)
            .createRecord(new Map<String, Object>{
                'VRAS__Description__c' => '',
                'VRAS__Policy__c' => policy.Id,
                'VRAS__Policy__r' => policy,
                'AcctSeed__Due_Date2__c' => AscendUtils.timestampToPTZDate('2023-05-23T03:12:08.323Z')
            });

        AcctSeed__Billing__c billing2 = (AcctSeed__Billing__c) AscendVRNFactory.getFactory(AcctSeed__Billing__c.SObjectType)
            .createRecord(new Map<String, Object>{
                'VRAS__Description__c' => 'UpdatableBilling',
                'VRAS__Policy__c' => policy.Id,
                'VRAS__Policy__r' => policy,
                'AcctSeed__Due_Date2__c' => AscendUtils.timestampToPTZDate('2023-05-29T03:12:08.323Z')
            });

        AscendVRNFactory.getFactory(AcctSeed__Billing_Line__c.getSObjectType())
            .withOverride('AcctSeed__Billing__c', billing.Id)
            .withOverride('VRAS__Transaction_Code__c', 'New Business')
            .createRecord();

        VRNA__Change_Request_Endorsement__c policyChange = (VRNA__Change_Request_Endorsement__c) AscendVRNFactory.getFactory(VRNA__Change_Request_Endorsement__c.SObjectType)
            .createRecord(new Map<String, Object>{
                'VRNA__Policy__c' => policy.Id,
                'VRNA__Policy__r' => policy,
                'VRNA__Endorsement_Effective_Date__c' => AscendUtils.timestampToPTZDate('2023-05-28T03:12:08.323Z'),
                'VRNA__Type__c' => 'Endorsement',
                'VRNA__Premium_Amount__c' => 100
            });
    }

    @IsTest
    private static void getPolicyTest() {
        VRNA__Policy__c policy = (VRNA__Policy__c)new AscendVRNQueryBuilder('VRNA__Policy__c')
            .findOne();

        Assert.areEqual(policy.Id, AscendVRNSubscriptionController.getPolicy(policy.Id).Id);
    }

    @IsTest
    private static void getBillingsTest() {
        VRNA__Policy__c policy = (VRNA__Policy__c)new AscendVRNQueryBuilder('VRNA__Policy__c')
            .findOne();

        Assert.areEqual(2, AscendVRNSubscriptionController.getBillings(policy.Id).size());
    }

    @IsTest
    private static void getPolicyChangeTest() {
        VRNA__Change_Request_Endorsement__c policyChange =
            (VRNA__Change_Request_Endorsement__c)new AscendVRNQueryBuilder('VRNA__Change_Request_Endorsement__c')
            .findOne();

        Assert.areEqual(policyChange.Id, AscendVRNSubscriptionController.getPolicyChange(policyChange.Id).Id);
    }

    @IsTest
    private static void policyAlreadyHasSubscriptionTest() {
        VRNA__Policy__c policy = (VRNA__Policy__c)new AscendVRNQueryBuilder('VRNA__Policy__c')
            .findOne();

        Assert.areEqual(false, AscendVRNSubscriptionController.policyAlreadyHasSubscription(policy.Id));

        insert new Ascend_Subscription__c(
            Ascend_id__c = 'test',
            Reference_id__c = policy.Id
        );

        Assert.areEqual(true, AscendVRNSubscriptionController.policyAlreadyHasSubscription(policy.Id));
    }

    @IsTest
    private static void policyChangeAlreadyHasSubscriptionTest() {
        VRNA__Change_Request_Endorsement__c policyChange =
            (VRNA__Change_Request_Endorsement__c)new AscendVRNQueryBuilder('VRNA__Change_Request_Endorsement__c')
            .findOne();

        VRNA__Policy__c policy = (VRNA__Policy__c)new AscendVRNQueryBuilder('VRNA__Policy__c')
            .findOne();

        Assert.areEqual(false, AscendVRNSubscriptionController.policyChangeAlreadyHasSubscription(policyChange.Id));

        insert new Ascend_Subscription__c(
            Ascend_id__c = 'test',
            Reference_id__c = policy.Id
        );

        Assert.areEqual(true, AscendVRNSubscriptionController.policyChangeAlreadyHasSubscription(policyChange.Id));
    }

    @IsTest
    private static void getInstallmentsTest() {
        VRNA__Policy__c policy = (VRNA__Policy__c)new AscendVRNQueryBuilder('VRNA__Policy__c')
            .findOne();

        AscendVRNSubscriptionController.InstallmentsBreakdown installmentsBreakdown = AscendVRNSubscriptionController.getInstallmentsBreakdown(new List<Id> {
            policy.Id
        }, 'test');

        Assert.areEqual(1, installmentsBreakdown.policies.size());
    }

    @IsTest
    private static void updateSubscriptionTest() {
        CALLOUT_MOCK.addResponse(200);
        Test.setMock(HttpCalloutMock.class, CALLOUT_MOCK);

        VRNA__Policy__c policy = (VRNA__Policy__c)new AscendVRNQueryBuilder('VRNA__Policy__c')
            .findOne();

        Map<Id, List<AcctSeed__Billing__c>> billings = AscendVRNSubscriptionService.getBillingsFromInstallmentPolicy(new List<Id> {
            policy.Id
        });

        Ascend_Subscription__c subscription = new Ascend_Subscription__c(
            Ascend_id__c = 'test-id',
            Reference_id__c = policy.Id
        );
        insert subscription;

        Ascend_Installment__c installment = new Ascend_Installment__c(
            Ascend_Subscription__c = subscription.Id,
            Reference_id__c = billings.get(policy.Id)[0].Id,
            Due_Date__c = Date.today(),
            Ascend_id__c = 'test-id'
        );
        insert installment;

        Ascend_Installment_Term__c installmentTerm = new Ascend_Installment_Term__c(
            Ascend_Installment__c = installment.Id,
            Amount_cents__c = 100,
            Payable_account_usage_type__c = 'trust_account',
            Ascend_id__c = 'test-id'
        );
        insert installmentTerm;

        VRNA__Change_Request_Endorsement__c policyChange =
            (VRNA__Change_Request_Endorsement__c)new AscendVRNQueryBuilder('VRNA__Change_Request_Endorsement__c')
            .findOne();

        Test.startTest();

        AscendVRNSubscriptionController.updateSubscription(policyChange.Id);

        Test.stopTest();
    }

    @IsTest
    private static void cancelSubscriptionTest() {
        CALLOUT_MOCK.addResponse(200);
        Test.setMock(HttpCalloutMock.class, calloutMock);

        VRNA__Policy__c policy = (VRNA__Policy__c)new AscendVRNQueryBuilder('VRNA__Policy__c')
            .findOne();

        Map<Id, List<AcctSeed__Billing__c>> billings = AscendVRNSubscriptionService.getBillingsFromInstallmentPolicy(new List<Id> {
            policy.Id
        });

        Ascend_Subscription__c subscription = new Ascend_Subscription__c(
            Ascend_id__c = 'test-id',
            Reference_id__c = policy.Id
        );
        insert subscription;

        Ascend_Installment__c installment = new Ascend_Installment__c(
            Ascend_Subscription__c = subscription.Id,
            Reference_id__c = billings.get(policy.Id)[0].Id,
            Due_Date__c = Date.today(),
            Ascend_id__c = 'test-id'
        );
        insert installment;

        Ascend_Installment_Term__c installmentTerm = new Ascend_Installment_Term__c(
            Ascend_Installment__c = installment.Id,
            Amount_cents__c = 100,
            Payable_account_usage_type__c = 'trust_account',
            Ascend_id__c = 'test-id'
        );
        insert installmentTerm;

        VRNA__Change_Request_Endorsement__c policyChange =
            (VRNA__Change_Request_Endorsement__c)new AscendVRNQueryBuilder('VRNA__Change_Request_Endorsement__c')
            .findOne();

        Test.startTest();

        AscendVRNSubscriptionController.cancelSubscription(policyChange.Id);

        Test.stopTest();
    }

    /**
    @IsTest
    private static void getInstallmentsPoliciesTest() {
        AcctSeed__Ledger__c ledger = [
            SELECT Id, Name
            FROM AcctSeed__Ledger__c
            LIMIT 1
        ];

        VRNA__Policy__c originalPolicy = [
            SELECT Id, VRNA__Account__c, VRNA__Account__r.Id
            FROM VRNA__Policy__c
            LIMIT 1
        ];

        VRNA__Policy__c policy1 = (VRNA__Policy__c)AscendVRNFactory.getFactory(VRNA__Policy__c.SObjectType)
            .withOverride('VRNA__Agency__c', ledger.Name)
            .withOverride('VRNA__Effective_Date__c', AscendUtils.timestampToPTZDate('2023-03-28T03:12:08.323Z'))
            .withOverride('VRNA__Expiration_Date__c', AscendUtils.timestampToPTZDate('2024-03-28T03:12:08.323Z'))
            .withOverride('VRNA__Billing_Frequency__c', 'Installments')
            .withOverride('VRNA__Account__r', originalPolicy.VRNA__Account__r)
            .createRecord();
        VRNA__Policy__c policy2 = (VRNA__Policy__c)AscendVRNFactory.getFactory(VRNA__Policy__c.SObjectType)
            .withOverride('VRNA__Agency__c', ledger.Name)
            .withOverride('VRNA__Effective_Date__c', AscendUtils.timestampToPTZDate('2023-03-28T03:12:08.323Z'))
            .withOverride('VRNA__Expiration_Date__c', AscendUtils.timestampToPTZDate('2024-03-28T03:12:08.323Z'))
            .withOverride('VRNA__Billing_Frequency__c', 'Installments')
            .withOverride('VRNA__Account__r', originalPolicy.VRNA__Account__r)
            .createRecord();

        insert new Ascend_Subscription__c(
            Reference_id__c = policy1.Id,
            Ascend_id__c = 'test-id'
        );

        Test.startTest();

        List<VRNA__Policy__c> availablePolicies = AscendVRNSubscriptionController.getInstallmentsPolicies(originalPolicy.Id);

        Test.stopTest();

        Assert.areEqual(1, availablePolicies.size());
        Assert.areEqual(policy2.Id, availablePolicies[0].Id);
    }
	**/

}