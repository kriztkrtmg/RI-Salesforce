/**
 * @description RI_Account_Lookup_Service_TEST
 * @author Sushant Babu Luitel
 * @date 2025-08-25
 */
@IsTest
private class RI_Account_Lookup_Service_TEST {
    /**
     * @description setup test data
     */
    @TestSetup
    static void setupTestData() {
        Renegade_Lookup__c config = new Renegade_Lookup__c(
            Name = 'Test',
            Base_Url__c = 'https://api.example.com/lookup',
            Client_Id__c = 'testClientId',
            Client_Secret__c = 'testSecret'
        );
        insert config;

        // Create Account
        Account acct = RI_TestUtility.createAccount('Alia Gabriel');
        acct.VRNA__First_Name__c = 'Alia';
        acct.VRNA__Last_Name__c = 'Gabriel';
        acct.VRNA__Birthdate__c = Date.newInstance(1996, 10, 19);
        acct.ShippingStreet = '620 Navigation Blvd';
        acct.ShippingCity = 'New Castle';
        acct.ShippingStateCode = 'DE';
        acct.ShippingPostalCode = '19720';
        insert acct;

        VRNA__Policy__c policyAuto = RI_TestUtility.createPolicy(acct.Id, null, false);
        policyAuto.VRNA__Policy_Type__c = 'Personal Auto';
        policyAuto.VRNA__Expiration_Date__c = Date.today().addDays(10);
        insert policyAuto;

        VRNA__Policy__c policyHome = RI_TestUtility.createPolicy(acct.Id, null, false);
        policyHome.VRNA__Policy_Type__c = 'Homeowners';
        policyHome.VRNA__Expiration_Date__c = Date.today().addDays(10);
        insert policyHome;
    }

    private class Mock implements HttpCalloutMock {
        /**
         * @description respond
         * @param req
         * @return HttpResponse
         */
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);

            if (req.getEndpoint().contains('lookup/api/v1/fenris/property')) {
                res.setBody(
                    '{"dwellUse":"OWNERPRIMARY","airConditioningType":"","basementType":"","totalArea":1659,"buildingCondition":"","buildingQuality":"C","garageType":"ATTACHED","numberOfGarageSpaces":0,"lotSize":8381,"numberOfFullBaths":2,"numberOfHalfBaths":0,"numberOfBedrooms":3,"numberOfRooms":0,"numberOfStories":"ONESTORY","swimmingPoolType":"","roofShapeType":"","roofMaterialType":"COMPOSITESHINGLE","yearBuilt":"2007","primaryHeatSource":"","heatingFuelType":"","constructionType":"SOLIDBRICK","unitNumber":1,"dwellingOccupancy":"","ownerName":"THE BEST INVESTMENTS LLC","numberOfOtherStructures":0,"exteriorWallMaterialType":"","foundationType":"","constructionStyle":"","assessorParcelNumber":"123456123456123456","estimatedMinimumMarketValue":227506,"estimatedMaximumMarketValue":273418,"landValue":29000,"improvementValue":126794,"assessmentYear":"2020","assessedValue":155794,"assessedMarketValue":155794,"lastSalePrice":109300,"lastSaleDate":"2015-11-04","mortgageLoanToValue":408.5379,"mortgageBalance":917000,"mortgageTotalLienBalance":917000,"mortgageLoanAmount":917000,"mortgageFullName":"BANK OF THE STATE","mortgageLoanType":"Future Advance Clause / Open End Mortgage","mortgageTitleCompany":"NONE AVAILABLE"}'
                );
            } else if (req.getEndpoint().contains('lookup/api/v1/fenris/autoprefill')) {
                res.setBody(
                    '{"primaryDetail":{"gender":"Female","maritalStatus":"Single","memberCode":"Primary Household Member"},"drivers":[{"firstName":"ALIA","middleName":"","lastName":"GABRIEL","dateOfBirth":"1996-10-19","gender":"FEMALE","maritalStatus":"SINGLE","memberCode":"Primary Household Member","verificationDate":"2021-06-09"}],"vehicles":[{"confidence":0,"year":"2014","make":"VW","model":"BEETLE","vin":"3VWJ17AT0EM000000","brandedTitleCode":"","addressType":"Street Address","addressLine1":"620 NAVIGATION BLVD","city":"NEW CASTLE","state":"DE","zipCode":"19720","ownerFirstname":"ALIA","ownerLastname":"GABRIEL","ownerBusinessName":"","ownerBusinessEntityType":"Person","ownershipType":"Owner"}]}'
                );
            }
            return res;
        }
    }

    /**
     * @description test check if account looked up
     * initial state of account is not looked up
     */
    @IsTest
    static void testCheckIfAccountLookedUp() {
        Test.setMock(HttpCalloutMock.class, new Mock());

        Account acct = [SELECT Id FROM Account LIMIT 1];

        Test.startTest();
        Boolean isLookedUp = RI_Account_Lookup_Service.checkIfAccountLookedUp(acct.Id);
        Test.stopTest();

        System.assertEquals(false, isLookedUp, 'Account should not be looked up');
    }

    /**
     * @description test lookup details for account
     */
    @IsTest
    static void testLookupDetailsForAccount() {
        Test.setMock(HttpCalloutMock.class, new Mock());

        Account acct = [SELECT Id FROM Account LIMIT 1];

        Test.startTest();
        Boolean isSuccess = RI_Account_Lookup_Service.lookupDetailsForAccount(acct.Id);
        Test.stopTest();

        System.assertEquals(true, isSuccess, 'Lookup details for account should be successful');
        Boolean isAccountLookedUp = RI_Account_Lookup_Service.checkIfAccountLookedUp(acct.Id);
        Boolean isPropertyLookedUp = RI_Lookup_Service_Helper.checkIfPropertyLookedUp(acct.Id);
        Boolean isAutoLookedUp = RI_Lookup_Service_Helper.checkIfAutoLookedUp(acct.Id);
        System.assertEquals(true, isAccountLookedUp, 'Account should be looked up');
        System.assertEquals(true, isPropertyLookedUp, 'Property should be looked up');
        System.assertEquals(true, isAutoLookedUp, 'Auto should be looked up');
    }
}
