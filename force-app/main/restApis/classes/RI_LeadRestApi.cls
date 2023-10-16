@RestResource(UrlMapping='/v1/lead')
global with sharing class RI_LeadRestApi {

    @HttpPost
    global static void createAccount() {
        Logger.info('Create account requested: ' + RestContext.request.requestBody.toString()); 
        RI_IncomingInboundLeadRequest requestWrapper = (RI_IncomingInboundLeadRequest) JSON.deserialize(
            RestContext.request.requestBody.toString(),
            RI_IncomingInboundLeadRequest.class
        );

        try {
            Account account = requestWrapper.createAccount();
           	
            RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.CREATED);
            resp.setMessage('Account Created');
            resp.setData(new Map<String, Id>{'leadId' => account.Id});
            RI_ApiResponseHelper.setResponse(resp);
        } catch( Exception e ) {
            Logger.error(e.getMessage(), e);
            Logger.saveLog();
            RI_ErrorResponse resp = new RI_ErrorResponse(e);
            resp.setMessage('Log__c.TransactionId__c: ' + Logger.getTransactionId());
            RI_ApiResponseHelper.setResponse(resp);
        }
        Logger.saveLog(); 
    }
    
    @HttpPut
    global static void updateAccount() {
        Logger.info('Update account requested: ' + RestContext.request.requestBody.toString()); 
        RI_IncomingInboundLeadRequest requestWrapper = (RI_IncomingInboundLeadRequest) JSON.deserialize(
            RestContext.request.requestBody.toString(),
            RI_IncomingInboundLeadRequest.class
        );

        try {
            Account account = requestWrapper.updateAccount();
           	
            RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.OK);
            resp.setMessage('Account Updated');
            resp.setData(new Map<String, Id>{'leadId' => account.Id});
            RI_ApiResponseHelper.setResponse(resp);
        } catch( Exception e ) {
            Logger.error(e.getMessage(), e);
            Logger.saveLog();
            RI_ErrorResponse resp = new RI_ErrorResponse(e);
            resp.setMessage('Log__c.TransactionId__c: ' + Logger.getTransactionId());
            RI_ApiResponseHelper.setResponse(resp);
        }
        Logger.saveLog(); 
    }
    
    @HttpPatch
    global static void patchAccount() {
        Logger.info('Patch update account requested: ' + RestContext.request.requestBody.toString()); 
        RI_IncomingInboundLeadRequest requestWrapper = (RI_IncomingInboundLeadRequest) JSON.deserialize(
            RestContext.request.requestBody.toString(),
            RI_IncomingInboundLeadRequest.class
        );

        try {
            Account account = requestWrapper.updateAccount();
           	
            RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.OK);
            resp.setMessage('Account Updated');
            resp.setData(new Map<String, Id>{'leadId' => account.Id});
            RI_ApiResponseHelper.setResponse(resp);
        } catch( Exception e ) {
            Logger.error(e.getMessage(), e);
            Logger.saveLog();
            RI_ErrorResponse resp = new RI_ErrorResponse(e);
            resp.setMessage('Log__c.TransactionId__c: ' + Logger.getTransactionId());
            RI_ApiResponseHelper.setResponse(resp);
        }
        Logger.saveLog(); 
    }

}