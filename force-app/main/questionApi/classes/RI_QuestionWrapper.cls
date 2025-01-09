@SuppressWarnings('PMD.EmptyStatementBlock, PMD.ExcessivePublicCount, PMD.TooManyFields, PMD.NcssConstructorCount, PMD.CognitiveComplexity')
public class RI_QuestionWrapper{
    //Field pointers
    @AuraEnabled
    public String questionId{ get; set; }

    @AuraEnabled
    public String quoteSubmissionField{ get; set; }

    @AuraEnabled
    public String sfObjectFieldSource{ get; set; }

    @AuraEnabled
    public String secondaryFieldSource{ get; set; }

    @AuraEnabled
    public String sourceObjectType{ get; set; }

    @AuraEnabled
    public String secondaryObjectType{ get; set; }

    @AuraEnabled
    public String acordPath{ get; set; }

    @AuraEnabled
    public String addressPrefix{ get; set; }

    @AuraEnabled
    public String secondaryAddressPrefix{ get; set; }

    @AuraEnabled
    public String relatedSubheaderCode{ get; set; }

    //Display Details
    @AuraEnabled
    public String inputType{ get; set; }

     // Integer, Boolean, List, Date, Year/Month, Text, Percentage, Form, Address
    @AuraEnabled
    public String label{ get; set; }

    @AuraEnabled
    public Integer questionDisplayOrder{ get; set; }

    @AuraEnabled
    public Integer minValue{ get; set; }

    @AuraEnabled
    public Integer maxValue{ get; set; }

    @AuraEnabled
    public Date maxDate{ get; set; }

    @AuraEnabled
    public Integer step = 1;
    @AuraEnabled
    public String category{ get; set; }

    //Follow Up Details
    @AuraEnabled
    public Boolean hasFollowUp{ get; set; }

    @AuraEnabled
    public List<RI_QuestionWrapper> followUps{ get; set; }

    @AuraEnabled
    public List<String> controllingQuestions{ get; set; }

     //Comes from the API
    //Choice Details
    @AuraEnabled
    public Boolean choicesRequireAPI{ get; set; }

    @AuraEnabled
    public List<RI_ChoiceWrapper> choices{ get; set; }

    @AuraEnabled
    public String parentQuestionId{ get; set; }

    @AuraEnabled
    public String childQuestionId{ get; set; }

    @AuraEnabled
    public List<String> dependentQuestionIds{ get; set; }

    @AuraEnabled
    public Boolean hasDependentQuestion{ get; set; }

    //Form Details
    @AuraEnabled
    public Boolean hasFormQuestions{ get; set; }

    @AuraEnabled
    public List<RI_QuestionWrapper> formQuestions{ get; set; }

     //Default unanswered questions
    @AuraEnabled
    public List<List<RI_QuestionWrapper>> formEntries{ get; set; }

     //Answered
    @AuraEnabled
    public Map<String, List<RI_QuestionWrapper>> formEntryMap{ get; set; }

    //Store the answer so that we can pass wrappers
    //to get dependant choice values.
    //To date, only text/list questions have dependant choices
    @AuraEnabled
    public Object answer{ get; set; }

    //Global Flags
    @AuraEnabled
    public Boolean hasValidation{ get; set; }

     // Will be true if any validation flags are true
    @AuraEnabled
    public Boolean isRequired{ get; set; }

    @AuraEnabled
    public Boolean isMultiSelect{ get; set; }

    @AuraEnabled
    public Boolean isTypeAhead{ get; set; }

    @AuraEnabled
    public Boolean isBoolean{ get; set; }

    //Validation Flags
    @AuraEnabled
    public Boolean allowPastDate{ get; set; }

    @AuraEnabled
    public Boolean isPhoneNumber{ get; set; }

    @AuraEnabled
    public Boolean isEmailAddress{ get; set; }

    @AuraEnabled
    public Boolean isSSN{ get; set; }

    @AuraEnabled
    public Boolean isCurrency{ get; set; }

    @AuraEnabled
    public String validationFailedMessage{ get; set; }

    public RI_QuestionWrapper(RI_QuestionApiResponse.QuestionObject question){
        //Defaults
        this.hasFormQuestions = false;
        this.hasFollowUp = false;
        this.choicesRequireAPI = false;
        //Baseline details
        this.questionId = question.id;
        this.acordPath = question.acordPath;
        this.relatedSubheaderCode = question.presentation.subHeaderCode;

        //Display Details
        this.label = question.presentation.label;
        this.category = question.presentation.category;
        this.questionDisplayOrder = question.presentation.priority;
        if (RI_QuestionWrapperHelper.QUESTION_IDS_FOR_PERCENTAGE_OVERRIDE.contains(question.id)){
            this.label = this.label + ' (%)';
            this.inputType = 'PERCENTAGE';
        } else if (RI_QuestionWrapperHelper.QUESTION_IDS_FOR_DATE_OVERRIDE.contains(question.id)){
            this.inputType = 'date';
            this.maxDate = RI_QuestionWrapperHelper.maxDatesByQuestionIds.get(question.id);
        } else if (RI_QuestionWrapperHelper.QUESTION_IDS_FOR_INTEGER_OVERRIDE.contains(question.id)){
            this.inputType = 'integer';
        } else{
            this.inputType = RI_QuestionWrapperHelper.translateInputType(question.presentation.inputType);
        }
        // Setting mins and maxes if they have them (both percentage type and integer type questions)
        if (RI_QuestionWrapperHelper.minValuesByQuestionIds.containsKey(question.Id)){
            this.minValue = RI_QuestionWrapperHelper.minValuesByQuestionIds.get(question.Id);
        }
        if (RI_QuestionWrapperHelper.maxValuesByQuestionIds.containsKey(question.Id)){
            this.maxValue = RI_QuestionWrapperHelper.maxValuesByQuestionIds.get(question.Id);
        }

        //Choice Details
        this.choices = question.choiceDetail.choices;
        this.dependentQuestionIds = question.choiceDetail.dependentQuestionIds;
        this.choicesRequireAPI = question.choiceDetail.choiceType == 'API' || question.type == 'DEPENDENT';
        this.isTypeAhead = question.choiceDetail.choiceType == 'TYPEHEAD' || question.choiceDetail.choiceType == 'TYPEAHEAD';

        //Validation Flags
        this.isEmailAddress = question.presentation.inputType == 'EMAIL';
        this.allowPastDate = question.elementName != 'effectiveDate'; // Effective date is the only date that can not be in the past
        this.isPhoneNumber = question.presentation.inputType == 'TEL';
        this.isSSN = question.presentation.inputType == 'SSN' || question.presentation.inputType == 'FEIN';
        this.isCurrency = question.presentation.inputType == 'CURRENCY';

        //Form Details
        if (question.type == 'MULTI_FORM_INPUT'){
            this.hasFormQuestions = question.attributes[0].questions != null;
            this.formQuestions = new List<RI_QuestionWrapper>();
            List<String> addedQuestions = new List<String>();
            for (RI_QuestionApiResponse.QuestionObject formQuestionObject : question.attributes[0].questions){
                //Removing this makes it so we dont know if 0 is a single item in the payload or a baseline question
                //Filter afterwards if there is no data in the payload
                if (!addedQuestions.contains(formQuestionObject.id)){
                     //We just want a baseline list of questions, server returns duplicates
                    this.formQuestions.add(new RI_QuestionWrapper(formQuestionObject));
                    addedQuestions.add(formQuestionObject.id);
                }
            }
        }

        //Follow ups
        this.controllingQuestions = question.controllingQuestions;

        //Global Flags
        this.hasValidation = allowPastDate || isPhoneNumber || isEmailAddress || isSSN || isCurrency;
        this.isRequired = question.presentation.mandatory;
        this.hasFollowup = question.hasFollowup;
        this.isMultiSelect = question.presentation.inputType == 'MULTI_SELECT_CARDS' || question.presentation.inputType == 'MULTI_SELECT';
        this.isBoolean = this.inputType == 'boolean';

        //DefaultAnswer
        if (question.defaultAnswer.answer != null){
            this.answer = RI_QuotingHelper.convertValueByType(this.inputType, question.defaultAnswer.answer);
            //Multi select are a special case
            //Example `DEADBOLTS~FIREEXTINGUISHERS~SMOKEDETECTORS`
            if (this.isMultiSelect){
                String temp = String.valueOf(this.answer);
                this.answer = temp.split('~');
            }
        }
    }

    public RI_QuestionWrapper(Quote_Field_Definition__mdt quoteFieldDefinition){
        this.questionId = quoteFieldDefinition.Question_Id__c;
        this.label = quoteFieldDefinition.Label__c;
        this.questionDisplayOrder = Integer.valueOf(quoteFieldDefinition.Question_Order__c);
        this.inputType = RI_QuestionWrapperHelper.translateInputType(quoteFieldDefinition.Field_Type__c);
        this.acordPath = quoteFieldDefinition.acordPath__c;
        //Validation Flags
        this.isEmailAddress = quoteFieldDefinition.isEmail__c;
        this.allowPastDate = quoteFieldDefinition.canBePastDate__c;
        this.isPhoneNumber = quoteFieldDefinition.isPhone__c;
        this.isSSN = quoteFieldDefinition.isSSN__c;
        this.isCurrency = quoteFieldDefinition.isCurrency__c;

        this.hasValidation = allowPastDate || isPhoneNumber || isEmailAddress || isSSN || isCurrency;
        this.isRequired = quoteFieldDefinition.isRequired__c;
        mergeDataFromFieldDefinition(quoteFieldDefinition);
    }

    public RI_QuestionWrapper(){
        //This is pretty hacky for the unit tests, but saves a lot of time when the question is not the focus
        this.hasFormQuestions = false;
        this.isMultiSelect = false;
    }

    /**
     * Setters
     */
    public void mergeDataFromFieldDefinition(Quote_Field_Definition__mdt quoteFieldDefinition){
        //Fields
        this.sfObjectFieldSource = quoteFieldDefinition.SF_Field__c;
        this.secondaryFieldSource = quoteFieldDefinition.VRNA_Field__c;
        this.secondaryFieldSource = quoteFieldDefinition.Secondary_SF_Field__c;


        //Objects
        this.sourceObjectType = quoteFieldDefinition.sObject_Source__c;
        this.secondaryObjectType = quoteFieldDefinition.Secondary_sObject_Source__c;

        //Address Prefixes
        this.addressPrefix = quoteFieldDefinition.Address_Prefix__c;
        this.secondaryAddressPrefix = quoteFieldDefinition.Secondary_Address_Prefix__c;

        //Order override
        if (quoteFieldDefinition.Question_Order__c != null){
            //If we want to overwrite the display order we can do so from the mdt
            this.questionDisplayOrder = Integer.valueOf(quoteFieldDefinition.Question_Order__c);
        }
    }


    public void setValidationFailedMessage(String validationFailedMessage){
        if(String.isNotBlank(validationFailedMessage)){
            this.validationFailedMessage = validationFailedMessage;
        }
    }
}