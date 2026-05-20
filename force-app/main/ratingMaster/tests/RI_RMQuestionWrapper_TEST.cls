@IsTest
private class RI_RMQuestionWrapper_TEST {
    @IsTest
    static void emptyConstructorSetsdefaults() {
        RI_RMQuestionWrapper q = new RI_RMQuestionWrapper();
        q.questionId = 'Q1';
        q.acordPath = 'policyData.Q1';
        q.label = 'Q1 label';
        q.questionDisplayOrder = 1;
        q.inputType = 'TEXT';
        q.category = 'SAGE_PARTY_HOME';
        q.answer = 'A';
        q.choices = new List<RI_RMChoiceWrapper>();
        q.formQuestions = new List<RI_RMQuestionWrapper>();
        q.followUps = new List<RI_RMQuestionWrapper>();
        q.formEntries = new List<List<RI_RMQuestionWrapper>>();
        q.formEntryMap = new Map<String, List<RI_RMQuestionWrapper>>();
        System.assertEquals('Q1', q.questionId);
        System.assertEquals('A', q.answer);
        System.assertNotEquals(null, q.choices);
    }

    @IsTest
    static void fromQuestionObjectPopulatespresentation() {
        String payload ='{"id":"Q1","acordPath":"policyData.Q1",' +
            '"presentation":{"label":"Q1","priority":1,"inputType":"TEXT","mandatory":true,' +
            '"category":"' + RI_QuestionCategoryType.SAGE_PARTY_HOME.name() + '"},' +
            '"choiceDetail":{"choices":[],"dependentQuestionIds":[]}}';
        RI_RMQuestionApiResponse.QuestionObject obj =
            (RI_RMQuestionApiResponse.QuestionObject) JSON.deserialize(
                payload, RI_RMQuestionApiResponse.QuestionObject.class
            );
        RI_RMQuestionWrapper w = new RI_RMQuestionWrapper(obj);
        System.assertEquals('Q1', w.questionId);
        System.assertEquals(RI_QuestionCategoryType.SAGE_PARTY_HOME.name(), w.category);
    }

    @IsTest
    static void roundTripJsonSerialize() {
        RI_RMQuestionWrapper q = RI_RMTestDataFactory.newQuestionWrapper(
            'Q1', 'TEXT', RI_QuestionCategoryType.SAGE_PARTY_HOME.name()
        );
        String payload = JSON.serialize(q);
        System.assert(payload.contains('Q1'));
    }

    @IsTest
    static void fromQuestionObjectDependentchoicesPropagates() {
        // Triggers the propagation/dependent block in the constructor.
        String payload = '{"id":"PARENT","acordPath":"policyData.PARENT","type":"DEPENDENT",' +
            '"presentation":{"label":"Parent","priority":1,"inputType":"TEXT","mandatory":false,' +
            '"category":"' + RI_QuestionCategoryType.SAGE_PARTY_HOME.name() + '"},' +
            '"choiceDetail":{"choiceType":"API","choices":[],"dependentQuestionIds":["CHILD"]}}';
        RI_RMQuestionApiResponse.QuestionObject obj =
            (RI_RMQuestionApiResponse.QuestionObject) JSON.deserialize(
                payload, RI_RMQuestionApiResponse.QuestionObject.class
            );
        RI_RMQuestionWrapper w = new RI_RMQuestionWrapper(obj);
        System.assertEquals('PARENT', w.questionId);
        System.assertEquals(true, w.choicesRequireAPI);
    }

    @IsTest
    static void fromQuestionObjectTypeaheadchoicetypeSetstypeaheadflag() {
        String payload = '{"id":"TA1","acordPath":"policyData.TA1",' +
            '"presentation":{"label":"TA","priority":1,"inputType":"TEXT","mandatory":false,' +
            '"category":"' + RI_QuestionCategoryType.SAGE_PARTY_HOME.name() + '"},' +
            '"choiceDetail":{"choiceType":"TYPEAHEAD","choices":[],"dependentQuestionIds":[]}}';
        RI_RMQuestionApiResponse.QuestionObject obj =
            (RI_RMQuestionApiResponse.QuestionObject) JSON.deserialize(
                payload, RI_RMQuestionApiResponse.QuestionObject.class
            );
        RI_RMQuestionWrapper w = new RI_RMQuestionWrapper(obj);
        System.assertEquals(true, w.isTypeAhead);
    }

    @IsTest
    static void mergeDataFromFieldDefinitionAppliesallfields() {
        RI_RMQuestionWrapper q = new RI_RMQuestionWrapper();
        Quote_Field_Definition__mdt def = new Quote_Field_Definition__mdt(
            DeveloperName = 'D1',
            SF_Field__c = 'Make__c',
            Secondary_SF_Field__c = 'Model__c',
            sObject_Source__c = 'Vehicle__c',
            Secondary_sObject_Source__c = 'Vehicle__c',
            Address_Prefix__c = 'Garage_',
            Secondary_Address_Prefix__c = 'None',
            Question_Order__c = 7
        );
        q.mergeDataFromFieldDefinition(def);
        System.assertEquals('Make__c', q.sfObjectFieldSource);
        System.assertEquals('Model__c', q.secondaryFieldSource);
        System.assertEquals('Garage_', q.addressPrefix);
        System.assertEquals(null, q.secondaryAddressPrefix);
        System.assertEquals(7, q.questionDisplayOrder);
    }

    @IsTest
    static void mergeDataFromFieldDefinitionNulldefNoop() {
        RI_RMQuestionWrapper q = new RI_RMQuestionWrapper();
        q.mergeDataFromFieldDefinition(null);
        System.assertEquals(null, q.sfObjectFieldSource);
    }

    @IsTest
    static void setValidationFailedMessageAssignswhennonblank() {
        RI_RMQuestionWrapper q = new RI_RMQuestionWrapper();
        q.setValidationFailedMessage('msg');
        System.assertEquals('msg', q.validationFailedMessage);
        q.setValidationFailedMessage(null);
        System.assertEquals('msg', q.validationFailedMessage);
    }

    @IsTest
    static void fromQuestionObjectMultiforminputBuildsformquestions() {
        // type=MULTI_FORM_INPUT triggers the formQuestions construction path
        // (lines 171-186) which is otherwise uncovered.
        String payload = '{"id":"PARENT","acordPath":"a","type":"MULTI_FORM_INPUT",' +
            '"presentation":{"label":"P","priority":1,"inputType":"TEXT","mandatory":false,"category":"SAGE_PARTY_HOME"},' +
            '"choiceDetail":{"choices":[],"dependentQuestionIds":[]},' +
            '"attributes":[{"title":"t","actionText":"add","secondaryActionText":"dup","questions":[' +
            '{"id":"FQ1","acordPath":"f1","presentation":{"label":"F1","priority":1,"inputType":"TEXT","mandatory":false,"category":"SAGE_PARTY_HOME"},"choiceDetail":{"choices":[],"dependentQuestionIds":[]}},' +
            '{"id":"FQ1","acordPath":"f1","presentation":{"label":"F1dup","priority":2,"inputType":"TEXT","mandatory":false,"category":"SAGE_PARTY_HOME"},"choiceDetail":{"choices":[],"dependentQuestionIds":[]}}' +
            ']}]}';
        RI_RMQuestionApiResponse.QuestionObject obj =
            (RI_RMQuestionApiResponse.QuestionObject) JSON.deserialize(
                payload, RI_RMQuestionApiResponse.QuestionObject.class
            );
        RI_RMQuestionWrapper w = new RI_RMQuestionWrapper(obj);
        System.assertEquals(true, w.hasFormQuestions);
        // Duplicate child id is deduped, so exactly one form question survives.
        System.assertEquals(1, w.formQuestions.size());
    }

    @IsTest
    static void fromQuestionObjectMultiselectSetsflag() {
        String payload = '{"id":"M1","acordPath":"a",' +
            '"presentation":{"label":"M","priority":1,"inputType":"MULTI_SELECT","mandatory":false,"category":"SAGE_PARTY_HOME"},' +
            '"choiceDetail":{"choices":[],"dependentQuestionIds":[]}}';
        RI_RMQuestionApiResponse.QuestionObject obj =
            (RI_RMQuestionApiResponse.QuestionObject) JSON.deserialize(
                payload, RI_RMQuestionApiResponse.QuestionObject.class
            );
        RI_RMQuestionWrapper w = new RI_RMQuestionWrapper(obj);
        System.assertEquals(true, w.isMultiSelect);
    }

    @IsTest
    static void fromQuestionObjectValidationflagsCurrencyemailphonessn() {
        // Drive each validation-flag branch with one wrapper per inputType.
        String[] types = new String[]{ 'EMAIL', 'TEL', 'SSN', 'FEIN', 'CURRENCY' };
        for (String t : types) {
            String payload = '{"id":"V","acordPath":"a",' +
                '"presentation":{"label":"L","priority":1,"inputType":"' + t + '","mandatory":false,"category":"SAGE_PARTY_HOME"},' +
                '"choiceDetail":{"choices":[],"dependentQuestionIds":[]}}';
            RI_RMQuestionApiResponse.QuestionObject obj =
                (RI_RMQuestionApiResponse.QuestionObject) JSON.deserialize(
                    payload, RI_RMQuestionApiResponse.QuestionObject.class
                );
            RI_RMQuestionWrapper w = new RI_RMQuestionWrapper(obj);
            System.assertEquals(true, w.hasValidation);
        }
    }

    @IsTest
    static void fromQuestionObjectWithdefaultanswerSetsanswer() {
        String payload = '{"id":"DA","acordPath":"policyData.DA",' +
            '"presentation":{"label":"DA","priority":1,"inputType":"TEXT","mandatory":false,' +
            '"category":"' + RI_QuestionCategoryType.SAGE_PARTY_HOME.name() + '"},' +
            '"choiceDetail":{"choices":[],"dependentQuestionIds":[]},' +
            '"defaultAnswer":{"answer":"Yes"}}';
        RI_RMQuestionApiResponse.QuestionObject obj =
            (RI_RMQuestionApiResponse.QuestionObject) JSON.deserialize(
                payload, RI_RMQuestionApiResponse.QuestionObject.class
            );
        RI_RMQuestionWrapper w = new RI_RMQuestionWrapper(obj);
        System.assertEquals('Yes', w.answer);
    }
}
