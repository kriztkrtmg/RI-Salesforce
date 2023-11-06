@IsTest
public class RI_CarrierLibraryExtractor_TEST {
  @testSetup
  static void setup() {
    List<Carrier_Library__c> carrierLibraryTestItems = new List<Carrier_Library__c>();
    carrierLibraryTestItems.add(
      RI_TestUtility.buildCarrierLibrary('GA', 'AUTO', 'SAFECO', false)
    );
    carrierLibraryTestItems.add(
      RI_TestUtility.buildCarrierLibrary('AL', 'HOME', 'UNIVERSAL', false)
    );
    carrierLibraryTestItems.add(
      RI_TestUtility.buildCarrierLibrary('FL', 'HOME', 'STATEAUTO', false)
    );

    insert carrierLibraryTestItems;
  }

  @IsTest
  static void getAllCarrierShouldReturnAllCarriersAvailable() {
    Test.startTest();
    List<Carrier_Library__c> returnedCarrierlist = RI_CarrierLibraryExtractor.getAllCarrier(
      '',
      '',
      '',
      ''
    );
    Test.stopTest();

    System.assertEquals(
      3,
      returnedCarrierlist.size(),
      'Carrier Library size should be 3'
    );

    for (Carrier_Library__c carrier : returnedCarrierlist) {
      System.assertEquals(
        true,
        new List<String>{ 'SAFECO', 'UNIVERSAL', 'STATEAUTO' }
          .contains(carrier.Carrier__c),
        'Carrier__c should be either SAFECO, UNIVERSAL or STATEAUTO'
      );
    }

    // assertions for the order by State__c
    System.assertEquals(
      'AL',
      returnedCarrierlist.get(0).State__c,
      '1st item of carrier library should be AL'
    );
    System.assertEquals(
      'FL',
      returnedCarrierlist.get(1).State__c,
      '2nd item of carrier library should be FL'
    );
    System.assertEquals(
      'GA',
      returnedCarrierlist.get(2).State__c,
      '3rd item of carrier library should be GA'
    );
  }

  @IsTest
  static void getAllCarrierShouldReturnCarriersAvailableForGivenCommaSeparatedStates() {
    String inputStates = 'GA,FL';
    Test.startTest();
    List<Carrier_Library__c> returnedCarrierlist = RI_CarrierLibraryExtractor.getAllCarrier(
      inputStates,
      '',
      '',
      ''
    );
    Test.stopTest();

    System.assertEquals(
      2,
      returnedCarrierlist.size(),
      'Carrier Library size should be 2'
    );
  }

  @IsTest
  static void getAllCarrierShouldReturnCarriersAvailableForGivenCommaSeparatedLObs() {
    String inputLobs = 'AUTO,HOME';
    Test.startTest();
    List<Carrier_Library__c> returnedCarrierlist = RI_CarrierLibraryExtractor.getAllCarrier(
      '',
      inputLobs,
      '',
      ''
    );
    Test.stopTest();

    System.assertEquals(
      3,
      returnedCarrierlist.size(),
      'Carrier Library size should be 3'
    );
  }

  @IsTest
  static void getAllCarrierShouldReturnCarriersAvailableForGivenCommaSeparatedRaterAvailabilities() {
    String inputAvailabilities = 'No,Enabled';
    Test.startTest();
    List<Carrier_Library__c> returnedCarrierlist = RI_CarrierLibraryExtractor.getAllCarrier(
      '',
      '',
      '',
      inputAvailabilities
    );
    Test.stopTest();

    System.assertEquals(
      3,
      returnedCarrierlist.size(),
      'Carrier Library size should be 3'
    );
  }

  @IsTest
  static void getAllCarrierShouldReturnCarriersAvailableForGivenInputs() {
    Test.startTest();
    List<Carrier_Library__c> returnedCarrierlist = RI_CarrierLibraryExtractor.getAllCarrier(
      'GA,FL',
      'AUTO',
      '',
      'Enabled'
    );
    Test.stopTest();

    System.assertEquals(
      1,
      returnedCarrierlist.size(),
      'Carrier Library size should be 1'
    );
  }
}
