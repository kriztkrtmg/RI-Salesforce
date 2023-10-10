public class RI_HttpCalloutUtility {

    private static final String DELETE_STRING = 'DELETE';

    public static Object doGet(RI_HttpCalloutUtilityParams params){
        //Logger.info(params.toString());
        HttpRequest request = RI_HttpCalloutUtilityHelper.createRequest(params, RI_HttpCalloutUtilityHelper.GET);
        return RI_HttpCalloutUtilityHelper.sendRequest(request, params);
    }

    public static Object doGet(String namedOrUrlCredential, String path, String queryString){
        RI_HttpCalloutUtilityParams params = new RI_HttpCalloutUtilityParams()
            .setUrlOrNamedCredential(namedOrUrlCredential)
            .setPath(path)
            .setQueryString(queryString)
            .setHttpBodyTypeEnum(RI_HttpBodyTypeEnum.STRING_TYPE);
        return doGet(params);
    }

    public static Object doPost(RI_HttpCalloutUtilityParams params){
        //Logger.info(params.toString());
        HttpRequest request = RI_HttpCalloutUtilityHelper.createRequest(params, RI_HttpCalloutUtilityHelper.POST);
        return RI_HttpCalloutUtilityHelper.sendRequest(request, params);
    }

    public static Object doPut(RI_HttpCalloutUtilityParams params){
        //Logger.info(params.toString());
        HttpRequest request = RI_HttpCalloutUtilityHelper.createRequest(params, RI_HttpCalloutUtilityHelper.PUT);
        return RI_HttpCalloutUtilityHelper.sendRequest(request, params);
    }

    public static Object doPatch(RI_HttpCalloutUtilityParams params){
        //Logger.info(params.toString());
        HttpRequest request = RI_HttpCalloutUtilityHelper.createRequest(params, RI_HttpCalloutUtilityHelper.PATCH);
        return RI_HttpCalloutUtilityHelper.sendRequest(request, params);
    }

    public static Object doDelete(RI_HttpCalloutUtilityParams params){
        //Logger.info(params.toString());
        HttpRequest request = RI_HttpCalloutUtilityHelper.createRequest(params, DELETE_STRING);
        return RI_HttpCalloutUtilityHelper.sendRequest(request, params);
    }
}