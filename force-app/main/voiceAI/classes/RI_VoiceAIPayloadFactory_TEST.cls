@IsTest
private class RI_VoiceAIPayloadFactory_TEST {
    @TestSetup
    static void setupTestData() {
        AcctSeed__Billing_Format__c billingFormat = RI_TestUtility.createBillingFormat();
        insert billingFormat;

        AcctSeed__GL_Account__c bank = RI_TestUtility.createBankAccount();
        insert bank;

        AcctSeed__Ledger__c ledger = RI_TestUtility.createLedger(billingFormat.Id, bank.Id);
        ledger.Name = 'Renegade Insurance';
        insert ledger;

        Account billingCompany = RI_TestUtility.createCarrierAccount('TestCarrier');
        billingCompany.Payment_Link__c = 'https://payment.example.com';
        insert billingCompany;

        Account testAccount = RI_TestUtility.createAccount('Test Account');
        testAccount.VRNA__Email__c = 'some.test.account@example.com';
        testAccount.Phone = '9596979899';
        testAccount.Agency__c = 'Renegade Insurance';
        testAccount.Branch__c = 'HIG Insurance';
        insert testAccount;

        VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, 'Pending Cancellation', false);
        testPolicy.VRNA__Policy_Number__c = 'POL-123';
        testPolicy.VRNA__Issuing_Carrier__c = billingCompany.Id;
        testPolicy.VRNA__Policy_Type__c = 'Homeowners';
        testPolicy.Payment_Type__c = 'Mortgagee Pay';
        testPolicy.Pay_Mode__c = 'Manual';
        testPolicy.VRNA__Billing_Company__c = billingCompany.Id;
        testPolicy.VRNA__Branch__c = 'HIG Insurance';
        testPolicy.VRNA__Cancellation_Date__c = Date.today().addDays(30);
        testPolicy.VRNA__Cancellation_Reason__c = 'Other';
        insert testPolicy;
    }

    @IsTest
    static void testBuildPayloadWithCompleteData() {
        // Given
        VRNA__Policy__c policy = [
            SELECT
                Id,
                VRNA__Policy_Number__c,
                VRNA__Status__c,
                VRNA__Issuing_Carrier__r.Name,
                VRNA__Policy_Type__c,
                VRNA__Billing_Company__r.Payment_Link__c,
                Payment_Type__c,
                Pay_Mode__c,
                VRNA__Account__r.Name,
                VRNA__Account__r.Normalized_Phone_Number__c,
                VRNA__Account__r.VRNA__Email__c,
                VRNA__Cancellation_Date__c,
                VRNA__Cancellation_Reason__c,
                VRNA__Branch__c,
                Agency_Phones__c,
                Agency_Timings__c
            FROM VRNA__Policy__c
            LIMIT 1
        ];

        EmailMessage email = new EmailMessage(Subject = 'Test Email Subject', MessageDate = Datetime.now());

        RI_VoiceAIWebhookService.TaskInfoWrapper taskInfo = new RI_VoiceAIWebhookService.TaskInfoWrapper();
        taskInfo.notice = 'Test Notice';
        taskInfo.comments = 'Test Comments';

        // When
        RI_VoiceAIPayloadFactory.VoiceAIPayload payload = RI_VoiceAIPayloadFactory.buildPayload(
            email,
            policy,
            taskInfo
        );

        // Then
        System.assertEquals('POL-123', payload.policy_number, 'Policy number should match');
        System.assertEquals('Pending Cancellation', payload.policy_status, 'Policy status should match');
        System.assertEquals('TestCarrier', payload.carrier_name, 'Carrier name should match');
        System.assertEquals('Homeowners', payload.coverage_type, 'Coverage type should match');
        System.assertEquals('https://payment.example.com', payload.payment_link, 'Payment link should match');
        System.assertEquals('Mortgagee Pay', payload.payment_method, 'Payment method should match');
        System.assertEquals('Manual', payload.pay_mode, 'Pay mode should match');
        System.assertEquals('HIG Insurance', payload.branch_name, 'Branch name should match');
        System.assertEquals('Test Account', payload.insured_name, 'Insured name should match');
        System.assertEquals('+19596979899', payload.insured_phone_number, 'Insured phone should match');
        System.assertEquals('some.test.account@example.com', payload.insured_email_id, 'Insured email should match');
        System.assertEquals(
            String.valueOf(Date.today().addDays(30)),
            payload.cancellation_date,
            'Cancellation date should match'
        );
        System.assertEquals('Other', payload.cancellation_reason, 'Cancellation reason should match');
        System.assertEquals('Y', payload.email_sent, 'Email sent flag should be Y');
        System.assertEquals(String.valueOf(email.MessageDate), payload.email_sent_date, 'Email sent date should match');
        System.assertEquals('Test Email Subject', payload.email_subject, 'Email subject should match');
        System.assertEquals('Test Notice', payload.notice, 'Notice should match');
        System.assertEquals('Test Comments', payload.task_comments, 'Task comments should match');
    }

    @IsTest
    static void testBuildPayloadWithNullValues() {
        // Given
        VRNA__Policy__c policy = [
            SELECT
                Id,
                VRNA__Policy_Number__c,
                VRNA__Status__c,
                VRNA__Issuing_Carrier__r.Name,
                VRNA__Policy_Type__c,
                VRNA__Billing_Company__r.Payment_Link__c,
                Payment_Type__c,
                Pay_Mode__c,
                VRNA__Account__r.Name,
                VRNA__Account__r.Normalized_Phone_Number__c,
                VRNA__Account__r.VRNA__Email__c,
                VRNA__Cancellation_Date__c,
                VRNA__Cancellation_Reason__c,
                VRNA__Branch__c,
                Agency_Phones__c,
                Agency_Timings__c
            FROM VRNA__Policy__c
            LIMIT 1
        ];

        // When
        RI_VoiceAIPayloadFactory.VoiceAIPayload payload = RI_VoiceAIPayloadFactory.buildPayload(
            null, // null email
            policy,
            null // null taskInfo
        );

        // Then
        System.assertEquals(null, payload.email_sent, 'Email sent should be empty string');
        System.assertEquals(null, payload.email_sent_date, 'Email sent date should be empty string');
        System.assertEquals(null, payload.email_subject, 'Email subject should be empty string');
        System.assertEquals(null, payload.notice, 'Notice should be empty string');
        System.assertEquals(null, payload.task_comments, 'Task comments should be empty string');
    }

    @IsTest
    static void testBuildPayloadWithNullPolicy() {
        // Given
        EmailMessage email = new EmailMessage(Subject = 'Test Email Subject', MessageDate = Datetime.now());
        RI_VoiceAIWebhookService.TaskInfoWrapper taskInfo = new RI_VoiceAIWebhookService.TaskInfoWrapper();
        taskInfo.notice = 'Test Notice';
        taskInfo.comments = 'Test Comments';

        // When
        RI_VoiceAIPayloadFactory.VoiceAIPayload payload = RI_VoiceAIPayloadFactory.buildPayload(
            email,
            null, // null policy
            taskInfo
        );

        // Then
        System.assertEquals(null, payload.policy_number, 'Policy number should be empty string');
        System.assertEquals(null, payload.policy_status, 'Policy status should be empty string');
        System.assertEquals(null, payload.carrier_name, 'Carrier name should be empty string');
        System.assertEquals(null, payload.coverage_type, 'Coverage type should be empty string');
        System.assertEquals(null, payload.payment_link, 'Payment link should be empty string');
        System.assertEquals(null, payload.payment_method, 'Payment method should be empty string');
        System.assertEquals(null, payload.pay_mode, 'Pay mode should be empty string');
        System.assertEquals(null, payload.branch_name, 'Branch name should be empty string');
        System.assertEquals(null, payload.branch_phone_number, 'Branch phone should be empty string');
        System.assertEquals(null, payload.branch_business_hours, 'Branch hours should be empty string');
        System.assertEquals(null, payload.insured_name, 'Insured name should be empty string');
        System.assertEquals(null, payload.insured_phone_number, 'Insured phone should be empty string');
        System.assertEquals(null, payload.insured_email_id, 'Insured email should be empty string');
        System.assertEquals(null, payload.cancellation_date, 'Cancellation date should be empty string');
        System.assertEquals(null, payload.cancellation_reason, 'Cancellation reason should be empty string');
    }

    @IsTest
    static void testBuildPayloadWithNullPolicyFields() {
        // Given
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
        policy.VRNA__Policy_Number__c = null;
        policy.VRNA__Status__c = null;
        policy.VRNA__Issuing_Carrier__c = null;
        policy.VRNA__Policy_Type__c = null;
        policy.VRNA__Billing_Company__c = null;
        policy.Payment_Type__c = null;
        policy.Pay_Mode__c = null;
        policy.VRNA__Branch__c = null;
        policy.VRNA__Cancellation_Date__c = null;
        policy.VRNA__Cancellation_Reason__c = null;
        insert policy;

        // When
        RI_VoiceAIPayloadFactory.VoiceAIPayload payload = RI_VoiceAIPayloadFactory.buildPayload(null, policy, null);

        // Then
        System.assertEquals('', payload.policy_number, 'Policy number should be empty string');
        System.assertEquals('', payload.policy_status, 'Policy status should be empty string');
        System.assertEquals('', payload.carrier_name, 'Carrier name should be empty string');
        System.assertEquals('', payload.coverage_type, 'Coverage type should be empty string');
        System.assertEquals('', payload.payment_link, 'Payment link should be empty string');
        System.assertEquals('', payload.payment_method, 'Payment method should be empty string');
        System.assertEquals('', payload.pay_mode, 'Pay mode should be empty string');
        System.assertEquals('', payload.branch_name, 'Branch name should be empty string');
        System.assertEquals('', payload.branch_phone_number, 'Branch phone should be empty string');
        System.assertEquals('', payload.branch_business_hours, 'Branch hours should be empty string');
        System.assertEquals('', payload.insured_name, 'Insured name should be empty string');
        System.assertEquals('', payload.insured_phone_number, 'Insured phone should be empty string');
        System.assertEquals('', payload.insured_email_id, 'Insured email should be empty string');
        System.assertEquals('', payload.cancellation_date, 'Cancellation date should be empty string');
        System.assertEquals('', payload.cancellation_reason, 'Cancellation reason should be empty string');
    }
}
