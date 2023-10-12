@RESTResource(urlMapping='/document/request')
global with sharing class RI_CompleteDocumentRequestAPI {
    @httpPut
    global static void doPut(){
        try {
            Logger.info('updateDocumentRequest Request: ' + RestContext.request.requestBody.toString());
            RI_IncomingDocumentRequest requestBody = (RI_IncomingDocumentRequest) JSON.deserialize(RestContext.request.requestBody.toString(),RI_IncomingDocumentRequest.class);
            if(String.isNotBlank(requestBody.documentRequestId) && String.isNotBlank(requestBody.status)){
                Id recordId = (Id)requestBody.documentRequestId;
                SObject sObj = recordId.getSobjectType().newSObject(recordId);
                if(requestBody.status.equalsIgnoreCase('COMPLETED')){
                    sObj.put('Status__c', 'Completed');
                }
                else if(requestBody.status.equalsIgnoreCase('ERROR') && String.isNotBlank(requestBody.Errors)){
                    sObj.put('Status__c', 'Error');
                    sObj.put('Errors__c', requestBody.Errors);
                }
                update sObj;
                RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.OK);
                resp.setMessage('Document Request Updated');
                resp.setData(new Map<String, Id>{'documentRequestId' => sObj.Id});
                RI_ApiResponseHelper.setResponse(resp);                                                    
            }
            Logger.saveLog(); 
        } 
        catch (Exception ex) {
            Logger.error(ex.getMessage(), ex);
            Logger.saveLog();
            RI_ErrorResponse resp = new RI_ErrorResponse(ex);
            resp.setMessage('Log__c.TransactionId__c: ' + Logger.getTransactionId());
            RI_ApiResponseHelper.setResponse(resp);
        }
    }
}