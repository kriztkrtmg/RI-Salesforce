public  class RI_QuestionCalloutErrorHandlerImpl implements RI_HttpCalloutErrorHandlerInterface {

    static final String INVALID_VALUE = 'Invalid value';

    public RI_HttpCalloutErrorWrapper processError(HttpResponse response, RI_HttpCalloutUtilityParams params){
        RI_HttpCalloutErrorWrapper result = new RI_HttpCalloutErrorWrapper();
        if(response?.getStatusCode() == 500 ){
            result.errorMessage = response.getBody();
        } else {
            handleErrors(response, result);
        }
        if(String.isNotBlank(result.errorMessage)){
            throw new QuestionCalloutServiceException(result.errorMessage);
        }
        return result;
    }

    static void handleErrors(HttpResponse response, RI_HttpCalloutErrorWrapper result){
        QuestionErrorWrapper wrapper;
        if(response?.getStatusCode() == 400 || response?.getStatusCode() == 401 || response?.getStatusCode() == 404 && String.isNotBlank(response?.getBody())){
            try{
                wrapper = ( QuestionErrorWrapper ) JSON.deserialize(response.getBody(), QuestionErrorWrapper.class);
                if(wrapper.message == INVALID_VALUE){
                    for(SubError err : wrapper.subErrors ){
                        result.errorMessage += err.message + '\n';
                    }
                }
            } catch(Exception e){
                result.errorMessage = e.getMessage();
            }
            Logger.error(result.errorMessage);
        }
    }

    public class QuestionCalloutServiceException extends Exception{}

    class QuestionErrorWrapper{
        public Integer status;
        public String message; 
        public List<SubError> subErrors;
    }

    class SubError{
        public String fieldName;
        public String message;
    }
}