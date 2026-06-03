@IsTest
private class RI_CallbackParentRegistry_TEST {
    @TestSetup
    static void setup() {
        RI_CapApi_TestData.adminUser();
    }

    @IsTest
    static void forParentIdReturnsSubmissionAdapter() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Account a = new Account(
                Name = 'Reg Test',
                Legacy_AccountId__c = 'acc-reg',
                VRNA__First_Name__c = 'R',
                VRNA__Last_Name__c = 'T',
                VRNA__Email__c = 'reg@example.com',
                Phone = '5555550102'
            );
            insert a;
            Submission__c env = new Submission__c(
                Natural_Key_Hash__c = 'hash-reg',
                Status__c = 'processing',
                Account__c = a.Id,
                Policy_Outcomes_JSON__c = '[]'
            );
            insert env;

            RI_CallbackParentAdapter adapter = RI_CallbackParentRegistry.forParentId(env.Id);
            System.assertNotEquals(null, adapter, 'Submission__c should have a registered adapter');
            System.assert(adapter instanceof RI_SubmissionCallbackAdapter, 'expected the Submission adapter');
            System.assertEquals('Submission__c', adapter.getParentObjectName());
        }
    }

    @IsTest
    static void forParentIdReturnsNullForUnregisteredType() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            // Account has no registered adapter today.
            Account a = new Account(Name = 'No Adapter');
            insert a;
            System.assertEquals(null, RI_CallbackParentRegistry.forParentId(a.Id));
        }
    }

    @IsTest
    static void forParentIdReturnsNullForNullId() {
        System.assertEquals(null, RI_CallbackParentRegistry.forParentId(null));
    }

    @IsTest
    static void forObjectNameMatchesRegisteredApiName() {
        System.assertNotEquals(null, RI_CallbackParentRegistry.forObjectName('Submission__c'));
        System.assertEquals(null, RI_CallbackParentRegistry.forObjectName('Unknown__c'));
        System.assertEquals(null, RI_CallbackParentRegistry.forObjectName(null));
        System.assertEquals(null, RI_CallbackParentRegistry.forObjectName(''));
    }

    @IsTest
    static void overrideAdaptersReplacesRegistry() {
        // Stub adapter implementing the interface — Apex test code can
        // instantiate non-test classes freely.
        RI_CallbackParentRegistry.overrideAdapters(
            new Map<String, RI_CallbackParentAdapter>{ 'Submission__c' => new RI_SubmissionCallbackAdapter() }
        );
        System.assertNotEquals(null, RI_CallbackParentRegistry.forObjectName('Submission__c'));

        // Empty seed clears.
        RI_CallbackParentRegistry.overrideAdapters(null);
        System.assertEquals(null, RI_CallbackParentRegistry.forObjectName('Submission__c'));
    }
}
