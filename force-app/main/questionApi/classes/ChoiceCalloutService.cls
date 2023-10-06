public class ChoiceCalloutService {
    public static List<ChoiceWrapper> getChoicesForQuestion(Quote_Request__c quoteRequest, String questionToGetChoicesFor, List<QuestionWrapper> answers){
        Map<String, Object> requestPayload = new Map<String, Object>();
        requestPayload.put('baseRequest', buildBaseRequestionNode(quoteRequest));
        requestPayload.put('additionalParameters', buildAnswersNode(answers));
        //Get choices
        String responseRaw = ChoiceCalloutServiceHelper.getChoices(quoteRequest.Line_of_Business_Type__c, questionToGetChoicesFor, JSON.serialize(requestPayload));
        //Parse choices
        return ( List<ChoiceWrapper> ) JSON.deserialize(responseRaw, List<ChoiceWrapper>.class);
    }

    public static List<ChoiceWrapper> getChoicesForTypeahead(Quote_Request__c quoteRequest, String questionToGetChoicesFor, String valueTyped){
        Map<String, Object> requestPayload = new Map<String, Object>();
        requestPayload.put('baseRequest', buildBaseRequestionNode(quoteRequest));
        requestPayload.put('query', valueTyped);
        //Get choices
        String responseRaw = ChoiceCalloutServiceHelper.getChoices(quoteRequest.Line_of_Business_Type__c, questionToGetChoicesFor, JSON.serialize(requestPayload));
        //Parse choices
        List<ChoiceWrapper> returnChoices = new List<ChoiceWrapper>();
        if(String.isNotBlank(responseRaw)){
            //Response Raw is a blank string if the query has no results
            returnChoices = ( List<ChoiceWrapper> ) JSON.deserialize(responseRaw, List<ChoiceWrapper>.class);
        }
        return returnChoices;
    }

    public static List<ChoiceWrapper> getChoiceForTypeaheadCode(Quote_Request__c quoteRequest, String questionToGetChoicesFor, String code){
        Map<String, Object> requestPayload = new Map<String, Object>();
        requestPayload.put('baseRequest', buildBaseRequestionNode(quoteRequest));
        requestPayload.put('code', code);
        //Get choices
        String responseRaw = ChoiceCalloutServiceHelper.getChoices(quoteRequest.Line_of_Business_Type__c, questionToGetChoicesFor, JSON.serialize(requestPayload));
        //Parse choices
        List<ChoiceWrapper> returnChoices = new List<ChoiceWrapper>();
        if(String.isNotBlank(responseRaw)){
            //Response Raw is a blank string if the query has no results
            returnChoices = ( List<ChoiceWrapper> ) JSON.deserialize(responseRaw, List<ChoiceWrapper>.class);
        }
        return returnChoices;
    }

    static Map<String, Object> buildBaseRequestionNode(Quote_Request__c quoteRequest){
        //Build baseline choices and address
        Map<String, Object> baseRequest = new Map<String, Object>();
        baseRequest.put('carriers', CalloutServicesUtil.buildCarrierNode(quoteRequest));
        baseRequest.put('address', CalloutServicesUtil.buildAddressNode(quoteRequest));
        return baseRequest;
    }

    static Map<String, Object> buildAnswersNode(List<QuestionWrapper> answeredQuestions){
        Map<String, Object> answersNode = new Map<String, Object>();
        for(QuestionWrapper currentQuestion : answeredQuestions){
            answersNode.put(
                currentQuestion.questionId,
                currentQuestion.answer 
            );
        }
        return answersNode;
    }
}
