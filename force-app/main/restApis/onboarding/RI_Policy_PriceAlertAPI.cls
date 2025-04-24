@RestResource(urlMapping='/insured/price-alert/*')
global with sharing class RI_Policy_PriceAlertAPI {
    @httpGet
    global static void doGet() {
        try {
            String requestUri = RestContext.request.requestURI;
            String accountId = requestUri.substringAfter('/insured/price-alert/').trim();
            
            if (String.isEmpty(accountId)) {
                RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.BAD_REQUEST);
                resp.setMessage('Account ID is required');
                RI_ApiResponseHelper.setResponse(resp);
                return;
            }

            List<RI_Policy_PriceAlertPayload> policies = RI_Policy_PriceAlertService.getAllPriceAlertPolicies(accountId);
            
            RI_SuccessResponse successResponse = new RI_SuccessResponse(RI_ResponseCode.OK);
            successResponse.setData(policies);
            RI_ApiResponseHelper.setResponse(successResponse);
        } catch (Exception e) {
            RI_ApiResponseHelper.setResponse(
                new RI_ErrorResponse(
                    RI_ResponseCode.SERVER_ERROR,
                    new List<RI_ApiError>{ new RI_ApiError(e) }
                )
            );
        }
    }

    @httpPatch
    global static void doPatch() {
        try {
            RI_Policy_PriceAlertPayload requestBody = (RI_Policy_PriceAlertPayload) JSON.deserialize(
                RestContext.request.requestBody.toString(),
                RI_Policy_PriceAlertPayload.class
            );
            
            RI_Policy_PriceAlertService.updatePriceAlertPolicy(requestBody);
            RI_SuccessResponse successResponse = new RI_SuccessResponse(RI_ResponseCode.OK);
            successResponse.setData(requestBody);

            RI_ApiResponseHelper.setResponse(successResponse);                
        } catch (Exception e) {
            RI_ApiResponseHelper.setResponse(
                new RI_ErrorResponse(
                    RI_ResponseCode.SERVER_ERROR,
                    new List<RI_ApiError>{ new RI_ApiError(e) }
                )
            );
        }   
    }
}