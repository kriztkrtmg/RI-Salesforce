@SuppressWarnings( 'PMD.ExcessivePublicCount, PMD.CognitiveComplexity, PMD.NcssConstructorCount' )
public class RI_QuestionApiResponse {
    public List<RI_QuestionWrapper> questions;
    public ErrorDetail errors;
        
    public RI_QuestionApiResponse(Object responsePayload){
                try{
                    List<QuestionObject> apiQuestions = ( List<QuestionObject> ) JSON.deserialize((String)responsePayload, List<QuestionObject>.class);
                    Map<String, RI_QuestionWrapper> allQuestions = new Map<String, RI_QuestionWrapper>();
                    //Collect all of the questions first so we dont have any missing pieces going 1 by 1
                    for(QuestionObject apiQuestion : apiQuestions){
                        RI_QuestionWrapper newQuestionWrapper = new RI_QuestionWrapper(apiQuestion);
                        // Currently checking if the questionId already exists for duplicates, then altering the key
                        // to include acordPath for the duplicate.
                        if (allQuestions.containsKey(newQuestionWrapper.questionId)) {
                            allQuestions.put(newQuestionWrapper.questionId + '_' + newQuestionWrapper.acordPath, newQuestionWrapper);
                        } else {
                            allQuestions.put(newQuestionWrapper.questionId, newQuestionWrapper);
                        }
                    }
                    
                    //Second loop to make our connections
                    for(RI_QuestionWrapper question : allQuestions.values()){
                        if(question.dependentQuestionIds != null){
                            for(String dependentId : question.dependentQuestionIds){
                                //if our master list has the parent question
                                if(allQuestions.containsKey(dependentId)){
                                    RI_QuestionWrapper possibleParent = allQuestions.get(dependentId);
                                    //if that parent question is not spoken for
                                    if(String.isBlank(possibleParent.childQuestionId)){
                                        possibleParent.childQuestionId = question.questionId;
                                        possibleParent.hasDependentQuestion = true;
                                        //Make sure to connect the child so that the end of the chain is processed as well
                                        question.parentQuestionId = possibleParent.questionId;
                                        question.hasDependentQuestion = true;
                                    }
                                }
                            }
                        }
                    }
                    questions = new List<RI_QuestionWrapper>();
                    questions = allQuestions.values();
                }catch(JSONException jException){
                    errors = ( ErrorDetail ) JSON.deserialize((String)responsePayload, ErrorDetail.class);
                }
    }

    public Boolean hasErrored(){
        return errors != null;
    }

    public class ErrorDetail {
        @AuraEnabled public Integer status;
        @AuraEnabled public String message;
        @AuraEnabled public List<ErrorDefinition> subErrors;
    }
    public class ErrorDefinition{
        @AuraEnabled public String fieldName;
        @AuraEnabled public String message;
    }
    /**
     * Base question object for parsing. 
     */
    public class QuestionObject{
        @AuraEnabled public String id;
        @AuraEnabled public ChoicesObject choiceDetail;
        @AuraEnabled public String type;
        @AuraEnabled public String elementName;
        @AuraEnabled public String acordPath;
        @AuraEnabled public Boolean hasFollowup;
        @AuraEnabled public Boolean hasValidation;
        @AuraEnabled public List<PropagationObject> propagation;
        @AuraEnabled public PresentationObject presentation;
        @AuraEnabled public List<AttributesObject> attributes;
        @AuraEnabled public List<String> controllingQuestions;
        @AuraEnabled public DefaultAnswer defaultAnswer;
    }
    /**
     * Propagation
     */
    public class PropagationObject{
        @AuraEnabled public PropagationCondition propagationCondition;
    }
    public class PropagationCondition{
        @AuraEnabled public String operator;
        @AuraEnabled public List<String> constantValue;
    }
    /**
     * Presentation
     */
    public class PresentationObject{
        @AuraEnabled public String label;
        @AuraEnabled public String inputType;
        @AuraEnabled public String category;
        @AuraEnabled public String subHeaderCode;
        @AuraEnabled public Boolean mandatory;
        @AuraEnabled public Integer priority;
    }
    /**
     * Attributes
     */
    public class AttributesObject{
        @AuraEnabled public String title;
        @AuraEnabled public String actionText;
        @AuraEnabled public String secondaryActionText;
        @AuraEnabled public List<QuestionObject> questions;
    }
    /**
     * Choices
     */
    public class ChoicesObject{
        @AuraEnabled public List<String> dependentQuestionIds;
        @AuraEnabled public List<RI_ChoiceWrapper> choices;
        @AuraEnabled public String choiceType;
        @AuraEnabled public String choiceAPI;
    }
    /**
     * Default Answer
     */
    public class DefaultAnswer{
        @AuraEnabled public String answer;
        @AuraEnabled public DisclaimerObject disclaimer;
    }
    /**
     * Disclaimer
     */
    public class DisclaimerObject{
        @AuraEnabled public String category;
        @AuraEnabled public String message;
    }
}