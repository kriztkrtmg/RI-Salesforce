/** @description RI_LeadRestApi class */
@RestResource(UrlMapping='/v1/lead')
global with sharing class RI_LeadRestApi {
    /** @description create Account */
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
            Map<String, Object> data = new Map<String, Object>{ 'leadId' => account.Id };
            if (
                requestWrapper.factTransactionOpportunityIds != null &&
                !requestWrapper.factTransactionOpportunityIds.isEmpty()
            ) {
                data.put('factTransactionOpportunityIds', requestWrapper.factTransactionOpportunityIds);
            }
            resp.setData(data);
            RI_ApiResponseHelper.setResponse(resp);
        } catch (Exception e) {
            Logger.error(e.getMessage(), e);
            Logger.saveLog();
            RI_ErrorResponse resp = new RI_ErrorResponse(e);
            resp.setMessage('Log__c.TransactionId__c: ' + Logger.getTransactionId());
            RI_ApiResponseHelper.setResponse(resp);
        }
        Logger.saveLog();
    }

    /** @description update Lead */
    @HttpPut
    global static void updateLead() {
        Logger.info('Update lead requested: ' + RestContext.request.requestBody.toString());
        RI_IncomingInboundLeadRequest requestWrapper = (RI_IncomingInboundLeadRequest) JSON.deserialize(
            RestContext.request.requestBody.toString(),
            RI_IncomingInboundLeadRequest.class
        );

        try {
            Account account = requestWrapper.updateLead();

            RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.OK);
            resp.setMessage('Account Updated');
            Map<String, Object> data = new Map<String, Object>{ 'leadId' => account.Id };
            if (
                requestWrapper.factTransactionOpportunityIds != null &&
                !requestWrapper.factTransactionOpportunityIds.isEmpty()
            ) {
                data.put('factTransactionOpportunityIds', requestWrapper.factTransactionOpportunityIds);
            }
            resp.setData(data);
            RI_ApiResponseHelper.setResponse(resp);
        } catch (Exception e) {
            Logger.error(e.getMessage(), e);
            Logger.saveLog();
            RI_ErrorResponse resp = new RI_ErrorResponse(e);
            resp.setMessage('Log__c.TransactionId__c: ' + Logger.getTransactionId());
            RI_ApiResponseHelper.setResponse(resp);
        }
        Logger.saveLog();
    }

    /** @description patch Account */
    @HttpPatch
    global static void patchAccount() {
        Logger.info('Patch update account requested: ' + RestContext.request.requestBody.toString());
        RI_IncomingInboundLeadRequest requestWrapper = (RI_IncomingInboundLeadRequest) JSON.deserialize(
            RestContext.request.requestBody.toString(),
            RI_IncomingInboundLeadRequest.class
        );

        try {
            Account account = requestWrapper.patchAccount();

            RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.OK);
            resp.setMessage('Account Updated');
            Map<String, Object> data = new Map<String, Object>{ 'leadId' => account.Id };
            if (
                requestWrapper.factTransactionOpportunityIds != null &&
                !requestWrapper.factTransactionOpportunityIds.isEmpty()
            ) {
                data.put('factTransactionOpportunityIds', requestWrapper.factTransactionOpportunityIds);
            }
            resp.setData(data);
            RI_ApiResponseHelper.setResponse(resp);
        } catch (Exception e) {
            Logger.error(e.getMessage(), e);
            Logger.saveLog();
            RI_ErrorResponse resp = new RI_ErrorResponse(e);
            resp.setMessage('Log__c.TransactionId__c: ' + Logger.getTransactionId());
            RI_ApiResponseHelper.setResponse(resp);
        }
        Logger.saveLog();
    }
}
