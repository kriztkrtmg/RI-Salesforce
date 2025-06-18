/**
 * @description Mock test class for QuoteRush API callouts
 *
 * This class provides mock HTTP responses for testing QuoteRush API integrations.
 * It contains various mock implementations to simulate different API response scenarios
 * including successful responses, invalid responses, and error conditions.
 */
@IsTest
public class RI_QuoteRushApiMock_TEST {
    // Mock response strings for different test scenarios

    /** @description Successful lead creation response from QuoteRush API */
    public static String createLeadResponseMock = 'Success - Lead #99999 for Test Account added to QuoteRUSH.';

    /** @description Invalid lead creation response from QuoteRush API */
    public static String createLeadResponseMockInvalid = 'Invalid - Lead abcde for Test Account.';

    /** @description Invalid status response for testing error handling */
    public static String responseMockInvalidStatus = 'Invalid response mock status';

    /**
     * @description Mock JSON response containing lead information details
     * Used for testing the retrieval of lead information from QuoteRush API
     */
    public static String leadInfoResponseMock =
        '{' +
        '"AutoPolicy": {' +
        '"AAAMember": "2",' +
        '"BodilyInjury": "10/20",' +
        '"CombatTheft": false,' +
        '"CurrentAnnualPremium": "1000",' +
        '"CurrentCarrier": "American Family",' +
        '"CurrentExpirationDate": "05/30/2025",' +
        '"CurrentPolicyID": null,' +
        '"CurrentPolicyTerm": "6 Month"' +
        '},' +
        '"Client": {' +
        '"Address": "14174 Islamorada Drive",' +
        '"DateOfBirth": "05/29/1995",' +
        '"EducationLevel": "Bachelors Degree",' +
        '"EmailAddress": "testRenQuoteRushTest001@test.com",' +
        '"EntityType": "Individual",' +
        '"Gender": "Male",' +
        '"Industry": "Information Technology",' +
        '"MaritalStatus": "Married",' +
        '"NameFirst": "FirstNameTest",' +
        '"NameLast": "LastNameTest",' +
        '"Occupation": "Engineer-Software",' +
        '"PhoneCell": "+16111111111",' +
        '"PhoneNumber": "6222222222",' +
        '"PhoneNumberAlt": ""' +
        '},' +
        '"HO": {' +
        '"AnyLapses": "No",' +
        '"BCEG": "01",' +
        '"BillTo": "Insured Full Pay",' +
        '"BuildingCode": "A",' +
        '"BurglarAlarm": "Local Burglar Alarm",' +
        '"BusinessOnPremises": "",' +
        '"Construction": "Brick Veneer",' +
        '"ConstructionType": "Frame",' +
        '"CoverageA": "200000",' +
        '"CoverageB": "20000",' +
        '"CoverageBPercent": "10%",' +
        '"CoverageC": "60000",' +
        '"CoverageCPercent": "30%",' +
        '"CoverageD": "10000",' +
        '"CoverageDPercent": "5%",' +
        '"CoverageE": "100000",' +
        '"CoverageF": "5000",' +
        '"ElectricalType": "Circuit Breakers",' +
        '"EquipmentBreakdown": true,' +
        '"Families": "3",' +
        '"FireAlarm": "Local Fire Alarm",' +
        '"FireHydrant": "More than 1000 Feet",' +
        '"FireStation": "More than 5 Miles",' +
        '"FloodZone": "A1",' +
        '"FoundationType": "Slab",' +
        '"FrameConstruction": "",' +
        '"FullBathCount": "2",' +
        '"GatedCommunity": "No",' +
        '"HalfBathCount": "-1",' +
        '"HotTub": true,' +
        '"HurricaneDeductible": "1%",' +
        '"MasonryConstruction": "",' +
        '"MilesToCoast": "45",' +
        '"PlumbingType": "PVC",' +
        '"PolicyEffectiveDate": "11/11/2025",' +
        '"Pool": "Inground - 300 - 600 sq. ft.",' +
        '"PoolDivingboardSlide": true,' +
        '"PoolFence": true,' +
        '"PrimaryHeatSource": "None",' +
        '"ProtectionClass": "1",' +
        '"PurchaseDate": "11/11/2020",' +
        '"PurchasePrice": "250000",' +
        '"RoofMaterial": "Flat Tile",' +
        '"RoofShape": "Flat",' +
        '"Sprinklers": "Full",' +
        '"SquareFeet": "2345",' +
        '"Stories": "5",' +
        '"StructureType": "Single Family",' +
        '"Terrain": "Exposure B",' +
        '"UnderConstruction": true,' +
        '"UnderRenovation": true,' +
        '"UnitsInBuilding": "0",' +
        '"UnitsInFirewall": "2",' +
        '"UpdateElectricalYear": "2022",' +
        '"UpdateHeatingYear": "-1",' +
        '"UpdatePlumbingYear": "2022",' +
        '"UpdateRoofType": "Full",' +
        '"UpdateRoofYear": "2020",' +
        '"UsageType": "Primary",' +
        '"WindHailDeductible": "$500",' +
        '"WithinCityLimits": false,' +
        '"WoodBurningStove": false,' +
        '"YearBuilt": "2015",' +
        '"underwriting": {' +
        '"Deadbolts": true,' +
        '"DogWithBiteHistory": false,' +
        '"FireExtinguisher": true,' +
        '"Trampoline": false' +
        '}' +
        '},' +
        '"PropertyQuotes": [' +
        '{' +
        '"Premium": 2022.44,' +
        '"SiteName": "Travelers"' +
        '},' +
        '{' +
        '"Premium": 0,' +
        '"SiteName": "Encompass"' +
        '},' +
        '{' +
        '"Premium": 1500,' +
        '"SiteName": "Safeco"' +
        '}' +
        ']' +
        '}';

    /**
     * @description Mock HTTP response for successful lead creation in QuoteRush
     *
     * This mock simulates a successful API call to create a lead in QuoteRush,
     * returning HTTP 200 status with a success message containing the lead ID.
     */
    public class CreateLeadHttpMock implements HttpCalloutMock {
        /**
         * @description Responds with a successful lead creation mock response
         * @param req The HTTP request (not used in this mock)
         * @return HTTPResponse Mock response with success message and 200 status
         */
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'text/html; charset=utf-8');
            res.setBody(createLeadResponseMock);
            res.setStatusCode(200);
            return res;
        }
    }

    /**
     * @description Mock HTTP response for invalid lead creation attempt in QuoteRush
     *
     * This mock simulates an API call that returns a successful HTTP status
     * but with an invalid/error message in the response body.
     */
    public class CreateLeadHttpMockInvalid implements HttpCalloutMock {
        /**
         * @description Responds with an invalid lead creation mock response
         * @param req The HTTP request (not used in this mock)
         * @return HTTPResponse Mock response with invalid message and 200 status
         */
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'text/html; charset=utf-8');
            res.setBody(createLeadResponseMockInvalid);
            res.setStatusCode(200);
            return res;
        }
    }

    /**
     * @description Mock HTTP response for API error scenarios
     *
     * This mock simulates an API call that fails with an HTTP error status,
     * useful for testing error handling in the application.
     */
    public class CreateLeadHttpMockInvalidStatus implements HttpCalloutMock {
        /**
         * @description Responds with an error status mock response
         * @param req The HTTP request (not used in this mock)
         * @return HTTPResponse Mock response with error message and 404 status
         */
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'text/html; charset=utf-8');
            res.setBody(responseMockInvalidStatus);
            res.setStatusCode(404);
            return res;
        }
    }

    /**
     * @description Mock HTTP response for retrieving lead information from QuoteRush
     *
     * This mock simulates a successful API call to retrieve detailed lead information
     * including auto policy, client details, and home owner information.
     */
    public class GetLeadInfoHttpMock implements HttpCalloutMock {
        /**
         * @description Responds with lead information mock response
         * @param req The HTTP request (not used in this mock)
         * @return HTTPResponse Mock response with JSON lead data and 200 status
         */
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setHeader('Content-Type', 'application/json');
            res.setBody(leadInfoResponseMock);
            return res;
        }
    }
}
