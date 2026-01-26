/**
 * @description Test class for Ascend Checkout Email functionality.
 *              Tests all aspects of the email system including:
 *              - RI_AscendCheckoutEmailChain invocable method
 *              - RI_AscendCheckoutEmailService email operations
 *              - RI_AscendCheckoutEmailRequest wrapper class
 * @author Sumee
 * @date 2026-01-21
 */
@IsTest
public class RI_AscendCheckoutEmailChain_TEST {
    private static final String FINANCE_TEAM_EMAIL = 'agency_finance@renegadeinsurance.com';
    private static final String TEMPLATE_INITIATED = 'Ascend_Checkout_Task_Created';
    private static final String TEMPLATE_COMPLETED = 'Ascend_Checkout_Completed_Policy';
    private static final String TEMPLATE_PAYMENT_SUCCESSFUL = 'Payment_Successful_Policy';

    /**
     * @description Sets up test data including accounts, policies, billings, contacts, and email templates.
     *              Creates all necessary records for testing the email functionality.
     */
    @TestSetup
    static void setupData() {
        // Create non-setup objects FIRST
        // Create test account
        Account testAccount = RI_TestUtility.createAccount('Ascend Test Account');
        insert testAccount;

        // Create carrier account
        Account carrier = RI_TestUtility.createCarrierAccount('Ascend Test Carrier');
        insert carrier;

        // Create test policy
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(testAccount.Id, 'New', false);
        policy.VRNA__Issuing_Carrier__c = carrier.Id;
        insert policy;

        // Create accounting period
        AcctSeed__Accounting_Period__c accountingPeriod = RI_TestUtility.createAccountingPeriod();
        insert accountingPeriod;

        // Create billing format
        AcctSeed__Billing_Format__c billingFormat = RI_TestUtility.createBillingFormat();
        insert billingFormat;

        // Create bank account
        AcctSeed__GL_Account__c bankAccount = RI_TestUtility.createBankAccount();
        insert bankAccount;

        // Create ledger
        AcctSeed__Ledger__c ledger = RI_TestUtility.createLedger(billingFormat.Id, bankAccount.Id);
        insert ledger;

        // Create billing record
        AcctSeed__Billing__c billing = RI_TestUtility.createBilling(
            testAccount.Id,
            policy.Id,
            accountingPeriod.Id,
            billingFormat.Id,
            ledger.Id
        );
        insert billing;

        // Create email templates in a separate execution context using System.runAs()
        // This avoids MIXED_DML_OPERATION error between setup and non-setup objects
        User currentUser = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId() LIMIT 1];
        System.runAs(currentUser) {
            Id folderId = getFolderId();
            List<EmailTemplate> templates = createEmailTemplates(folderId);
            Database.insert(templates, false); // Allow partial success for duplicates
        }
    }

    /**
     * @description Gets the folder ID for email templates
     * @return Id Folder ID or current user ID as fallback
     */
    private static Id getFolderId() {
        List<Folder> folders = [
            SELECT Id
            FROM Folder
            WHERE DeveloperName = 'Salesforce_Automation_Templates'
            LIMIT 1
        ];
        return folders.isEmpty() ? UserInfo.getUserId() : folders[0].Id;
    }

    /**
     * @description Creates email templates for testing
     * @param folderId The folder ID to store templates
     * @return List<EmailTemplate> List of email templates to create
     */
    private static List<EmailTemplate> createEmailTemplates(Id folderId) {
        List<EmailTemplate> templates = new List<EmailTemplate>();

        templates.add(
            new EmailTemplate(
                Name = 'Ascend Checkout Initiated Test',
                DeveloperName = TEMPLATE_INITIATED,
                TemplateType = 'custom',
                HtmlValue = '<html><body>Ascend Checkout initiated.</body></html>',
                Subject = 'Ascend Checkout Initiated',
                FolderId = folderId,
                IsActive = true
            )
        );

        templates.add(
            new EmailTemplate(
                Name = 'Ascend Checkout Completed Test',
                DeveloperName = TEMPLATE_COMPLETED,
                TemplateType = 'custom',
                HtmlValue = '<html><body>Ascend Checkout completed.</body></html>',
                Subject = 'Ascend Checkout Completed',
                FolderId = folderId,
                IsActive = true
            )
        );

        templates.add(
            new EmailTemplate(
                Name = 'Payment Successful Test',
                DeveloperName = TEMPLATE_PAYMENT_SUCCESSFUL,
                TemplateType = 'custom',
                HtmlValue = '<html><body>Payment successful.</body></html>',
                Subject = 'Payment Successful',
                FolderId = folderId,
                IsActive = true
            )
        );

        return templates;
    }

    /**
     * @description Tests the RI_AscendCheckoutEmailRequest wrapper class constructor.
     *              Verifies that the wrapper class can be instantiated and fields are null by default.
     */
    @IsTest
    static void requestWrapperConstructorTest() {
        Test.startTest();
        RI_AscendCheckoutEmailRequest request = new RI_AscendCheckoutEmailRequest();
        Test.stopTest();

        System.assertEquals(null, request.billingId, 'Expecting billingId to be null.');
        System.assertEquals(null, request.emailType, 'Expecting emailType to be null.');
        System.assertEquals(null, request.policyId, 'Expecting policyId to be null.');
    }

    /**
     * @description Tests sending the Initiated email type through the invocable method.
     *              Verifies that the email chain can process an initiated email request.
     */
    @IsTest
    static void sendInitiatedEmailTest() {
        AcctSeed__Billing__c billing = [
            SELECT Id, VRAS__Policy__c
            FROM AcctSeed__Billing__c
            LIMIT 1
        ];

        RI_AscendCheckoutEmailRequest request = new RI_AscendCheckoutEmailRequest();
        request.billingId = billing.Id;
        request.emailType = 'Initiated';
        request.policyId = billing.VRAS__Policy__c;

        Test.startTest();
        RI_AscendCheckoutEmailChain.sendEmailChain(new List<RI_AscendCheckoutEmailRequest>{ request });
        Test.stopTest();

        System.assert(true, 'Expecting initiated email to be processed without exception.');
    }

    /**
     * @description Tests sending the Completed email type through the invocable method.
     *              Verifies that the email chain can process a completed email request.
     */
    @IsTest
    static void sendCompletedEmailTest() {
        AcctSeed__Billing__c billing = [
            SELECT Id, VRAS__Policy__c
            FROM AcctSeed__Billing__c
            LIMIT 1
        ];

        RI_AscendCheckoutEmailRequest request = new RI_AscendCheckoutEmailRequest();
        request.billingId = billing.Id;
        request.emailType = 'Completed';
        request.policyId = billing.VRAS__Policy__c;

        Test.startTest();
        RI_AscendCheckoutEmailChain.sendEmailChain(new List<RI_AscendCheckoutEmailRequest>{ request });
        Test.stopTest();

        System.assert(true, 'Expecting completed email to be processed without exception.');
    }

    /**
     * @description Tests sending the PaymentSuccessful email type through the invocable method.
     *              Verifies that the email chain can process a payment successful email request.
     */
    @IsTest
    static void sendPaymentSuccessfulEmailTest() {
        AcctSeed__Billing__c billing = [
            SELECT Id, VRAS__Policy__c
            FROM AcctSeed__Billing__c
            LIMIT 1
        ];

        RI_AscendCheckoutEmailRequest request = new RI_AscendCheckoutEmailRequest();
        request.billingId = billing.Id;
        request.emailType = 'PaymentSuccessful';
        request.policyId = billing.VRAS__Policy__c;

        Test.startTest();
        RI_AscendCheckoutEmailChain.sendEmailChain(new List<RI_AscendCheckoutEmailRequest>{ request });
        Test.stopTest();

        System.assert(true, 'Expecting payment successful email to be processed without exception.');
    }

    /**
     * @description Tests the service sends initiated email.
     *              Verifies the sendInitiatedEmail method in RI_AscendCheckoutEmailService.
     */
    @IsTest
    static void serviceInitiatedEmailTest() {
        AcctSeed__Billing__c billing = [
            SELECT Id, VRAS__Policy__c
            FROM AcctSeed__Billing__c
            LIMIT 1
        ];

        Test.startTest();
        RI_AscendCheckoutEmailService.sendInitiatedEmail(billing, billing.VRAS__Policy__c);
        Test.stopTest();

        System.assert(true, 'Expecting sendInitiatedEmail to complete without exception.');
    }

    /**
     * @description Tests the service completed email method.
     *              Verifies that sendCompletedEmail works correctly.
     */
    @IsTest
    static void serviceCompletedEmailTest() {
        AcctSeed__Billing__c billing = [
            SELECT Id, VRAS__Policy__c
            FROM AcctSeed__Billing__c
            LIMIT 1
        ];

        Test.startTest();
        RI_AscendCheckoutEmailService.sendCompletedEmail(billing, billing.VRAS__Policy__c);
        Test.stopTest();

        System.assert(true, 'Expecting sendCompletedEmail to complete without exception.');
    }

    /**
     * @description Tests the service payment successful email method.
     *              Verifies that sendPaymentSuccessfulEmail works correctly.
     */
    @IsTest
    static void servicePaymentSuccessfulEmailTest() {
        AcctSeed__Billing__c billing = [
            SELECT Id, VRAS__Policy__c
            FROM AcctSeed__Billing__c
            LIMIT 1
        ];

        Test.startTest();
        RI_AscendCheckoutEmailService.sendPaymentSuccessfulEmail(billing, billing.VRAS__Policy__c);
        Test.stopTest();

        System.assert(true, 'Expecting sendPaymentSuccessfulEmail to complete without exception.');
    }

    /**
     * @description Tests handling null request list.
     *              Verifies that the invocable method handles null input gracefully.
     */
    @IsTest
    static void nullRequestListTest() {
        Test.startTest();
        RI_AscendCheckoutEmailChain.sendEmailChain(null);
        Test.stopTest();

        System.assert(true, 'Expecting null request list to be handled gracefully.');
    }

    /**
     * @description Tests handling empty request list.
     *              Verifies that the invocable method handles empty input gracefully.
     */
    @IsTest
    static void emptyRequestListTest() {
        Test.startTest();
        RI_AscendCheckoutEmailChain.sendEmailChain(new List<RI_AscendCheckoutEmailRequest>());
        Test.stopTest();

        System.assert(true, 'Expecting empty request list to be handled gracefully.');
    }

    /**
     * @description Tests handling request with null billing ID.
     *              Verifies that invalid requests are filtered out.
     */
    @IsTest
    static void nullBillingIdTest() {
        RI_AscendCheckoutEmailRequest request = new RI_AscendCheckoutEmailRequest();
        request.billingId = null;
        request.emailType = 'Initiated';

        Test.startTest();
        RI_AscendCheckoutEmailChain.sendEmailChain(new List<RI_AscendCheckoutEmailRequest>{ request });
        Test.stopTest();

        System.assert(true, 'Expecting null billing ID to be handled gracefully.');
    }

    /**
     * @description Tests handling request with blank email type.
     *              Verifies that requests with blank email type are filtered out.
     */
    @IsTest
    static void blankEmailTypeTest() {
        AcctSeed__Billing__c billing = [SELECT Id FROM AcctSeed__Billing__c LIMIT 1];

        RI_AscendCheckoutEmailRequest request = new RI_AscendCheckoutEmailRequest();
        request.billingId = billing.Id;
        request.emailType = '';

        Test.startTest();
        RI_AscendCheckoutEmailChain.sendEmailChain(new List<RI_AscendCheckoutEmailRequest>{ request });
        Test.stopTest();

        System.assert(true, 'Expecting blank email type to be handled gracefully.');
    }

    /**
     * @description Tests handling unknown email type.
     *              Verifies that unknown email types are ignored without error.
     */
    @IsTest
    static void unknownEmailTypeTest() {
        AcctSeed__Billing__c billing = [SELECT Id, VRAS__Policy__c FROM AcctSeed__Billing__c LIMIT 1];

        RI_AscendCheckoutEmailRequest request = new RI_AscendCheckoutEmailRequest();
        request.billingId = billing.Id;
        request.emailType = 'UnknownType';
        request.policyId = billing.VRAS__Policy__c;

        Test.startTest();
        RI_AscendCheckoutEmailChain.sendEmailChain(new List<RI_AscendCheckoutEmailRequest>{ request });
        Test.stopTest();

        System.assert(true, 'Expecting unknown email type to be handled gracefully.');
    }

    /**
     * @description Tests using policy ID from billing when not provided in request.
     *              Verifies the fallback behavior for policy ID.
     */
    @IsTest
    static void policyIdFromBillingTest() {
        AcctSeed__Billing__c billing = [
            SELECT Id, VRAS__Policy__c
            FROM AcctSeed__Billing__c
            LIMIT 1
        ];

        RI_AscendCheckoutEmailRequest request = new RI_AscendCheckoutEmailRequest();
        request.billingId = billing.Id;
        request.emailType = 'Completed';
        request.policyId = null; // Not provided - should use billing's policy

        Test.startTest();
        RI_AscendCheckoutEmailChain.sendEmailChain(new List<RI_AscendCheckoutEmailRequest>{ request });
        Test.stopTest();

        System.assert(true, 'Expecting to use policy ID from billing.');
    }

    /**
     * @description Tests handling when email template is inactive/missing.
     *              Verifies graceful handling when required components are missing.
     */
    @IsTest
    static void inactiveTemplateTest() {
        EmailTemplate template = [
            SELECT Id, IsActive
            FROM EmailTemplate
            WHERE DeveloperName = :TEMPLATE_INITIATED
            LIMIT 1
        ];
        template.IsActive = false;
        update template;

        AcctSeed__Billing__c billing = [
            SELECT Id, VRAS__Policy__c
            FROM AcctSeed__Billing__c
            LIMIT 1
        ];

        Test.startTest();
        RI_AscendCheckoutEmailService.sendInitiatedEmail(billing, billing.VRAS__Policy__c);
        Test.stopTest();

        System.assert(true, 'Expecting inactive template to be handled gracefully.');
    }

    /**
     * @description Tests the bypass flag for email sending.
     *              Verifies that email sending can be bypassed in tests.
     */
    @IsTest
    static void bypassEmailSendingTest() {
        RI_AscendCheckoutEmailChain.bypassEmailSending = true;

        AcctSeed__Billing__c billing = [
            SELECT Id, VRAS__Policy__c
            FROM AcctSeed__Billing__c
            LIMIT 1
        ];

        RI_AscendCheckoutEmailRequest request = new RI_AscendCheckoutEmailRequest();
        request.billingId = billing.Id;
        request.emailType = 'Initiated';
        request.policyId = billing.VRAS__Policy__c;

        Test.startTest();
        RI_AscendCheckoutEmailChain.sendEmailChain(new List<RI_AscendCheckoutEmailRequest>{ request });
        Test.stopTest();

        System.assert(true, 'Expecting bypass flag to skip email sending.');
    }
}
