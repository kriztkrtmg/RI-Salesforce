/**
 * Cloned from RI_QuestionWrapper for ratingMaster independence.
 * Full question DTO with 40+ fields for Phoenix API integration.
 */
@SuppressWarnings('PMD.ExcessivePublicCount, PMD.TooManyFields, PMD.NcssConstructorCount, PMD.CognitiveComplexity')
public class RI_RMQuestionWrapper {
    // Field pointers
    @AuraEnabled
    public String questionId { get; set; }
    @AuraEnabled
    public String quoteSubmissionField { get; set; }
    @AuraEnabled
    public String sfObjectFieldSource { get; set; }
    @AuraEnabled
    public String secondaryFieldSource { get; set; }
    @AuraEnabled
    public String sourceObjectType { get; set; }
    @AuraEnabled
    public String secondaryObjectType { get; set; }
    @AuraEnabled
    public String acordPath { get; set; }
    @AuraEnabled
    public String addressPrefix { get; set; }
    @AuraEnabled
    public String secondaryAddressPrefix { get; set; }
    @AuraEnabled
    public String relatedSubheaderCode { get; set; }

    // Display Details
    @AuraEnabled
    public String inputType { get; set; }
    @AuraEnabled
    public String label { get; set; }
    @AuraEnabled
    public Integer questionDisplayOrder { get; set; }
    @AuraEnabled
    public Integer minValue { get; set; }
    @AuraEnabled
    public Integer maxValue { get; set; }
    @AuraEnabled
    public Date maxDate { get; set; }
    @AuraEnabled
    public Integer step = 1;
    @AuraEnabled
    public String category { get; set; }

    // Follow Up Details
    @AuraEnabled
    public Boolean hasFollowUp { get; set; }
    @AuraEnabled
    public List<RI_RMQuestionWrapper> followUps { get; set; }
    @AuraEnabled
    public List<String> controllingQuestions { get; set; }

    // Choice Details
    @AuraEnabled
    public Boolean choicesRequireAPI { get; set; }
    @AuraEnabled
    public List<RI_RMChoiceWrapper> choices { get; set; }
    @AuraEnabled
    public String parentQuestionId { get; set; }
    @AuraEnabled
    public String childQuestionId { get; set; }
    @AuraEnabled
    public List<String> dependentQuestionIds { get; set; }
    @AuraEnabled
    public Boolean hasDependentQuestion { get; set; }
    @AuraEnabled
    public String directDependentQuestionId { get; set; }

    // Form Details
    @AuraEnabled
    public Boolean hasFormQuestions { get; set; }
    @AuraEnabled
    public List<RI_RMQuestionWrapper> formQuestions { get; set; }
    @AuraEnabled
    public List<List<RI_RMQuestionWrapper>> formEntries { get; set; }
    @AuraEnabled
    public Map<String, List<RI_RMQuestionWrapper>> formEntryMap { get; set; }

    // Answer — String for JSON deserialization from LWC; type conversion happens in PayloadBuilderHelper
    @AuraEnabled
    public String answer { get; set; }
    @AuraEnabled
    public String answerLabel { get; set; }

    // Set when Apex's choices fetch (backfillChoicesRecursive) fails for a question
    // that has a stored answer — lets the LWC render an inline "couldn't load
    // options, please reload" hint on resume without the LWC having to itself
    // re-issue the failed call.
    @AuraEnabled
    public String choicesLoadError { get; set; }

    // Global Flags
    @AuraEnabled
    public Boolean hasValidation { get; set; }
    @AuraEnabled
    public Boolean isRequired { get; set; }
    @AuraEnabled
    public Boolean isMultiSelect { get; set; }
    @AuraEnabled
    public Boolean isTypeAhead { get; set; }
    @AuraEnabled
    public Boolean isBoolean { get; set; }

    // Validation Flags
    @AuraEnabled
    public Boolean allowPastDate { get; set; }
    @AuraEnabled
    public Boolean isPhoneNumber { get; set; }
    @AuraEnabled
    public Boolean isEmailAddress { get; set; }
    @AuraEnabled
    public Boolean isSSN { get; set; }
    @AuraEnabled
    public Boolean isCurrency { get; set; }
    // Runtime failure text shown to the user after a validation call returns an error.
    @AuraEnabled
    public String validationFailedMessage { get; set; }

    // Phoenix-supplied rule (template, not a runtime failure):
    //   validationCondition.operator + validationCondition.constantValue + validationMessage
    @AuraEnabled
    public String validationOperator { get; set; }
    @AuraEnabled
    public List<String> validationConstantValues { get; set; }
    @AuraEnabled
    public String validationMessage { get; set; }
    @AuraEnabled
    public Boolean generateRegexUsingParentAnswer { get; set; }

    /**
     * Constructor from Phoenix API response question object.
     */
    public RI_RMQuestionWrapper(RI_RMQuestionApiResponse.QuestionObject question) {
        // Defaults
        this.hasFormQuestions = false;
        this.hasFollowUp = false;
        this.choicesRequireAPI = false;

        // Baseline details
        this.questionId = question.id;
        this.acordPath = question.acordPath;
        this.relatedSubheaderCode = question.presentation.subHeaderCode;

        // Display Details
        this.label = question.presentation.label;
        this.category = question.presentation.category;
        this.questionDisplayOrder = question.presentation.priority;

        if (RI_RMQuestionWrapperHelper.QUESTION_IDS_FOR_PERCENTAGE_OVERRIDE.contains(question.id)) {
            this.label = this.label + ' (%)';
            this.inputType = 'PERCENTAGE';
        } else if (RI_RMQuestionWrapperHelper.QUESTION_IDS_FOR_DATE_OVERRIDE.contains(question.id)) {
            this.inputType = 'date';
            this.maxDate = RI_RMQuestionWrapperHelper.maxDatesByQuestionIds.get(question.id);
        } else if (RI_RMQuestionWrapperHelper.QUESTION_IDS_FOR_INTEGER_OVERRIDE.contains(question.id)) {
            this.inputType = 'integer';
        } else {
            this.inputType = RI_RMQuestionWrapperHelper.translateInputType(question.presentation.inputType);
        }

        // Min/max values
        if (RI_RMQuestionWrapperHelper.minValuesByQuestionIds.containsKey(question.id)) {
            this.minValue = RI_RMQuestionWrapperHelper.minValuesByQuestionIds.get(question.id);
        }
        if (RI_RMQuestionWrapperHelper.maxValuesByQuestionIds.containsKey(question.id)) {
            this.maxValue = RI_RMQuestionWrapperHelper.maxValuesByQuestionIds.get(question.id);
        }

        // Choice Details
        this.choices = question.choiceDetail.choices;
        this.dependentQuestionIds = question.choiceDetail.dependentQuestionIds;
        this.choicesRequireAPI = question.choiceDetail.choiceType == 'API' || question.type == 'DEPENDENT';
        this.isTypeAhead =
            question.choiceDetail.choiceType == 'TYPEHEAD' ||
            question.choiceDetail.choiceType == 'TYPEAHEAD';

        // Sequential visibility: which question to show AFTER this one is answered
        this.directDependentQuestionId = question.directDependentQuestionId;

        // Validation Flags
        this.isEmailAddress = question.presentation.inputType == 'EMAIL';
        this.allowPastDate = question.elementName != 'effectiveDate';
        this.isPhoneNumber = question.presentation.inputType == 'TEL';
        this.isSSN = question.presentation.inputType == 'SSN' || question.presentation.inputType == 'FEIN';
        this.isCurrency = question.presentation.inputType == 'CURRENCY';

        // Phoenix-supplied validation rule (operator/constantValue/message). constantValue
        // arrives as a String for scalar rules and a List for membership rules — normalize
        // to List<String> so the LWC and validator paths see a single shape.
        this.validationMessage = question.validationMessage;
        this.generateRegexUsingParentAnswer = question.generateRegexUsingParentAnswer;
        if (question.validationCondition != null) {
            this.validationOperator = question.validationCondition.operator;
            this.validationConstantValues = normalizeConstantValue(question.validationCondition.constantValue);
        }

        // Form Details
        if (question.type == 'MULTI_FORM_INPUT') {
            this.hasFormQuestions =
                question.attributes != null &&
                !question.attributes.isEmpty() &&
                question.attributes[0].questions != null;
            this.formQuestions = new List<RI_RMQuestionWrapper>();
            List<String> addedQuestions = new List<String>();
            if (this.hasFormQuestions) {
                for (RI_RMQuestionApiResponse.QuestionObject formQuestionObject : question.attributes[0].questions) {
                    if (!addedQuestions.contains(formQuestionObject.id)) {
                        this.formQuestions.add(new RI_RMQuestionWrapper(formQuestionObject));
                        addedQuestions.add(formQuestionObject.id);
                    }
                }
            }
        }

        // Follow ups
        this.controllingQuestions = question.controllingQuestions;

        // Global Flags. Honor Phoenix's `validation` flag as authoritative — the legacy
        // input-type OR remains as a fallback for input-type-derived UX hints (date pickers,
        // phone formatting) when Phoenix sent no rule.
        this.hasValidation =
            (question.hasValidation == true) ||
            allowPastDate ||
            isPhoneNumber ||
            isEmailAddress ||
            isSSN ||
            isCurrency;
        this.isRequired = question.presentation.mandatory;
        this.hasFollowUp = question.hasFollowup;
        this.isMultiSelect =
            question.presentation.inputType == 'MULTI_SELECT_CARDS' ||
            question.presentation.inputType == 'MULTI_SELECT';
        this.isBoolean = this.inputType == 'boolean';

        // Default Answer
        if (question.defaultAnswer != null && question.defaultAnswer.answer != null) {
            this.answer = String.valueOf(convertValueByType(this.inputType, question.defaultAnswer.answer));
        }
    }

    /**
     * Default constructor for manual construction.
     */
    public RI_RMQuestionWrapper() {
        this.hasFormQuestions = false;
        this.isMultiSelect = false;
    }

    public void setValidationFailedMessage(String message) {
        if (String.isNotBlank(message)) {
            this.validationFailedMessage = message;
        }
    }

    /**
     * Merges SObject-field mapping metadata onto this wrapper so downstream prefill
     * (RI_RMAssetService.fillupAnswerToQuestions) knows which field to read.
     * Only writes SObject-side fields — leaves acordPath (Phoenix-owned) alone.
     * Normalizes Address_Prefix__c 'None' sentinel to null so prefill doesn't call
     * RI_AddressHelpers.pullAddressFromObjectWithPrefix with a bogus prefix.
     */
    public void mergeDataFromFieldDefinition(Quote_Field_Definition__mdt def) {
        if (def == null) {
            return;
        }
        this.sfObjectFieldSource = def.SF_Field__c;
        this.secondaryFieldSource = def.Secondary_SF_Field__c;
        this.sourceObjectType = def.sObject_Source__c;
        this.secondaryObjectType = def.Secondary_sObject_Source__c;
        this.addressPrefix = normalizeAddressPrefix(def.Address_Prefix__c);
        this.secondaryAddressPrefix = normalizeAddressPrefix(def.Secondary_Address_Prefix__c);

        if (def.Question_Order__c != null) {
            this.questionDisplayOrder = Integer.valueOf(def.Question_Order__c);
        }
    }

    private static String normalizeAddressPrefix(String raw) {
        if (String.isBlank(raw) || raw.equalsIgnoreCase('None')) {
            return null;
        }
        return raw;
    }

    /**
     * Phoenix sends validationCondition.constantValue as either a scalar
     * ("NEXT_FULL_DATE") or a List (allowed-values membership). Collapse to
     * List<String> so downstream consumers see one shape.
     */
    private static List<String> normalizeConstantValue(Object raw) {
        if (raw == null) {
            return null;
        }
        if (raw instanceof List<Object>) {
            List<String> out = new List<String>();
            for (Object o : (List<Object>) raw) {
                if (o != null) {
                    out.add(String.valueOf(o));
                }
            }
            return out;
        }
        return new List<String>{ String.valueOf(raw) };
    }

    /**
     * Converts a value to the appropriate type based on question inputType.
     */
    private static Object convertValueByType(String inputType, Object value) {
        if (value == null) {
            return null;
        }
        String stringValue = String.valueOf(value);
        if (inputType == 'boolean') {
            return stringValue.equalsIgnoreCase('true') || stringValue.equalsIgnoreCase('yes');
        }
        if (inputType == 'integer') {
            try {
                return Integer.valueOf(stringValue);
            } catch (Exception e) {
                return stringValue;
            }
        }
        return stringValue;
    }
}