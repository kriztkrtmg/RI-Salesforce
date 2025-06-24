@isTest
private class RI_TruckingFormController_TEST {
    @testSetup
    static void setup() {
        // Create test Account using utility method
        Account acc = RI_TestUtility.createAccountCL('Test Account');
        acc.VRNA__Date_Business_Started__c = Date.newInstance(2015, 1, 1);
        acc.VRNA__D_B_A__c = 'Test DBA';
        acc.DOT_Number__c = 'DOT12345';
        acc.MC_Number__c = 'MC67890';
        acc.VRNA__Federal_TaxID__c = '12-3456789';
        acc.ShippingStreet = '123 Main St';
        acc.ShippingCity = 'Atlanta';
        acc.ShippingStateCode = 'GA';
        acc.ShippingPostalCode = '30301';
        acc.ShippingCountryCode = 'US';
        acc.Radius_of_Operation__c = '0_TO_100';
        acc.Motor_Truck_Cargo_Limit__c = 50000;
        acc.Trailer_Interchange_Limit__c = 20000;
        acc.Non_Owned_Trailer_Limit__c = 10000;
        acc.GeneralLiability__c = 2000;
        acc.Combined_Single_Limit__c = '$3m';
        insert acc;

        // Create Vehicles
        insert new List<Vehicle__c>{
            new Vehicle__c(
                Account__c = acc.Id,
                Year__c = '2021',
                Make__c = 'Ford',
                Model__c = 'F150',
                VIN__c = '1F123454567856789',
                Value__c = 30000,
                Vehicle_Type__c = 'TRACTORS_OR_BOX_TRUCKS'
            ),
            new Vehicle__c(
                Account__c = acc.Id,
                Year__c = '2022',
                Make__c = 'RAM',
                Model__c = '1500',
                VIN__c = '2R678905679875670',
                Value__c = 35000,
                Vehicle_Type__c = 'TRAILER'
            )
        };

        // Create Driver
        insert new Driver__c(
            Account__c = acc.Id,
            First_Name__c = 'Jane',
            Last_Name__c = 'Doe',
            Date_of_Birth__c = Date.newInstance(1985, 5, 20),
            Date_of_Hire__c = Date.newInstance(2020, 6, 1),
            Driver_License__c = 'D12345678',
            State__c = 'GA',
            Years_Experience__c = 10
        );
    }

    @isTest
    static void testControllerWithQueryParam() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        ApexPages.currentPage().getParameters().put('accountId', acc.Id);

        Test.startTest();
        RI_TruckingFormController controller = new RI_TruckingFormController();
        Test.stopTest();

        System.assertNotEquals(null, controller.account);
        System.assert(!controller.vehicles.isEmpty());
        System.assert(!controller.drivers.isEmpty());
    }

    @isTest
    static void testControllerWithStandardController() {
        Account acc = [SELECT Id FROM Account LIMIT 1];

        Test.startTest();
        ApexPages.StandardController sc = new ApexPages.StandardController(acc);
        RI_TruckingFormController controller = new RI_TruckingFormController(sc);
        Test.stopTest();

        System.assertNotEquals(null, controller.account);
    }

    @isTest
    static void testGenerateTruckingFormHtml() {
        Account acc = [SELECT Id FROM Account LIMIT 1];

        Test.startTest();
        String html = RI_TruckingFormController.generateTruckingFormHtml(acc.Id);
        Test.stopTest();

        System.assert(html.contains('<html>'), 'Should return test HTML string');
    }

    @isTest
    static void testSendToDocuSeal() {
        Account acc = [SELECT Id FROM Account LIMIT 1];

        // Optionally mock RI_DocuSealTemplateController.createTemplate if it's an external call
        Test.startTest();
        String result = RI_TruckingFormController.sendToDocuSeal(acc.Id);
        Test.stopTest();

        System.assertNotEquals(null, result);
    }
}
