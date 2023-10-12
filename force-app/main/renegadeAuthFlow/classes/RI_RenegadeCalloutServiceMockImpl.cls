public class RI_RenegadeCalloutServiceMockImpl implements HttpCalloutMock{
    private List<HttpResponse> responses;

    public RI_RenegadeCalloutServiceMockImpl(String responseBody, Integer statuscode){
        responses = new List<HttpResponse>();
        HttpResponse res = new HttpResponse();
        res.setStatusCode(statusCode);
        res.setBody(responseBody);
        addResponse(res);
    }
    public RI_RenegadeCalloutServiceMockImpl(HttpResponse res){
        responses = new List<HttpResponse>();
        addResponse(res);
    }
    public void addResponse(String responseBody, Integer statuscode){
        HttpResponse res = new HttpResponse();
        res.setStatusCode(statusCode);
        res.setBody(responseBody);
        addResponse(res);
    }

    public void addResponse(HttpResponse res){
        responses.add(res);
    }

    public HttpResponse respond(HttpRequest request){
        if(!responses.isEmpty()){
           return responses.remove(0);
        }
        return new HttpResponse();
    }
}