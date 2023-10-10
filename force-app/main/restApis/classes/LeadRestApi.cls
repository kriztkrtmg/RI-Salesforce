@RestResource(UrlMapping='/v1/lead')
global with sharing class LeadRestApi {

    @HttpPost
    global static void createAccount() {
        Logger.info('Create account requested: ' + RestContext.request.requestBody.toString()); 
        IncomingInboundLeadRequest requestWrapper = (IncomingInboundLeadRequest) JSON.deserialize(
            RestContext.request.requestBody.toString(),
            IncomingInboundLeadRequest.class
        );

        try {
            Account account = requestWrapper.createAccount();
           	
            SuccessResponse resp = new SuccessResponse(ResponseCode.CREATED);
            resp.setMessage('Account Created');
            resp.setData(new Map<String, Id>{'leadId' => account.Id});
            ApiResponseHelper.setResponse(resp);
        } catch( Exception e ) {
            Logger.error(e.getMessage(), e);
            Logger.saveLog();
            ErrorResponse resp = new ErrorResponse(e);
            resp.setMessage('Log__c.TransactionId__c: ' + Logger.getTransactionId());
            ApiResponseHelper.setResponse(resp);
        }
        Logger.saveLog(); 
    }

}