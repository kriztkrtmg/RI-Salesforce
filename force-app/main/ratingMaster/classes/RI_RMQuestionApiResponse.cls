/**
 * Cloned from RI_QuestionApiResponse for ratingMaster independence.
 * Parses Phoenix API JSON response into List<RI_RMQuestionWrapper>.
 */
@SuppressWarnings('PMD.ExcessivePublicCount, PMD.CognitiveComplexity, PMD.NcssConstructorCount')
public class RI_RMQuestionApiResponse {
    public List<RI_RMQuestionWrapper> questions;
    public ErrorDetail errors;

    public RI_RMQuestionApiResponse(Object responsePayload) {
        try {
            List<QuestionObject> apiQuestions = (List<QuestionObject>) JSON.deserialize(
                (String) responsePayload,
                List<QuestionObject>.class
            );
            Map<String, RI_RMQuestionWrapper> allQuestions = new Map<String, RI_RMQuestionWrapper>();

            // First pass: create all wrappers
            for (QuestionObject apiQuestion : apiQuestions) {
                RI_RMQuestionWrapper newQuestionWrapper = new RI_RMQuestionWrapper(apiQuestion);
                if (allQuestions.containsKey(newQuestionWrapper.questionId)) {
                    allQuestions.put(
                        newQuestionWrapper.questionId + '_' + newQuestionWrapper.acordPath,
                        newQuestionWrapper
                    );
                } else {
                    allQuestions.put(newQuestionWrapper.questionId, newQuestionWrapper);
                }
            }

            // Second pass: build dependent question chains (journey questions)
            for (RI_RMQuestionWrapper question : allQuestions.values()) {
                if (question.dependentQuestionIds != null) {
                    for (String dependentId : question.dependentQuestionIds) {
                        if (allQuestions.containsKey(dependentId)) {
                            RI_RMQuestionWrapper possibleParent = allQuestions.get(dependentId);
                            if (String.isBlank(possibleParent.childQuestionId)) {
                                possibleParent.childQuestionId = question.questionId;
                                possibleParent.hasDependentQuestion = true;
                                question.parentQuestionId = possibleParent.questionId;
                                question.hasDependentQuestion = true;
                            }
                        }
                    }
                }
            }

            questions = new List<RI_RMQuestionWrapper>();
            questions = allQuestions.values();
        } catch (JSONException jException) {
            errors = (ErrorDetail) JSON.deserialize((String) responsePayload, ErrorDetail.class);
        }
    }

    public Boolean hasErrored() {
        return errors != null;
    }

    // ── Inner Classes for JSON deserialization ──

    public class ErrorDetail {
        @AuraEnabled
        public Integer status;
        @AuraEnabled
        public String message;
        @AuraEnabled
        public List<ErrorDefinition> subErrors;
    }

    public class ErrorDefinition {
        @AuraEnabled
        public String fieldName;
        @AuraEnabled
        public String message;
    }

    public class QuestionObject {
        @AuraEnabled
        public String id;
        @AuraEnabled
        public ChoicesObject choiceDetail;
        @AuraEnabled
        public String type;
        @AuraEnabled
        public String elementName;
        @AuraEnabled
        public String acordPath;
        @AuraEnabled
        public Boolean hasFollowup;
        @AuraEnabled
        public Boolean hasValidation;
        @AuraEnabled
        public List<PropagationObject> propagation;
        @AuraEnabled
        public PresentationObject presentation;
        @AuraEnabled
        public List<AttributesObject> attributes;
        @AuraEnabled
        public List<String> controllingQuestions;
        @AuraEnabled
        public DefaultAnswer defaultAnswer;
        @AuraEnabled
        public String directDependentQuestionId;
        @AuraEnabled
        public ValidationConditionObject validationCondition;
        @AuraEnabled
        public String validationMessage;
        @AuraEnabled
        public Boolean generateRegexUsingParentAnswer;
    }

    public class PropagationObject {
        @AuraEnabled
        public PropagationCondition propagationCondition;
    }

    public class PropagationCondition {
        @AuraEnabled
        public String operator;
        @AuraEnabled
        public List<String> constantValue;
    }

    // Phoenix attaches validation rules per question: {operator, constantValue}.
    // constantValue arrives as a scalar String for some rules (e.g. "NEXT_FULL_DATE")
    // and as a JSON array for others — typed as Object so JSON.deserialize accepts
    // either shape; the wrapper normalizes to List<String>.
    public class ValidationConditionObject {
        @AuraEnabled
        public String operator;
        @AuraEnabled
        public Object constantValue;
    }

    public class PresentationObject {
        @AuraEnabled
        public String label;
        @AuraEnabled
        public String inputType;
        @AuraEnabled
        public String category;
        @AuraEnabled
        public String subHeaderCode;
        @AuraEnabled
        public Boolean mandatory;
        @AuraEnabled
        public Integer priority;
    }

    public class AttributesObject {
        @AuraEnabled
        public String title;
        @AuraEnabled
        public String actionText;
        @AuraEnabled
        public String secondaryActionText;
        @AuraEnabled
        public List<QuestionObject> questions;
    }

    public class ChoicesObject {
        @AuraEnabled
        public List<String> dependentQuestionIds;
        @AuraEnabled
        public List<RI_RMChoiceWrapper> choices;
        @AuraEnabled
        public String choiceType;
        @AuraEnabled
        public String choiceAPI;
    }

    public class DefaultAnswer {
        @AuraEnabled
        public String answer;
        @AuraEnabled
        public DisclaimerObject disclaimer;
    }

    public class DisclaimerObject {
        @AuraEnabled
        public String category;
        @AuraEnabled
        public String message;
    }
}