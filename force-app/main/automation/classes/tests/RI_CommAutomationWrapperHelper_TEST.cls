/**
 * @description Test class for RI_CommAutomationWrapperHelper
 * @author Binod Mishra
 * @date 2025
 */
@IsTest
private class RI_CommAutomationWrapperHelper_TEST {
    @IsTest
    static void testAutomationDataConstructor() {
        Test.startTest();
        RI_CommAutomationWrapperHelper.AutomationData data = new RI_CommAutomationWrapperHelper.AutomationData();
        Test.stopTest();

        // Verify default values
        System.assertEquals(null, data.automationName, 'Automation name should be null by default');
        System.assertEquals(null, data.targetObject, 'Target object should be null by default');
        System.assertEquals(null, data.lifecycleStage, 'Lifecycle stage should be null by default');
        System.assertEquals(null, data.scheduleFrequency, 'Schedule frequency should be null by default');
        System.assertEquals(null, data.executionTime, 'Execution time should be null by default');
        System.assertEquals(null, data.isActive, 'Is active should be null by default');
        System.assertEquals(null, data.description, 'Description should be null by default');
        System.assertEquals(null, data.whereClause, 'Where clause should be null by default');
        System.assertEquals(null, data.isReschedule, 'Is reschedule should be null by default');
        System.assertEquals(null, data.rescheduleReason, 'Reschedule reason should be null by default');
        System.assertEquals(null, data.enableEmail, 'Enable email should be null by default');
        System.assertEquals(null, data.emailTemplateId, 'Email template ID should be null by default');
        System.assertEquals(null, data.emailSenderType, 'Email sender type should be null by default');
        System.assertEquals(null, data.emailRecipientType, 'Email recipient type should be null by default');
        System.assertEquals(null, data.emailContactField, 'Email contact field should be null by default');
        System.assertEquals(null, data.enableSMS, 'Enable SMS should be null by default');
        System.assertEquals(null, data.smsTemplate, 'SMS template should be null by default');
        System.assertEquals(null, data.smsRecipientType, 'SMS recipient type should be null by default');
        System.assertEquals(null, data.smsPhoneField, 'SMS phone field should be null by default');
        System.assertEquals(null, data.smsCustomMessage, 'SMS custom message should be null by default');
        System.assertEquals(null, data.enableTask, 'Enable task should be null by default');
        System.assertEquals(null, data.taskSubject, 'Task subject should be null by default');
        System.assertEquals(null, data.taskType, 'Task type should be null by default');
        System.assertEquals(null, data.taskPriority, 'Task priority should be null by default');
        System.assertEquals(null, data.taskAssigneeType, 'Task assignee type should be null by default');
        System.assertEquals(null, data.taskAssigneeQueue, 'Task assignee queue should be null by default');
        System.assertEquals(null, data.taskDescription, 'Task description should be null by default');
        System.assertEquals(null, data.taskDueDateValue, 'Task due date value should be null by default');
        System.assertEquals(null, data.taskDueDateLiteral, 'Task due date literal should be null by default');
        System.assertEquals(null, data.taskDynamicDays, 'Task dynamic days should be null by default');
    }

    @IsTest
    static void testAutomationDataPropertySetters() {
        Test.startTest();
        RI_CommAutomationWrapperHelper.AutomationData data = new RI_CommAutomationWrapperHelper.AutomationData();

        // Set properties
        data.automationName = 'Test Automation';
        data.targetObject = 'VRNA__Policy__c';
        data.lifecycleStage = 'Onboarding';
        data.scheduleFrequency = 'Daily';
        data.executionTime = '2025-01-01T10:00:00';
        data.isActive = true;
        data.description = 'Test Description';
        data.whereClause = 'Status__c = \'Active\'';
        data.isReschedule = false;
        data.rescheduleReason = 'Test Reason';
        data.enableEmail = true;
        data.emailTemplateId = 'test-template-id';
        data.emailSenderType = 'DoNotReply';
        data.emailRecipientType = 'Primary Contact';
        data.emailContactField = 'Email';
        data.enableSMS = false;
        data.smsTemplate = 'Test SMS Template';
        data.smsRecipientType = 'Primary Contact Mobile';
        data.smsPhoneField = 'Phone';
        data.smsCustomMessage = 'Test SMS Message';
        data.enableTask = true;
        data.taskSubject = 'Test Task Subject';
        data.taskType = 'Call';
        data.taskPriority = 'Normal';
        data.taskAssigneeType = 'Record Owner';
        data.taskAssigneeQueue = 'Test Queue';
        data.taskDescription = 'Test Task Description';
        data.taskDueDateValue = '2025-01-01';
        data.taskDueDateLiteral = 'TODAY';
        data.taskDynamicDays = '5';

        Test.stopTest();

        // Verify properties were set correctly
        System.assertEquals('Test Automation', data.automationName, 'Automation name should be set correctly');
        System.assertEquals('VRNA__Policy__c', data.targetObject, 'Target object should be set correctly');
        System.assertEquals('Onboarding', data.lifecycleStage, 'Lifecycle stage should be set correctly');
        System.assertEquals('Daily', data.scheduleFrequency, 'Schedule frequency should be set correctly');
        System.assertEquals('2025-01-01T10:00:00', data.executionTime, 'Execution time should be set correctly');
        System.assertEquals(true, data.isActive, 'Is active should be set correctly');
        System.assertEquals('Test Description', data.description, 'Description should be set correctly');
        System.assertEquals('Status__c = \'Active\'', data.whereClause, 'Where clause should be set correctly');
        System.assertEquals(false, data.isReschedule, 'Is reschedule should be set correctly');
        System.assertEquals('Test Reason', data.rescheduleReason, 'Reschedule reason should be set correctly');
        System.assertEquals(true, data.enableEmail, 'Enable email should be set correctly');
        System.assertEquals('test-template-id', data.emailTemplateId, 'Email template ID should be set correctly');
        System.assertEquals('DoNotReply', data.emailSenderType, 'Email sender type should be set correctly');
        System.assertEquals('Primary Contact', data.emailRecipientType, 'Email recipient type should be set correctly');
        System.assertEquals('Email', data.emailContactField, 'Email contact field should be set correctly');
        System.assertEquals(false, data.enableSMS, 'Enable SMS should be set correctly');
        System.assertEquals('Test SMS Template', data.smsTemplate, 'SMS template should be set correctly');
        System.assertEquals(
            'Primary Contact Mobile',
            data.smsRecipientType,
            'SMS recipient type should be set correctly'
        );
        System.assertEquals('Phone', data.smsPhoneField, 'SMS phone field should be set correctly');
        System.assertEquals('Test SMS Message', data.smsCustomMessage, 'SMS custom message should be set correctly');
        System.assertEquals(true, data.enableTask, 'Enable task should be set correctly');
        System.assertEquals('Test Task Subject', data.taskSubject, 'Task subject should be set correctly');
        System.assertEquals('Call', data.taskType, 'Task type should be set correctly');
        System.assertEquals('Normal', data.taskPriority, 'Task priority should be set correctly');
        System.assertEquals('Record Owner', data.taskAssigneeType, 'Task assignee type should be set correctly');
        System.assertEquals('Test Queue', data.taskAssigneeQueue, 'Task assignee queue should be set correctly');
        System.assertEquals('Test Task Description', data.taskDescription, 'Task description should be set correctly');
        System.assertEquals('2025-01-01', data.taskDueDateValue, 'Task due date value should be set correctly');
        System.assertEquals('TODAY', data.taskDueDateLiteral, 'Task due date literal should be set correctly');
        System.assertEquals('5', data.taskDynamicDays, 'Task dynamic days should be set correctly');
    }

    @IsTest
    static void testAutomationListRecordBasicConstructor() {
        String fakeId = RI_TestUtility.getFakeId(Schema.Account.SObjectType);

        Test.startTest();
        RI_CommAutomationWrapperHelper.AutomationListRecord record = new RI_CommAutomationWrapperHelper.AutomationListRecord(
            fakeId,
            'Test Record',
            '/lightning/r/Account/' + fakeId + '/view',
            'Account'
        );
        Test.stopTest();

        // Verify constructor values
        System.assertEquals(fakeId, record.id, 'ID should be set correctly');
        System.assertEquals('Test Record', record.name, 'Name should be set correctly');
        System.assertEquals('/lightning/r/Account/' + fakeId + '/view', record.url, 'URL should be set correctly');
        System.assertEquals('Account', record.objectApiName, 'Object API name should be set correctly');
        System.assertNotEquals(null, record.additionalFields, 'Additional fields should be initialized');
        System.assertEquals(0, record.additionalFields.size(), 'Additional fields should be empty initially');
    }

    @IsTest
    static void testAutomationListRecordWithAdditionalFieldsConstructor() {
        String fakeId = RI_TestUtility.getFakeId(Schema.Account.SObjectType);
        Map<String, Object> additionalFields = new Map<String, Object>{
            'Status' => 'Active',
            'Priority' => 'High',
            'Amount' => 1000
        };

        Test.startTest();
        RI_CommAutomationWrapperHelper.AutomationListRecord record = new RI_CommAutomationWrapperHelper.AutomationListRecord(
            fakeId,
            'Test Record',
            '/lightning/r/Account/' + fakeId + '/view',
            'Account',
            additionalFields
        );
        Test.stopTest();

        // Verify constructor values
        System.assertEquals(fakeId, record.id, 'ID should be set correctly');
        System.assertEquals('Test Record', record.name, 'Name should be set correctly');
        System.assertEquals('/lightning/r/Account/' + fakeId + '/view', record.url, 'URL should be set correctly');
        System.assertEquals('Account', record.objectApiName, 'Object API name should be set correctly');
        System.assertNotEquals(null, record.additionalFields, 'Additional fields should be initialized');
        System.assertEquals(3, record.additionalFields.size(), 'Additional fields should contain 3 items');
        System.assertEquals('Active', record.additionalFields.get('Status'), 'Status should be set correctly');
        System.assertEquals('High', record.additionalFields.get('Priority'), 'Priority should be set correctly');
        System.assertEquals(1000, record.additionalFields.get('Amount'), 'Amount should be set correctly');
    }

    @IsTest
    static void testAutomationListRecordWithNullAdditionalFields() {
        String fakeId = RI_TestUtility.getFakeId(Schema.Account.SObjectType);

        Test.startTest();
        RI_CommAutomationWrapperHelper.AutomationListRecord record = new RI_CommAutomationWrapperHelper.AutomationListRecord(
            fakeId,
            'Test Record',
            '/lightning/r/Account/' + fakeId + '/view',
            'Account',
            null
        );
        Test.stopTest();

        // Verify constructor values
        System.assertEquals(fakeId, record.id, 'ID should be set correctly');
        System.assertEquals('Test Record', record.name, 'Name should be set correctly');
        System.assertEquals('/lightning/r/Account/' + fakeId + '/view', record.url, 'URL should be set correctly');
        System.assertEquals('Account', record.objectApiName, 'Object API name should be set correctly');
        System.assertNotEquals(
            null,
            record.additionalFields,
            'Additional fields should be initialized even when null is passed'
        );
        System.assertEquals(0, record.additionalFields.size(), 'Additional fields should be empty when null is passed');
    }

    @IsTest
    static void testConditionValidationResultConstructor() {
        Test.startTest();
        RI_CommAutomationWrapperHelper.ConditionValidationResult result = new RI_CommAutomationWrapperHelper.ConditionValidationResult(
            true,
            'Validation successful',
            5
        );
        Test.stopTest();

        // Verify constructor values
        System.assertEquals(true, result.success, 'Success should be set correctly');
        System.assertEquals('Validation successful', result.message, 'Message should be set correctly');
        System.assertEquals(5, result.recordCount, 'Record count should be set correctly');
    }

    @IsTest
    static void testConditionValidationResultWithFailure() {
        Test.startTest();
        RI_CommAutomationWrapperHelper.ConditionValidationResult result = new RI_CommAutomationWrapperHelper.ConditionValidationResult(
            false,
            'Validation failed: Invalid syntax',
            0
        );
        Test.stopTest();

        // Verify constructor values
        System.assertEquals(false, result.success, 'Success should be set correctly');
        System.assertEquals('Validation failed: Invalid syntax', result.message, 'Message should be set correctly');
        System.assertEquals(0, result.recordCount, 'Record count should be set correctly');
    }

    @IsTest
    static void testConditionValidationResultWithNullValues() {
        Test.startTest();
        RI_CommAutomationWrapperHelper.ConditionValidationResult result = new RI_CommAutomationWrapperHelper.ConditionValidationResult(
            false,
            null,
            null
        );
        Test.stopTest();

        // Verify constructor values
        System.assertEquals(false, result.success, 'Success should be set correctly');
        System.assertEquals(null, result.message, 'Message should be null');
        System.assertEquals(null, result.recordCount, 'Record count should be null');
    }
}
