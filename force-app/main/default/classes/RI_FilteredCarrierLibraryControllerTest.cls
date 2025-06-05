/**
 * @description       : Test class for RI_FilteredCarrierLibraryController
 * @author            : Sumee
 * @group             :
 * @last modified on  : 05-07-2025
 * @last modified by  : Sumee
 **/
@IsTest
public class RI_FilteredCarrierLibraryControllerTest {
    @TestSetup
    static void setupTestData() {
        // Create test Carriers using utility methods
        Account testCarrier1 = RI_TestUtility.createCarrierAccount('Test Carrier 1');
        testCarrier1.Commission_Percentage__c = '<p><img src="https://testdomain.com/resource/testImage.jpg?versionId=TEST_VERSION_ID" /></p>';
        testCarrier1.Carrier_Portal_URL__c = 'https://carrier1.com';

        Account testCarrier2 = RI_TestUtility.createCarrierAccount('Test Carrier 2');
        testCarrier2.Commission_Percentage__c = '<p><img src="https://testdomain.com/resource/testImage2.jpg?versionId=TEST_VERSION_ID_2" /></p>';
        testCarrier2.Carrier_Portal_URL__c = 'https://carrier2.com';

        insert new List<Account>{ testCarrier1, testCarrier2 };

        // Create Carrier Attributes using utility methods
        Carrier_Attribute__c carrierAttr1 = RI_TestUtility.createCarrierAttribute(
            testCarrier1.Id,
            'ALLSTATE',
            'Personal Auto',
            'TX'
        );
        carrierAttr1.Rating__c = 'Accepting';
        carrierAttr1.Commission_Percent__c = '15%';
        carrierAttr1.Rater_Available__c = true;

        Carrier_Attribute__c carrierAttr2 = RI_TestUtility.createCarrierAttribute(
            testCarrier2.Id,
            'TRAVELERS',
            'Personal Auto',
            'CA'
        );
        carrierAttr2.Rating__c = 'Not Accepting';
        carrierAttr2.Commission_Percent__c = '12%';
        carrierAttr2.Rater_Available__c = false;

        insert new List<Carrier_Attribute__c>{ carrierAttr1, carrierAttr2 };
    }

    @IsTest
    static void testGetAvailableCarriersHappyPath() {
        // Query for the test data we need
        Account testCarrier = [SELECT Id FROM Account WHERE Name = 'Test Carrier 1' LIMIT 1];

        Test.startTest();
        List<RI_FilteredCarrierLibraryController.CarrierAttributeWrapper> results = RI_FilteredCarrierLibraryController.getAvailableCarriers(
            'TX',
            'Personal Auto',
            'Personal',
            true
        );
        Test.stopTest();

        System.assertEquals(1, results.size(), 'Expected one carrier to be returned');
        System.assertEquals('Test Carrier 1', results[0].carrierName, 'Carrier name does not match');
        System.assertEquals(testCarrier.Id, results[0].carrierId, 'Carrier Id does not match');
        System.assert(results[0].commissionStatement.contains('<img'), 'Commission statement should contain image tag');
        System.assert(
            results[0].commissionStatement.contains('versionId=TEST_VERSION_ID'),
            'Commission statement should contain expected versionId'
        );
        System.assertEquals('15%', results[0].commissionPercent, 'Commission percent does not match');
        System.assertEquals('Accepting', results[0].newBusiness, 'Rating does not match');
        System.assertEquals('Yes', results[0].raterAvailable, 'Rater available status does not match');
    }

    @IsTest
    static void testGetAvailableCarriersNoMatches() {
        Test.startTest();
        List<RI_FilteredCarrierLibraryController.CarrierAttributeWrapper> results = RI_FilteredCarrierLibraryController.getAvailableCarriers(
            'NY',
            'Life',
            'Health',
            false
        );
        Test.stopTest();

        System.assertEquals(0, results.size(), 'Expected no carriers to be returned');
    }

    @IsTest
    static void testGetAvailableCarriersNullParameters() {
        Test.startTest();
        List<RI_FilteredCarrierLibraryController.CarrierAttributeWrapper> results = RI_FilteredCarrierLibraryController.getAvailableCarriers(
            null,
            null,
            null,
            false
        );
        Test.stopTest();

        System.assertEquals(0, results.size(), 'Expected no carriers to be returned with null parameters');
    }

    @IsTest
    static void testCarrierAttributeWrapperConstructor() {
        String htmlCommission = '<p><img src="https://testdomain.com/resource/testWrapperImage.jpg?versionId=WRAPPER_VERSION_ID" /></p>';

        Account carrier = [SELECT Id FROM Account WHERE Name = 'Test Carrier 1' LIMIT 1];
        Id realCarrierId = carrier.Id;

        Test.startTest();
        RI_FilteredCarrierLibraryController.CarrierAttributeWrapper wrapper = new RI_FilteredCarrierLibraryController.CarrierAttributeWrapper();
        wrapper.carrierId = realCarrierId;
        wrapper.carrierName = 'Test Carrier';
        wrapper.commissionStatement = htmlCommission;
        wrapper.commissionPercent = '15%';
        wrapper.carrierUrl = 'https://test.com';
        wrapper.newBusiness = 'Accepting';
        wrapper.raterAvailable = 'Yes';
        Test.stopTest();

        System.assertEquals('Test Carrier', wrapper.carrierName, 'Carrier name does not match');
        System.assert(wrapper.commissionStatement.contains('<img'), 'Commission statement should contain image tag');
        System.assert(
            wrapper.commissionStatement.contains('versionId=WRAPPER_VERSION_ID'),
            'Commission statement should contain expected versionId'
        );
        System.assertEquals('15%', wrapper.commissionPercent, 'Commission percent does not match');
        System.assertEquals('Accepting', wrapper.newBusiness, 'Rating does not match');
        System.assertEquals('Yes', wrapper.raterAvailable, 'Rater available status does not match');
    }

    @IsTest
    static void testCarrierAttributeWrapperEmptyConstructor() {
        Test.startTest();
        RI_FilteredCarrierLibraryController.CarrierAttributeWrapper wrapper = new RI_FilteredCarrierLibraryController.CarrierAttributeWrapper();
        Test.stopTest();

        System.assertNotEquals(null, wrapper, 'Wrapper should be instantiated');
    }
}
