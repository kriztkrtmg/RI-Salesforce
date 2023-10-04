public interface HttpCalloutErrorHandlerInterface {

    HttpCalloutErrorWrapper processError(HttpResponse response, HttpCalloutUtilityParams params);
}