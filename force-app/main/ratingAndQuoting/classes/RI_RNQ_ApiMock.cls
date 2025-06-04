/**
 * @description Mock class for the RI_RNQ_Api class.
 * @author Christopher Thokar
 * @last modified on 06-04-2025
 */
@IsTest
public class RI_RNQ_ApiMock {
    
    public static String carrierResponseMock = '[' +
        '{"carrierName":"Safeco","carrierCode":"SAFECO","jurisdictions":[' +
        '{"stateOrProvinceName":"Georgia","stateOrProvinceCode":"GA","integrationType":"EZLYNX","links":[]}]},' +
        '{"carrierName":"Travelers","carrierCode":"TRAVELERS","jurisdictions":[' +
        '{"stateOrProvinceName":"Georgia","stateOrProvinceCode":"GA","integrationType":"EZLYNX","links":[]}]}' +
        ']';
    
    public class CarrierHttpMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody(carrierResponseMock);
            res.setStatusCode(200);
            return res;
        }
    }

}