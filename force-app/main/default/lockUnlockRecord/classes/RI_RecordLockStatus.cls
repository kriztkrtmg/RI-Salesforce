public with sharing class RI_RecordLockStatus {
    
    @InvocableMethod
    public static List<Response> getStatus(List<Request> requests) {
        String recordId = requests[0].recordId;

        Boolean lockStatus = Approval.isLocked(recordId);
      
        Response response = new Response();

        response.locked = lockStatus;
     
        List<Response> responseWrapper= new List<Response>();
        responseWrapper.add(response);
        return responseWrapper;
    
    }

    public class InvocableErrorException extends Exception{}

    public class Request {

      @InvocableVariable
      public String recordId;
      
    }
    
    public class Response {
     
       @invocableVariable
        public Boolean locked; 
        
    }
    
    public class InvocableActionException extends Exception {}

}