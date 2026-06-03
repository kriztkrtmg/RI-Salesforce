@IsTest
private class RI_SubmissionCallbackAdapter_TEST {
    @TestSetup
    static void setup() {
        RI_CapApi_TestData.adminUser();
    }

    private static Submission__c insertParent() {
        Account a = new Account(
            Name = 'Adapter Test',
            Legacy_AccountId__c = 'acc-adapter',
            VRNA__First_Name__c = 'Ad',
            VRNA__Last_Name__c = 'Pter',
            VRNA__Email__c = 'adapter@example.com',
            Phone = '5555550103'
        );
        insert a;
        Submission__c env = new Submission__c(
            Natural_Key_Hash__c = 'hash-adapter',
            Status__c = 'processing',
            Account__c = a.Id,
            Policy_Outcomes_JSON__c = '[]'
        );
        insert env;
        return env;
    }

    @IsTest
    static void parentObjectNameIsSubmission() {
        System.assertEquals('Submission__c', new RI_SubmissionCallbackAdapter().getParentObjectName());
    }

    @IsTest
    static void readReturnsNullWhenFieldUnset() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Submission__c env = insertParent();
            System.assertEquals(null, new RI_SubmissionCallbackAdapter().readCallbackName(env.Id));
        }
    }

    @IsTest
    static void readReturnsNullForUnknownId() {
        System.assertEquals(null, new RI_SubmissionCallbackAdapter().readCallbackName(null));
    }

    @IsTest
    static void writeThenReadRoundTrips() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Submission__c env = insertParent();
            RI_SubmissionCallbackAdapter adapter = new RI_SubmissionCallbackAdapter();
            adapter.writeCallbackName(env.Id, 'CBK-99999');
            System.assertEquals('CBK-99999', adapter.readCallbackName(env.Id));
        }
    }

    @IsTest
    static void writeNoOpsForNullId() {
        // Should not throw — defensive guard.
        new RI_SubmissionCallbackAdapter().writeCallbackName(null, 'CBK-NULL');
    }
}
