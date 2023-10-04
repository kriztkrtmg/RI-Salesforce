public class HttpCalloutUtility {

    private static final String DELETE_STRING = 'DELETE';

    public static Object doGet(HttpCalloutUtilityParams params){
        //Logger.info(params.toString());
        HttpRequest request = HttpCalloutUtilityHelper.createRequest(params, HttpCalloutUtilityHelper.GET);
        return HttpCalloutUtilityHelper.sendRequest(request, params);
    }

    public static Object doGet(String namedOrUrlCredential, String path, String queryString){
        HttpCalloutUtilityParams params = new HttpCalloutUtilityParams()
            .setUrlOrNamedCredential(namedOrUrlCredential)
            .setPath(path)
            .setQueryString(queryString)
            .setHttpBodyTypeEnum(HttpBodyTypeEnum.STRING_TYPE);
        return doGet(params);
    }

    public static Object doPost(HttpCalloutUtilityParams params){
        //Logger.info(params.toString());
        HttpRequest request = HttpCalloutUtilityHelper.createRequest(params, HttpCalloutUtilityHelper.POST);
        return HttpCalloutUtilityHelper.sendRequest(request, params);
    }

    public static Object doPut(HttpCalloutUtilityParams params){
        //Logger.info(params.toString());
        HttpRequest request = HttpCalloutUtilityHelper.createRequest(params, HttpCalloutUtilityHelper.PUT);
        return HttpCalloutUtilityHelper.sendRequest(request, params);
    }

    public static Object doPatch(HttpCalloutUtilityParams params){
        //Logger.info(params.toString());
        HttpRequest request = HttpCalloutUtilityHelper.createRequest(params, HttpCalloutUtilityHelper.PATCH);
        return HttpCalloutUtilityHelper.sendRequest(request, params);
    }

    public static Object doDelete(HttpCalloutUtilityParams params){
        //Logger.info(params.toString());
        HttpRequest request = HttpCalloutUtilityHelper.createRequest(params, DELETE_STRING);
        return HttpCalloutUtilityHelper.sendRequest(request, params);
    }
}