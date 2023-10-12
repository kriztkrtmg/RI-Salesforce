public  class RI_HttpCalloutGenericMockImpl implements HttpCalloutMock{

    public static final String JSON_RESPOMSE = '{ "dba_name" : "test", "phone" : "123456890", "duns_number" : "123" }';

    public HttpResponse respond(HttpRequest request) {
        HttpResponse response = new HttpResponse();
        response.setStatusCode(200);
        response.setBody(JSON_RESPOMSE);
        return response;
    }

}