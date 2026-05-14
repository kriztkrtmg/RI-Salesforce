/**
 * @description Helper for lifecycle question-answer framework.
 *              Loads question definitions, resolves picklist/record picker metadata,
 *              and persists the generated where clause back to Communication_Automation__c.
 */
@SuppressWarnings('PMD.ApexCRUDViolation')
public with sharing class RI_LifecycleQuestionAnswerHelper {
    public class QuestionFrameworkContext {
        @AuraEnabled
        public String automationId { get; set; }
        @AuraEnabled
        public String automationName { get; set; }
        @AuraEnabled
        public String targetObject { get; set; }
        @AuraEnabled
        public String existingWhereClause { get; set; }
        @AuraEnabled
        public List<QuestionRowWrapper> questions { get; set; }
    }

    public class QuestionRowWrapper {
        @AuraEnabled
        public Id id { get; set; }
        @AuraEnabled
        public String header { get; set; }
        @AuraEnabled
        public String objectType { get; set; }
        @AuraEnabled
        public String fieldName { get; set; }
        @AuraEnabled
        public String label { get; set; }
        @AuraEnabled
        public String type { get; set; }
        @AuraEnabled
        public Integer sortOrder { get; set; }
        @AuraEnabled
        public Boolean isActive { get; set; }
        @AuraEnabled
        public Boolean isPicklist { get; set; }
        @AuraEnabled
        public Boolean isMultiPicklist { get; set; }
        // True only when the SOQL data type of the actual field on the target object is MULTIPICKLIST.
        // Used to decide INCLUDES vs IN at clause-build time so admins can configure single-picklist
        // questions with the multi-select UX (type='multi picklist') without breaking SOQL.
        @AuraEnabled
        public Boolean isFieldMultiPicklist { get; set; }
        @AuraEnabled
        public Boolean isPicker { get; set; }
        @AuraEnabled
        public Boolean isCheckbox { get; set; }
        @AuraEnabled
        public Boolean isNumber { get; set; }
        @AuraEnabled
        public Boolean isDate { get; set; }
        @AuraEnabled
        public String inputType { get; set; }
        @AuraEnabled
        public List<Map<String, String>> picklistValues { get; set; }
        @AuraEnabled
        public Map<String, Object> pickerFilters { get; set; }
        @AuraEnabled
        public String pickerObjectApiName { get; set; }
        @AuraEnabled
        public String value { get; set; }
        @AuraEnabled
        public List<String> values { get; set; }
    }

    public class QuestionAnswerInput {
        @AuraEnabled
        public String questionId { get; set; }
        @AuraEnabled
        public String value { get; set; }
        @AuraEnabled
        public List<String> values { get; set; }
        @AuraEnabled
        public String recordId { get; set; }
    }

    public class SaveResult {
        @AuraEnabled
        public String automationId { get; set; }
        @AuraEnabled
        public String whereClause { get; set; }
        @AuraEnabled
        public Integer selectedCount { get; set; }
    }

    public class QuestionAdminContext {
        @AuraEnabled
        public String targetObject { get; set; }
        @AuraEnabled
        public List<QuestionAdminRow> questions { get; set; }
    }

    public class QuestionAdminRow {
        @AuraEnabled
        public Id id { get; set; }
        @AuraEnabled
        public String header { get; set; }
        @AuraEnabled
        public String objectType { get; set; }
        @AuraEnabled
        public String fieldName { get; set; }
        @AuraEnabled
        public String label { get; set; }
        @AuraEnabled
        public String type { get; set; }
        @AuraEnabled
        public Boolean isActive { get; set; }
        @AuraEnabled
        public Integer sortOrder { get; set; }
        @AuraEnabled
        public String pickerConditionJson { get; set; }
        @AuraEnabled
        public String picklistValuesText { get; set; }
    }

    public class QuestionDefinitionInput {
        @AuraEnabled
        public String id { get; set; }
        @AuraEnabled
        public String header { get; set; }
        @AuraEnabled
        public String objectType { get; set; }
        @AuraEnabled
        public String fieldName { get; set; }
        @AuraEnabled
        public String label { get; set; }
        @AuraEnabled
        public String type { get; set; }
        @AuraEnabled
        public Boolean isActive { get; set; }
        @AuraEnabled
        public Integer sortOrder { get; set; }
        @AuraEnabled
        public String pickerConditionJson { get; set; }
        @AuraEnabled
        public String picklistValuesText { get; set; }
    }

    @AuraEnabled(cacheable=true)
    public static QuestionFrameworkContext loadFramework(String automationId) {
        QuestionFrameworkContext context = new QuestionFrameworkContext();
        context.automationId = automationId;
        context.questions = new List<QuestionRowWrapper>();
        context.existingWhereClause = '';
        context.automationName = '';
        context.targetObject = '';

        if (String.isBlank(automationId)) {
            return context;
        }

        Communication_Automation__c automation = [
            SELECT Id, Name, Target_Object__c, Where_Clause__c
            FROM Communication_Automation__c
            WHERE Id = :automationId
            LIMIT 1
        ];

        context.automationName = automation.Name;
        context.targetObject = automation.Target_Object__c;
        context.existingWhereClause = automation.Where_Clause__c;
        context.questions = loadQuestionsForAutomation(automation.Target_Object__c, automation.Id);
        return context;
    }

    @AuraEnabled
    public static SaveResult saveFramework(String automationId, List<QuestionAnswerInput> answers) {
        if (String.isBlank(automationId)) {
            throw new AuraHandledException('Automation id is required.');
        }

        Communication_Automation__c automation = [
            SELECT Id, Where_Clause__c, Target_Object__c
            FROM Communication_Automation__c
            WHERE Id = :automationId
            LIMIT 1
        ];

        Map<String, QuestionRowWrapper> questionsById = new Map<String, QuestionRowWrapper>();
        List<QuestionRowWrapper> questions = loadQuestionsForAutomation(automation.Target_Object__c, automationId);
        for (QuestionRowWrapper row : questions) {
            questionsById.put(String.valueOf(row.id), row);
        }

        List<String> conditions = new List<String>();
        Integer selectedCount = 0;

        if (answers != null) {
            for (QuestionAnswerInput answer : answers) {
                if (answer == null || String.isBlank(answer.questionId)) {
                    continue;
                }

                QuestionRowWrapper question = questionsById.get(answer.questionId);
                if (question == null) {
                    continue;
                }

                String condition = buildCondition(question, answer);
                if (String.isBlank(condition)) {
                    continue;
                }

                conditions.add(condition);
                selectedCount++;
            }
        }

        if (conditions.isEmpty()) {
            throw new AuraHandledException('Please complete at least one answer before saving.');
        }

        String generatedWhereClause = String.join(conditions, ' AND ');
        automation.Where_Clause__c = RI_CommunicationAutomationUtils.normalizeWhereClause(generatedWhereClause);
        update automation;

        SaveResult result = new SaveResult();
        result.automationId = automation.Id;
        result.whereClause = automation.Where_Clause__c;
        result.selectedCount = selectedCount;
        return result;
    }

    @AuraEnabled
    public static QuestionAdminContext loadQuestionAdmin(String objectType) {
        QuestionAdminContext context = new QuestionAdminContext();
        context.questions = new List<QuestionAdminRow>();
        context.targetObject = objectType;

        if (String.isBlank(objectType)) {
            return context;
        }

        List<Lifecycle_Question__c> questions = [
            SELECT
                Id,
                Name,
                Object_Type__c,
                Field_Name__c,
                Label__c,
                Type__c,
                Is_Active__c,
                Sort_Order__c,
                Picker_Condition_JSON__c,
                Picklist_Values__c
            FROM Lifecycle_Question__c
            WHERE Object_Type__c = :objectType
            ORDER BY Is_Active__c DESC, Sort_Order__c NULLS LAST, CreatedDate
        ];

        for (Lifecycle_Question__c question : questions) {
            context.questions.add(toAdminRow(question));
        }

        return context;
    }

    @AuraEnabled
    public static void deleteQuestionDefinition(String questionId) {
        if (String.isBlank(questionId)) {
            throw new AuraHandledException('Question id is required.');
        }
        if (!Schema.sObjectType.Lifecycle_Question__c.isDeletable()) {
            throw new AuraHandledException('You do not have permission to delete lifecycle questions.');
        }

        List<Lifecycle_Question__c> existing = [
            SELECT Id
            FROM Lifecycle_Question__c
            WHERE Id = :questionId
            LIMIT 1
        ];
        if (existing.isEmpty()) {
            throw new AuraHandledException('Question not found.');
        }

        delete existing;
    }

    @AuraEnabled
    public static QuestionAdminRow saveQuestionDefinition(QuestionDefinitionInput input) {
        if (input == null) {
            throw new AuraHandledException('Question details are required.');
        }
        if (String.isBlank(input.header)) {
            throw new AuraHandledException('Header is required.');
        }
        if (String.isBlank(input.fieldName)) {
            throw new AuraHandledException('Field Name is required.');
        }
        if (String.isBlank(input.objectType)) {
            throw new AuraHandledException('Object Type is required.');
        }

        Lifecycle_Question__c question;
        if (String.isNotBlank(input.id)) {
            question = [
                SELECT
                    Id,
                    Name,
                    Communication_Automation__c,
                    Object_Type__c,
                    Field_Name__c,
                    Label__c,
                    Type__c,
                    Is_Active__c,
                    Sort_Order__c,
                    Picker_Condition_JSON__c,
                    Picklist_Values__c
                FROM Lifecycle_Question__c
                WHERE Id = :input.id
                LIMIT 1
            ];
        } else {
            question = new Lifecycle_Question__c();
        }

        question.Name = input.header.trim();
        question.Object_Type__c = input.objectType.trim();
        question.Field_Name__c = input.fieldName.trim();
        question.Label__c = input.label;
        question.Type__c = String.isBlank(input.type) ? 'Text' : input.type;
        question.Is_Active__c = input.isActive == null ? true : input.isActive;
        question.Sort_Order__c = input.sortOrder;
        question.Picker_Condition_JSON__c = input.pickerConditionJson;
        question.Picklist_Values__c = input.picklistValuesText;

        if (!Schema.sObjectType.Lifecycle_Question__c.isCreateable() && question.Id == null) {
            throw new AuraHandledException('You do not have permission to create lifecycle questions.');
        }
        if (!Schema.sObjectType.Lifecycle_Question__c.isUpdateable() && question.Id != null) {
            throw new AuraHandledException('You do not have permission to update lifecycle questions.');
        }

        upsert question;
        return toAdminRow(question);
    }

    private static QuestionAdminRow toAdminRow(Lifecycle_Question__c question) {
        QuestionAdminRow row = new QuestionAdminRow();
        row.id = question.Id;
        row.header = question.Name;
        row.objectType = question.Object_Type__c;
        row.fieldName = question.Field_Name__c;
        row.label = question.Label__c;
        row.type = question.Type__c;
        row.isActive = question.Is_Active__c;
        row.sortOrder = question.Sort_Order__c == null ? null : Integer.valueOf(String.valueOf(question.Sort_Order__c));
        row.pickerConditionJson = question.Picker_Condition_JSON__c;
        row.picklistValuesText = question.Picklist_Values__c;
        return row;
    }

    public static List<QuestionRowWrapper> loadQuestionsByObjectType(String objectType) {
        if (String.isBlank(objectType)) {
            return new List<QuestionRowWrapper>();
        }

        List<Lifecycle_Question__c> questions = [
            SELECT
                Id,
                Name,
                Object_Type__c,
                Field_Name__c,
                Label__c,
                Type__c,
                Picker_Condition_JSON__c,
                Picklist_Values__c,
                Sort_Order__c,
                Is_Active__c
            FROM Lifecycle_Question__c
            WHERE Is_Active__c = TRUE AND Object_Type__c = :objectType
            ORDER BY Sort_Order__c NULLS LAST, CreatedDate
        ];

        List<QuestionRowWrapper> rows = new List<QuestionRowWrapper>();
        for (Lifecycle_Question__c question : questions) {
            rows.add(buildQuestionRow(question));
        }
        return rows;
    }

    public static List<QuestionRowWrapper> loadQuestionsForAutomation(String targetObject, String automationId) {
        List<Lifecycle_Question__c> questions = [
            SELECT
                Id,
                Name,
                Communication_Automation__c,
                Object_Type__c,
                Field_Name__c,
                Label__c,
                Type__c,
                Picker_Condition_JSON__c,
                Picklist_Values__c,
                Sort_Order__c,
                Is_Active__c
            FROM Lifecycle_Question__c
            WHERE
                Is_Active__c = TRUE
                AND (Communication_Automation__c = :automationId
                OR Communication_Automation__c = NULL)
            ORDER BY Sort_Order__c NULLS LAST, CreatedDate
        ];

        List<QuestionRowWrapper> rows = new List<QuestionRowWrapper>();
        for (Lifecycle_Question__c question : questions) {
            if (String.isNotBlank(targetObject) && String.isNotBlank(question.Object_Type__c)) {
                if (question.Object_Type__c != targetObject) {
                    continue;
                }
            }
            rows.add(buildQuestionRow(question));
        }
        return rows;
    }

    private static QuestionRowWrapper buildQuestionRow(Lifecycle_Question__c question) {
        QuestionRowWrapper row = new QuestionRowWrapper();
        row.id = question.Id;
        row.header = question.Name;
        row.objectType = question.Object_Type__c;
        row.fieldName = question.Field_Name__c;
        row.label = question.Label__c;
        row.type = String.isBlank(question.Type__c) ? 'Text' : question.Type__c;
        row.sortOrder = question.Sort_Order__c == null ? null : Integer.valueOf(String.valueOf(question.Sort_Order__c));
        row.isActive = question.Is_Active__c;
        row.picklistValues = new List<Map<String, String>>();
        row.pickerFilters = new Map<String, Object>();
        row.pickerObjectApiName = question.Object_Type__c;
        row.value = '';
        row.values = new List<String>();

        String normalizedType = row.type != null ? row.type.trim().toLowerCase() : 'text';
        row.isPicklist = normalizedType == 'picklist';
        row.isMultiPicklist = normalizedType == 'multi picklist';
        row.isPicker = normalizedType == 'picker';
        row.isCheckbox = normalizedType == 'checkbox';
        row.isNumber = normalizedType == 'number';
        row.isDate = normalizedType == 'date';
        row.inputType = row.isNumber ? 'number' : row.isDate ? 'date' : row.isCheckbox ? 'checkbox' : 'text';

        populateFieldMetadata(row, question);
        return row;
    }

    private static void populateFieldMetadata(QuestionRowWrapper row, Lifecycle_Question__c question) {
        row.isFieldMultiPicklist = describeIsMultiPicklist(question.Object_Type__c, question.Field_Name__c);

        if (row.isPicklist || row.isMultiPicklist) {
            if (String.isNotBlank(question.Picklist_Values__c)) {
                row.picklistValues = buildPicklistValuesFromText(question.Picklist_Values__c);
            } else {
                row.picklistValues = buildPicklistValuesFromSchema(question);
            }
        }

        if (row.isPicker) {
            populatePickerMetadata(row, question);
        }
    }

    private static Boolean describeIsMultiPicklist(String objectApiName, String fieldApiName) {
        if (String.isBlank(objectApiName) || String.isBlank(fieldApiName)) {
            return false;
        }
        Schema.SObjectType sObjectType = Schema.getGlobalDescribe().get(objectApiName);
        if (sObjectType == null) {
            return false;
        }
        Schema.SObjectField field = sObjectType.getDescribe().fields.getMap().get(fieldApiName);
        if (field == null) {
            return false;
        }
        return field.getDescribe().getType() == Schema.DisplayType.MULTIPICKLIST;
    }

    private static List<Map<String, String>> buildPicklistValuesFromText(String commaSeparatedValues) {
        List<Map<String, String>> options = new List<Map<String, String>>();
        for (String val : commaSeparatedValues.split(',')) {
            String trimmed = val.trim();
            if (String.isNotBlank(trimmed)) {
                options.add(new Map<String, String>{ 'label' => trimmed, 'value' => trimmed });
            }
        }
        return options;
    }

    private static List<Map<String, String>> buildPicklistValuesFromSchema(Lifecycle_Question__c question) {
        if (String.isBlank(question.Object_Type__c) || String.isBlank(question.Field_Name__c)) {
            return new List<Map<String, String>>();
        }

        Schema.SObjectType sObjectType = Schema.getGlobalDescribe().get(question.Object_Type__c);
        if (sObjectType == null) {
            return new List<Map<String, String>>();
        }

        Map<String, Schema.SObjectField> fields = sObjectType.getDescribe().fields.getMap();
        if (!fields.containsKey(question.Field_Name__c)) {
            return new List<Map<String, String>>();
        }

        return buildPicklistValues(fields.get(question.Field_Name__c).getDescribe().getPicklistValues());
    }

    private static void populatePickerMetadata(QuestionRowWrapper row, Lifecycle_Question__c question) {
        if (String.isBlank(question.Object_Type__c) || String.isBlank(question.Field_Name__c)) {
            return;
        }

        Schema.SObjectType sObjectType = Schema.getGlobalDescribe().get(question.Object_Type__c);
        if (sObjectType == null) {
            return;
        }

        Map<String, Schema.SObjectField> fields = sObjectType.getDescribe().fields.getMap();
        if (!fields.containsKey(question.Field_Name__c)) {
            return;
        }

        Schema.DescribeFieldResult describe = fields.get(question.Field_Name__c).getDescribe();
        List<Schema.SObjectType> references = describe.getReferenceTo();
        if (!references.isEmpty()) {
            row.pickerObjectApiName = references[0].getDescribe().getName();
        }

        if (String.isNotBlank(question.Picker_Condition_JSON__c)) {
            try {
                row.pickerFilters = (Map<String, Object>) JSON.deserializeUntyped(question.Picker_Condition_JSON__c);
            } catch (Exception e) {
                row.pickerFilters = new Map<String, Object>();
            }
        }
    }

    private static List<Map<String, String>> buildPicklistValues(List<Schema.PicklistEntry> entries) {
        List<Map<String, String>> options = new List<Map<String, String>>();
        for (Schema.PicklistEntry entry : entries) {
            if (!entry.isActive()) {
                continue;
            }
            options.add(new Map<String, String>{ 'label' => entry.getLabel(), 'value' => entry.getValue() });
        }
        return options;
    }

    private static String buildCondition(QuestionRowWrapper question, QuestionAnswerInput answer) {
        if (String.isBlank(question.fieldName)) {
            return null;
        }

        String fieldName = question.fieldName;
        String normalizedType = question.type != null ? question.type.trim().toLowerCase() : 'text';

        if (normalizedType == 'multi picklist') {
            List<String> multiValues = new List<String>();
            if (answer.values != null) {
                for (String val : answer.values) {
                    if (String.isNotBlank(val)) {
                        multiValues.add('\'' + String.escapeSingleQuotes(val) + '\'');
                    }
                }
            }
            if (multiValues.isEmpty()) {
                return null;
            }
            // INCLUDES is the SOQL-mandated operator for genuine MULTIPICKLIST fields. For single-value
            // picklist fields configured with the multi-select pill UX (type='multi picklist'), INCLUDES
            // throws MALFORMED_QUERY — use IN instead.
            String operator = question.isFieldMultiPicklist == true ? 'INCLUDES' : 'IN';
            return fieldName + ' ' + operator + ' (' + String.join(multiValues, ', ') + ')';
        }

        if (normalizedType == 'checkbox') {
            if (String.isBlank(answer.value)) {
                return null;
            }
            return fieldName + ' = ' + answer.value;
        }

        if (normalizedType == 'number') {
            if (String.isBlank(answer.value)) {
                return null;
            }
            return fieldName + ' = ' + answer.value.trim();
        }

        if (normalizedType == 'date') {
            if (String.isBlank(answer.value)) {
                return null;
            }
            return fieldName + ' = ' + answer.value.trim();
        }

        if (normalizedType == 'picker') {
            String selectedId = String.isNotBlank(answer.recordId) ? answer.recordId : answer.value;
            if (String.isBlank(selectedId)) {
                return null;
            }
            return fieldName + ' = \'' + String.escapeSingleQuotes(selectedId) + '\'';
        }

        if (String.isBlank(answer.value)) {
            return null;
        }

        return fieldName + ' = \'' + String.escapeSingleQuotes(answer.value) + '\'';
    }
}
