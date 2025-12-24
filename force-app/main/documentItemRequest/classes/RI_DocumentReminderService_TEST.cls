/**
 * @description Test class for RI_DocumentReminderService
 * @author Auto-generated
 * @group Document Management
 */
@isTest
private class RI_DocumentReminderService_TEST {
    private static final String TEST_ACCOUNT_NAME = 'Test Account for Reminder';
    private static final String TEST_POLICY_NAME = 'Test Policy for Reminder';
    private static final String TEST_DOC_TYPE = 'Test Document';
    private static final String TEST_EMAIL = 'test@renegadeinsurance.com';
    private static final String ORG_WIDE_EMAIL = 'donotreply@renegadeinsurance.com';

    @testSetup
    static void setup() {
        // Create admin user for setup objects (EmailTemplate)
        User adminUser = RI_TestUtility.createAdminUser();

        // Create setup objects (EmailTemplate) as admin user
        System.runAs(adminUser) {
            // Create Email Templates using RI_TestUtility
            EmailTemplate templateNB = RI_TestUtility.createEmailTemplate(
                'Document Request Reminder NB',
                'Document Request Reminder',
                'Please submit the requested document.'
            );
            templateNB.DeveloperName = 'Document_Request_Reminder_NB';
            templateNB.TemplateType = 'text';
            templateNB.HtmlValue = null; // Clear HtmlValue for text template
            templateNB.Body = 'Please submit the requested document.';
            insert templateNB;

            EmailTemplate templateRenewal = RI_TestUtility.createEmailTemplate(
                'Document Request Reminder Renewal',
                'Document Request Reminder - Renewal',
                'Please submit the requested document for renewal.'
            );
            templateRenewal.DeveloperName = 'Document_Request_Reminder_Renewal';
            templateRenewal.TemplateType = 'text';
            templateRenewal.HtmlValue = null; // Clear HtmlValue for text template
            templateRenewal.Body = 'Please submit the requested document for renewal.';
            insert templateRenewal;
        }

        // Create test user
        Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer' LIMIT 1].Id;
        User testUser = RI_TestUtility.createUser('Test', 'User', profileId);
        testUser.Username = 'test.reminder@yopmail.com';
        testUser.Email = 'test.reminder@yopmail.com';
        testUser.Id = null;
        insert testUser;

        // Assign permission set
        Id permSetId = [SELECT Id FROM PermissionSet WHERE Name = 'RNG_Minimal_Access_Permission_Set' LIMIT 1].Id;
        insert new PermissionSetAssignment(AssigneeId = testUser.Id, PermissionSetId = permSetId);

        // Create non-setup objects as test user
        System.runAs(testUser) {
            // Create test Account using RI_TestUtility
            Account testAccount = RI_TestUtility.createAccount(TEST_ACCOUNT_NAME);
            testAccount.VRNA__Email__c = TEST_EMAIL;
            insert testAccount;

            // Create test Policy using RI_TestUtility
            VRNA__Policy__c testPolicy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
            testPolicy.Name = TEST_POLICY_NAME;
            insert testPolicy;

            // Create test Document_Item__c
            Document_Item__c testDocItem = new Document_Item__c();
            testDocItem.Parent_Record_Id__c = testPolicy.Id;
            testDocItem.Parent_Object_Type__c = 'Policy';
            testDocItem.Document_Type__c = TEST_DOC_TYPE;
            testDocItem.Status__c = 'Requested';
            testDocItem.Request_Date__c = DateTime.now().addDays(-5);
            testDocItem.Reminder_Date__c = null; // Will be set in individual tests
            insert testDocItem;

            // Note: Contact will be created automatically by trigger based on Account email
            // We need to ensure a Contact exists with matching email
            // Query for contact created by trigger or create one if needed
            List<Contact> contacts = [
                SELECT Id, Email, AccountId
                FROM Contact
                WHERE AccountId = :testAccount.Id AND Email = :TEST_EMAIL
                LIMIT 1
            ];

            if (contacts.isEmpty()) {
                Contact testContact = new Contact();
                testContact.FirstName = 'Test';
                testContact.LastName = 'Contact';
                testContact.Email = TEST_EMAIL;
                testContact.AccountId = testAccount.Id;
                insert testContact;
            }
        }


        // Note: Org-Wide Email Address must exist in org - cannot create in test context
        // Tests will use existing org-wide email address if available
    }

    @isTest
    static void testGetReminderInfoWithReminderDate() {
        Document_Item__c docItem = [
            SELECT Id, Parent_Record_Id__c, Parent_Object_Type__c, Document_Type__c
            FROM Document_Item__c
            LIMIT 1
        ];
        docItem.Reminder_Date__c = DateTime.now();
        update docItem;

        Test.startTest();
        RI_DocumentReminderService.ReminderInfo info = RI_DocumentReminderService.getReminderInfo(
            docItem.Parent_Record_Id__c,
            docItem.Parent_Object_Type__c,
            docItem.Document_Type__c
        );
        Test.stopTest();

        System.assertNotEquals(null, info, 'ReminderInfo should not be null');
        System.assertNotEquals(null, info.reminderDate, 'Reminder date should be set');
        System.assertNotEquals(null, info.requestDate, 'Request date should be set');
        System.assertEquals(TEST_DOC_TYPE, info.documentType, 'Document type should match');
    }

    @isTest
    static void testGetReminderInfoWithoutReminderDate() {
        Document_Item__c docItem = [
            SELECT Id, Parent_Record_Id__c, Parent_Object_Type__c, Document_Type__c
            FROM Document_Item__c
            LIMIT 1
        ];

        Test.startTest();
        RI_DocumentReminderService.ReminderInfo info = RI_DocumentReminderService.getReminderInfo(
            docItem.Parent_Record_Id__c,
            docItem.Parent_Object_Type__c,
            docItem.Document_Type__c
        );
        Test.stopTest();

        System.assertNotEquals(null, info, 'ReminderInfo should not be null');
        System.assertEquals(null, info.reminderDate, 'Reminder date should be null');
        System.assertNotEquals(null, info.requestDate, 'Request date should be set');
        System.assertEquals(false, info.alreadyRemindedToday, 'Should not be reminded today');
    }

    @isTest
    static void testGetReminderInfoAlreadyRemindedToday() {
        Document_Item__c docItem = [
            SELECT Id, Parent_Record_Id__c, Parent_Object_Type__c, Document_Type__c
            FROM Document_Item__c
            LIMIT 1
        ];

        // Set reminder date to today
        docItem.Reminder_Date__c = DateTime.now();
        update docItem;

        Test.startTest();
        RI_DocumentReminderService.ReminderInfo info = RI_DocumentReminderService.getReminderInfo(
            docItem.Parent_Record_Id__c,
            docItem.Parent_Object_Type__c,
            docItem.Document_Type__c
        );
        Test.stopTest();

        System.assertNotEquals(null, info, 'ReminderInfo should not be null');
        System.assertNotEquals(null, info.reminderDate, 'Reminder date should be set');
        System.assertEquals(true, info.alreadyRemindedToday, 'Should be marked as already reminded today');
    }

    @isTest
    static void testSendReminderProspectiveRecordType() {
        // Update Policy to have Prospective RecordType
        VRNA__Policy__c policy = [SELECT Id, RecordTypeId FROM VRNA__Policy__c LIMIT 1];
        // Get a RecordType with "Prospective" in the name
        List<RecordType> recordTypes = [
            SELECT Id, Name, DeveloperName
            FROM RecordType
            WHERE SObjectType = 'VRNA__Policy__c' AND (Name LIKE '%Prospective%' OR DeveloperName LIKE '%Prospective%')
            LIMIT 1
        ];
        if (!recordTypes.isEmpty()) {
            policy.RecordTypeId = recordTypes[0].Id;
            update policy;
        }

        Document_Item__c docItem = [SELECT Id FROM Document_Item__c LIMIT 1];

        Test.startTest();
        Boolean success = RI_DocumentReminderService.sendReminder(docItem.Id);
        Test.stopTest();

        System.assertEquals(true, success, 'Reminder should be sent successfully');

        // Verify reminder date was updated
        Document_Item__c updatedItem = [
            SELECT Reminder_Date__c
            FROM Document_Item__c
            WHERE Id = :docItem.Id
        ];
        System.assertNotEquals(null, updatedItem.Reminder_Date__c, 'Reminder date should be set');
    }

    @isTest
    static void testSendReminderWrittenRecordType() {
        // Update Policy to have Written RecordType
        VRNA__Policy__c policy = [SELECT Id, RecordTypeId FROM VRNA__Policy__c LIMIT 1];
        // Get a RecordType with "Written" in the name
        List<RecordType> recordTypes = [
            SELECT Id, Name, DeveloperName
            FROM RecordType
            WHERE SObjectType = 'VRNA__Policy__c' AND (Name LIKE '%Written%' OR DeveloperName LIKE '%Written%')
            LIMIT 1
        ];
        if (!recordTypes.isEmpty()) {
            policy.RecordTypeId = recordTypes[0].Id;
            update policy;
        }

        Document_Item__c docItem = [SELECT Id FROM Document_Item__c LIMIT 1];

        Test.startTest();
        Boolean success = RI_DocumentReminderService.sendReminder(docItem.Id);
        Test.stopTest();

        System.assertEquals(true, success, 'Reminder should be sent successfully');
    }

    @isTest
    static void testSendReminderRemarketRecordType() {
        // Update Policy to have Remarket RecordType
        VRNA__Policy__c policy = [SELECT Id, RecordTypeId FROM VRNA__Policy__c LIMIT 1];
        // Get a RecordType with "Remarket" in the name
        List<RecordType> recordTypes = [
            SELECT Id, Name, DeveloperName
            FROM RecordType
            WHERE SObjectType = 'VRNA__Policy__c' AND (Name LIKE '%Remarket%' OR DeveloperName LIKE '%Remarket%')
            LIMIT 1
        ];
        if (!recordTypes.isEmpty()) {
            policy.RecordTypeId = recordTypes[0].Id;
            update policy;
        }

        Document_Item__c docItem = [SELECT Id FROM Document_Item__c LIMIT 1];

        Test.startTest();
        Boolean success = RI_DocumentReminderService.sendReminder(docItem.Id);
        Test.stopTest();

        System.assertEquals(true, success, 'Reminder should be sent successfully');
    }
}
