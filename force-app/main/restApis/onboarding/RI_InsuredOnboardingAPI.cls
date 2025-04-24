@RestResource(urlMapping='/insured/onboarding/*')
global with sharing class RI_InsuredOnboardingAPI {

    @httpPatch
    global static void doPatch() {
        try {
            RI_InsuredOnboardingPayload requestBody = (RI_InsuredOnboardingPayload) JSON.deserialize(
                RestContext.request.requestBody.toString(),
                RI_InsuredOnboardingPayload.class
            );
            
            RI_InsuredOnboardingService.processRequest(requestBody);
            
            RI_InsuredOnboardingService.logRequest(requestBody);
            RI_SuccessResponse successResponse = new RI_SuccessResponse(
                RI_ResponseCode.OK
            );
            successResponse.setData(requestBody);
            RI_ApiResponseHelper.setResponse(successResponse);

        } catch (Exception ex) {
            RI_ApiResponseHelper.setResponse(
                new RI_ErrorResponse(
                    RI_ResponseCode.BAD_REQUEST,
                    new List<RI_ApiError>{ new RI_ApiError(ex) }
                )
            );
        }
    }
}