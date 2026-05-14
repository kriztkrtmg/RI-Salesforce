/**
 * @description Tests for lifecycle question-answer framework helper.
 */
@IsTest
private class RI_LifecycleQuestionAnswerHelper_TEST {
    @IsTest
    static void testLoadFrameworkAndSaveGeneratedWhereClause() {
        Communication_Automation__c automation = new Communication_Automation__c(
            Name = 'QA Automation',
            Target_Object__c = 'Account',
            Lifecycle_Stage__c = 'Sales',
            Schedule_Frequency__c = 'Daily',
            Execution_Time__c = System.now(),
            Is_Active__c = false
        );
        insert automation;

        Lifecycle_Question__c textQuestion = new Lifecycle_Question__c(
            Name = 'Business Header',
            Object_Type__c = 'Account',
            Field_Name__c = 'Name',
            Label__c = 'Account Name',
            Type__c = 'Text',
            Sort_Order__c = 1,
            Is_Active__c = true,
            Communication_Automation__c = automation.Id
        );
        insert textQuestion;

        Lifecycle_Question__c picklistQuestion = new Lifecycle_Question__c(
            Name = 'Type Header',
            Object_Type__c = 'Account',
            Field_Name__c = 'Type',
            Label__c = 'Account Type',
            Type__c = 'Picklist',
            Sort_Order__c = 2,
            Is_Active__c = true,
            Communication_Automation__c = automation.Id
        );
        insert picklistQuestion;

        Lifecycle_Question__c pickerQuestion = new Lifecycle_Question__c(
            Name = 'Owner Header',
            Object_Type__c = 'Account',
            Field_Name__c = 'OwnerId',
            Label__c = 'Owner',
            Type__c = 'Picker',
            Picker_Condition_JSON__c = '{"criteria":[{"fieldPath":"IsActive","operator":"eq","value":true}],"filterLogic":"1"}',
            Sort_Order__c = 3,
            Is_Active__c = true,
            Communication_Automation__c = automation.Id
        );
        insert pickerQuestion;

        Lifecycle_Question__c multiPicklistQuestion = new Lifecycle_Question__c(
            Name = 'Industry Header',
            Object_Type__c = 'Account',
            Field_Name__c = 'Type',
            Label__c = 'Industry Multi',
            Type__c = 'Multi Picklist',
            Sort_Order__c = 4,
            Is_Active__c = true,
            Communication_Automation__c = automation.Id
        );
        insert multiPicklistQuestion;

        List<RI_LifecycleQuestionAnswerHelper.QuestionAnswerInput> answers = new List<RI_LifecycleQuestionAnswerHelper.QuestionAnswerInput>();

        RI_LifecycleQuestionAnswerHelper.QuestionAnswerInput textAnswer = new RI_LifecycleQuestionAnswerHelper.QuestionAnswerInput();
        textAnswer.questionId = String.valueOf(textQuestion.Id);
        textAnswer.value = 'Acme';
        answers.add(textAnswer);

        RI_LifecycleQuestionAnswerHelper.QuestionAnswerInput picklistAnswer = new RI_LifecycleQuestionAnswerHelper.QuestionAnswerInput();
        picklistAnswer.questionId = String.valueOf(picklistQuestion.Id);
        picklistAnswer.value = 'Customer';
        answers.add(picklistAnswer);

        RI_LifecycleQuestionAnswerHelper.QuestionAnswerInput pickerAnswer = new RI_LifecycleQuestionAnswerHelper.QuestionAnswerInput();
        pickerAnswer.questionId = String.valueOf(pickerQuestion.Id);
        pickerAnswer.recordId = UserInfo.getUserId();
        answers.add(pickerAnswer);

        RI_LifecycleQuestionAnswerHelper.QuestionAnswerInput multiPicklistAnswer = new RI_LifecycleQuestionAnswerHelper.QuestionAnswerInput();
        multiPicklistAnswer.questionId = String.valueOf(multiPicklistQuestion.Id);
        multiPicklistAnswer.values = new List<String>{ 'A', 'B' };
        answers.add(multiPicklistAnswer);

        Test.startTest();
        RI_LifecycleQuestionAnswerHelper.QuestionFrameworkContext context = RI_LifecycleQuestionAnswerHelper.loadFramework(
            automation.Id
        );
        RI_LifecycleQuestionAnswerHelper.SaveResult result = RI_LifecycleQuestionAnswerHelper.saveFramework(
            automation.Id,
            answers
        );
        Test.stopTest();

        System.assertEquals('QA Automation', context.automationName);
        System.assertEquals('Account', context.targetObject);
        System.assertEquals(4, context.questions.size(), 'Expected all active questions to load');

        System.assertEquals(automation.Id, result.automationId);
        System.assert(result.whereClause.contains('Name = \'Acme\''), 'Text clause should be included');
        System.assert(result.whereClause.contains('Type = \'Customer\''), 'Picklist clause should be included');
        System.assert(
            result.whereClause.contains('OwnerId = \'' + UserInfo.getUserId() + '\''),
            'Picker clause should be included'
        );
        // Account.Type is a single-value PICKLIST field. The question is configured with the
        // multi-select pill UX (type='multi picklist'), but the SOQL operator must be IN, not
        // INCLUDES — INCLUDES only works on genuine MULTIPICKLIST fields and throws MALFORMED_QUERY
        // at runtime when applied to a single picklist. Note: normalizeWhereClause strips spaces
        // around parentheses, so the saved form is `IN(...)` not `IN (...)`.
        System.assert(
            result.whereClause.contains('Type IN(\'A\', \'B\')'),
            'Single-picklist field with multi-select UX should use IN. Actual clause: ' + result.whereClause
        );
        System.assert(
            !result.whereClause.contains('INCLUDES'),
            'INCLUDES must not appear for a single-picklist field. Actual clause: ' + result.whereClause
        );

        Communication_Automation__c savedAutomation = [
            SELECT Where_Clause__c
            FROM Communication_Automation__c
            WHERE Id = :automation.Id
        ];
        System.assertEquals(result.whereClause, savedAutomation.Where_Clause__c);
    }

    @IsTest
    static void testLoadQuestionAdminAndSaveQuestionDefinition() {
        RI_LifecycleQuestionAnswerHelper.QuestionDefinitionInput input = new RI_LifecycleQuestionAnswerHelper.QuestionDefinitionInput();
        input.header = 'Policy Question';
        input.objectType = 'Account';
        input.fieldName = 'Name';
        input.label = 'Policy Name';
        input.type = 'Text';
        input.isActive = true;
        input.sortOrder = 12;
        input.pickerConditionJson = '';

        Test.startTest();
        RI_LifecycleQuestionAnswerHelper.QuestionAdminContext context = RI_LifecycleQuestionAnswerHelper.loadQuestionAdmin(
            'Account'
        );
        RI_LifecycleQuestionAnswerHelper.QuestionAdminRow savedRow = RI_LifecycleQuestionAnswerHelper.saveQuestionDefinition(
            input
        );
        Test.stopTest();

        System.assertEquals('Account', context.targetObject);

        System.assertNotEquals(null, savedRow.id, 'Saved question should have an Id');
        System.assertEquals('Policy Question', savedRow.header);
        System.assertEquals('Name', savedRow.fieldName);
        System.assertEquals(true, savedRow.isActive);
        System.assertEquals(12, savedRow.sortOrder);

        Lifecycle_Question__c savedQuestion = [
            SELECT Name, Object_Type__c, Field_Name__c, Label__c, Type__c, Is_Active__c, Sort_Order__c
            FROM Lifecycle_Question__c
            WHERE Id = :savedRow.id
        ];
        System.assertEquals('Policy Question', savedQuestion.Name);
        System.assertEquals('Account', savedQuestion.Object_Type__c);
    }
}
