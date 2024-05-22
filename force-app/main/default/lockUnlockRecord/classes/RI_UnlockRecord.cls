public without sharing class RI_UnlockRecord {
    
    @InvocableMethod
    public static List<Response> unlock(List<Request> requests) {
        List<Response> responseWrapper= new List<Response>();
        
        for (Request i:  requests) {
            String recordId = i.recordId;
            
            Approval.UnlockResult unlockResult = Approval.unlock(recordId);
            
            Response response = new Response();
            
            response.isSuccess = unlockResult.isSuccess();
            response.errors = createError(unlockResult);
            
            responseWrapper.add(response);
            
        }
        return responseWrapper;
    
    }

    public static String createError(Approval.UnlockResult unlockResult) {
        String error = '';
        for(Database.Error err : unlockResult.getErrors()) {
            error = error + (' The following error has occurred.');                   
            error = error + (' ' + err.getStatusCode() + ': ' + err.getMessage());
        }
        return error;

    }

    public class InvocableErrorException extends Exception{}

    public class Request {

      @InvocableVariable
      public String recordId;
      
    }
    
    public class Response {
     
       @invocableVariable
        public Boolean isSuccess; 
        
        @invocableVariable
        public String errors;
    }
    public class InvocableActionException extends Exception {}

}