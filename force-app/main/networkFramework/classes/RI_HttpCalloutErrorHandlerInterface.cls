public interface RI_HttpCalloutErrorHandlerInterface {

    RI_HttpCalloutErrorWrapper processError(HttpResponse response, RI_HttpCalloutUtilityParams params);
}