@RestResource(UrlMapping='/v1/send/otp')
global with sharing class RI_OTPRestApi {

    @HttpPost
    global static void sendOtpEmail() {
        Logger.info('Otp Request: ' + RestContext.request.requestBody.toString()); 
        RI_OTPRequest requestWrapper = (RI_OTPRequest) JSON.deserialize(
            RestContext.request.requestBody.toString(),
            RI_OTPRequest.class
        );

        try {
            requestWrapper.sendOtpEmail();

            RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.OK);
            resp.setMessage('OTP Sent');
            RI_ApiResponseHelper.setResponse(resp);
        } catch( Exception e ) {
            Logger.error(e.getMessage(), e);
            Logger.saveLog();
            RI_ErrorResponse resp = new RI_ErrorResponse(e);
            resp.setMessage(e.getMessage());
            RI_ApiResponseHelper.setResponse(resp);
        }
        Logger.saveLog(); 
    }
}