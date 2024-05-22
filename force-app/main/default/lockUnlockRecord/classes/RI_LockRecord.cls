public without sharing class RI_LockRecord {
    
    @InvocableMethod
    public static List<Response> lock(List<Request> requests) {
        List<Response> responseWrapper= new List<Response>();
        
        for (Request i:  requests) {
            String recordId = i.recordId;
            
            Approval.LockResult lockResult = Approval.lock(recordId);
            
            Response response = new Response();
            
            response.isSuccess = lockResult.isSuccess();
            response.errors = createError(lockResult);
            
            responseWrapper.add(response);
            
        }
        return responseWrapper;
    
    }

    public static String createError(Approval.LockResult lockResult) {
        String error = '';
        for(Database.Error err : lockResult.getErrors()) {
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