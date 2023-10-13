public with sharing class RI_LOBCarrierService {
    public static final String LOB_CODE_HOME = 'HOME';
    public static final String LOB_CODE_AUTO = 'AUTO';
    public static final String STATE_PARAMS = '?stateOrProvinceCode=';
    public static final String BASE_URL = '/phoenix/api/v2/line-of-business/{0}/carriers';
    public static final String BASE_URL_ALL_CARRIERS = '/phoenix/api/v2/line-of-business/carriers';
    public static final String BASE_URL_TOGGLE_CARRIERS = '/phoenix/api/v2/admin/line-of-business/{0}/carriers/{1}?enable={2}';
    public static final String BASE_URL_UPDATE_JURISDICTION = '/phoenix/api/v2/admin/line-of-business/{0}/carriers/{1}/update-jurisdiction';
    static Renegade_Org_Settings__c settings = Renegade_Org_Settings__c.getOrgDefaults();

    public static final Set<String> LOB_CODES = new Set<String> {
        LOB_CODE_AUTO,
        LOB_CODE_HOME
    };

    public static Map<String, RI_LOBCarrier> getLOBCarriersByCarrierCode(String lineOfBusinessCode) {
        Map<String, RI_LOBCarrier> lobCarriersByCarrierCodes = new Map<String, RI_LOBCarrier>();
        List<RI_LOBCarrier> responseCarriers = getLOBCarriers(lineOfBusinessCode, null);

        for (RI_LOBCarrier lobCarrier : responseCarriers) {
            lobCarriersByCarrierCodes.put(lobCarrier.carrierCode, lobCarrier);
        }

        return lobCarriersByCarrierCodes;
    }

    public static List<RI_LOBCarrier> getLOBCarriers(String lineOfBusinessCode, String state) {
        if (!LOB_CODES.contains(lineOfBusinessCode)) {
            throw new LOBCarrierServiceException('LOB Code not found');
        }

        String carriersEndpoint = settings.Renegade_Base_URL__c + String.format(BASE_URL, new List<Object>{lineOfBusinessCode});
        if(String.isNotBlank(state)){
            carriersEndpoint += STATE_PARAMS + state;
        }

        String response = performGetRequest(carriersEndpoint);
        List<RI_LOBCarrier> responseCarriers = (List<RI_LOBCarrier>) JSON.deserialize(
            response,
            List<RI_LOBCarrier>.class
        );
        return responseCarriers;
    }

    public static List<RI_LOBCarrier> getCarriersByStateAndlobType(String state, String lobType){
        return getLOBCarriers(lobType,state);
    }

    public static List<RI_LOBCarrier> getAllCarriers(){

        String allCarrierEndpoint = settings.Renegade_Base_URL__c + BASE_URL_ALL_CARRIERS;
        String response = performGetRequest(allCarrierEndpoint);
         List<RI_LOBCarrier> responseCarriers = (List<RI_LOBCarrier>) JSON.deserialize(
            response,
            List<RI_LOBCarrier>.class
        );
        return responseCarriers;
    }
    static String getToken(){
        return 'Bearer ' + RI_ RenegadeAuthCalloutService.getTokenForLabel(System.Label.Renegade_Cache_Name);
    }

    public static String toggleCarrier(Boolean enable, String carrierCode, String lineOfBusiness){
        if(!LOB_CODES.contains(lineOfBusiness)) {
            throw new LOBCarrierServiceException('LOB Code not found');
        }

        String carrierEndpoint = settings.Renegade_Base_URL__c + String.format(BASE_URL_TOGGLE_CARRIERS, new List<Object>{lineOfBusiness,carrierCode,enable});
        return performPatchRequest(carrierEndpoint);
    }


    public static String updateJurisdiction(String lineOfBusiness,String carrierCode,List<RI_LOBJurisdiction> jurisdictions){
        if(!LOB_CODES.contains(lineOfBusiness)) {
            throw new LOBCarrierServiceException('LOB Code not found');
        }
        String carrierEndpoint = settings.Renegade_Base_URL__c + String.format(BASE_URL_UPDATE_JURISDICTION,new List<Object>{lineOfBusiness,carrierCode});
        return performPutRequest(carrierEndpoint,JSON.serialize(jurisdictions));

    }

    private static String performGetRequest(String carriersEndpoint){
        RI_HttpCalloutUtilityParams params = new RI_HttpCalloutUtilityParams();
        params.setUrlOrNamedCredential(carriersEndpoint);
        params.setHeaderMap(new Map<String, Object>{
            'Content-Type' => 'application/json',
            'Accept' => '*/*',
            'Authorization' => getToken()
        });
        params.setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE);

        String response = (String) RI_HttpCalloutUtility.doGet(params);
        return response;
    }

    private static String performPatchRequest(String carrierEndpoint){
        RI_HttpCalloutUtilityParams params = new RI_HttpCalloutUtilityParams();
        params.setUrlOrNamedCredential(carrierEndpoint);
        params.setHeaderMap(new Map<String, Object>{
            'Content-Type' => 'application/json',
            'Accept' => '*/*',
            'Authorization' => getToken()
        });
        params.setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE);
        params.setPayload('{}');

        String response = (String) RI_HttpCalloutUtility.doPatch(params);
        return response;
    }

    private static String performPutRequest(String carrierEndpoint, String payload) {
        RI_HttpCalloutUtilityParams params = new RI_HttpCalloutUtilityParams();
        params.setUrlOrNamedCredential(carrierEndpoint);
        params.setHeaderMap(new Map<String, Object>{
            'Content-Type' => 'application/json',
            'Accept' => '*/*',
            'Authorization' => getToken()
        });
        params.setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE);
        params.setPayload(payload);
        String response = (String) RI_HttpCalloutUtility.doPut(params);
        return response;
        
    }

    public class LOBCarrierServiceException extends Exception {}
}