/**
 * @description       : This class is used to handle the RI_EnigmaOutBoundApi.
 * @author            : Tridev Rai
 * @group             : Enigma
 * @last modified on  : 07-09-2025
 **/
@RestResource(urlMapping='/api/v1/enigma/credentials/*')
global with sharing class RI_EnigmaOutBoundApi {

    global static final RI_EnigmaService ENIGMA_SERVICE = new RI_EnigmaServiceImpl();

    /**
     * @description Returns list of encrypted agent specific credentials.
     * @post params see RI_EnigmaRequestPayload.cls
     */
    @HttpPost
    global static void getAgentCredentials() {

        RestRequest request = RestContext.request;
        RestResponse response = RestContext.response;

        String payload = request.requestBody.toString();
        RI_EnigmaRequestPayload requestWrapper;
        try {
            requestWrapper = (RI_EnigmaRequestPayload) JSON.deserialize(payload, RI_EnigmaRequestPayload.class);
            //convert lob code to policy type
            requestWrapper.policyTypes = convertLOBCodeToPolicyType(requestWrapper.policyTypes);
        } catch (Exception e) {
            response.statusCode = 400;
            response.responseBody = Blob.valueOf(e.getMessage());
            return;
        }

        try {
            RI_EnigmaResponsePayload responseWrapper = ENIGMA_SERVICE.getThirdPartyCredentials(requestWrapper);
            response.statusCode = 200;
            response.responseBody = Blob.valueOf(JSON.serialize(responseWrapper));
        } catch (Exception e) {
            response.statusCode = 500;
            response.responseBody = Blob.valueOf(e.getMessage());
            return;
        }
    }
    /**
     * @description Converts a list of lob codes to a list of policy types.
     * @param lobCodes List of lob codes to convert.
     * @return List<String> List of policy types.
     */
    global static List<String> convertLOBCodeToPolicyType(List<String> lobCodes) {
        List<String> policyTypes = new List<String>();
        //update policy type to lob code
        for (String lobCode : lobCodes) {
            policyTypes.add(RI_RNQ_Config.LOB_POLICY_TYPE_MAPPING.get(lobCode));
        }
        return policyTypes;
    }
}