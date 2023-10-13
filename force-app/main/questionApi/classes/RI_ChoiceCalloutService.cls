public class RI_ChoiceCalloutService {
    public static List<RI_ChoiceWrapper> getChoicesForQuestion(Quote_Request__c quoteRequest, String questionToGetChoicesFor, List<RI_QuestionWrapper> answers){
        Map<String, Object> requestPayload = new Map<String, Object>();
        requestPayload.put('baseRequest', buildBaseRequestionNode(quoteRequest));
        requestPayload.put('additionalParameters', buildAnswersNode(answers));
        //Get choices
        String responseRaw = RI_ChoiceCalloutServiceHelper.getChoices(quoteRequest.Line_of_Business_Type__c, questionToGetChoicesFor, JSON.serialize(requestPayload));
        //Parse choices
        return ( List<RI_ChoiceWrapper> ) JSON.deserialize(responseRaw, List<RI_ChoiceWrapper>.class);
    }

    public static List<RI_ChoiceWrapper> getChoicesForTypeahead(Quote_Request__c quoteRequest, String questionToGetChoicesFor, String valueTyped){
        Map<String, Object> requestPayload = new Map<String, Object>();
        requestPayload.put('baseRequest', buildBaseRequestionNode(quoteRequest));
        requestPayload.put('query', valueTyped);
        //Get choices
        String responseRaw = RI_ChoiceCalloutServiceHelper.getChoices(quoteRequest.Line_of_Business_Type__c, questionToGetChoicesFor, JSON.serialize(requestPayload));
        //Parse choices
        List<RI_ChoiceWrapper> returnChoices = new List<RI_ChoiceWrapper>();
        if(String.isNotBlank(responseRaw)){
            //Response Raw is a blank string if the query has no results
            returnChoices = ( List<RI_ChoiceWrapper> ) JSON.deserialize(responseRaw, List<RI_ChoiceWrapper>.class);
        }
        return returnChoices;
    }

    public static List<RI_ChoiceWrapper> getChoiceForTypeaheadCode(Quote_Request__c quoteRequest, String questionToGetChoicesFor, String code){
        Map<String, Object> requestPayload = new Map<String, Object>();
        requestPayload.put('baseRequest', buildBaseRequestionNode(quoteRequest));
        requestPayload.put('code', code);
        //Get choices
        String responseRaw = RI_ChoiceCalloutServiceHelper.getChoices(quoteRequest.Line_of_Business_Type__c, questionToGetChoicesFor, JSON.serialize(requestPayload));
        //Parse choices
        List<RI_ChoiceWrapper> returnChoices = new List<RI_ChoiceWrapper>();
        if(String.isNotBlank(responseRaw)){
            //Response Raw is a blank string if the query has no results
            returnChoices = ( List<RI_ChoiceWrapper> ) JSON.deserialize(responseRaw, List<RI_ChoiceWrapper>.class);
        }
        return returnChoices;
    }

    static Map<String, Object> buildBaseRequestionNode(Quote_Request__c quoteRequest){
        //Build baseline choices and address
        Map<String, Object> baseRequest = new Map<String, Object>();
        baseRequest.put('carriers', RI_CalloutServicesUtil.buildCarrierNode(quoteRequest));
        baseRequest.put('address', RI_CalloutServicesUtil.buildAddressNode(quoteRequest));
        return baseRequest;
    }

    static Map<String, Object> buildAnswersNode(List<RI_QuestionWrapper> answeredQuestions){
        Map<String, Object> answersNode = new Map<String, Object>();
        for(RI_QuestionWrapper currentQuestion : answeredQuestions){
            answersNode.put(
                currentQuestion.questionId,
                currentQuestion.answer 
            );
        }
        return answersNode;
    }
}
