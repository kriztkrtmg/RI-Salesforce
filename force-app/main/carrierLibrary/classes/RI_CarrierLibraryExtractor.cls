@SuppressWarnings('PMD.ExcessiveParameterList')
public with sharing class RI_CarrierLibraryExtractor {
  private static final String WHERE_CLAUSE = ' WHERE ';
  private static final String AND_CLAUSE = ' AND ';
  private static final String LIST_SEPARATOR = ',';

  @AuraEnabled(cacheable=true)
  public static List<Carrier_Library__c> getAllCarrier(
    String states,
    String lobs,
    String carrierName,
    String raterAvailabilities
  ) {
    String stateSearchText = String.escapeSingleQuotes(states);
    String lobSearchText = String.escapeSingleQuotes(lobs);
    String carrierSearchText =
      '%' +
      String.escapeSingleQuotes(carrierName) +
      '%';
    String raterAvaiabliySearchText = String.escapeSingleQuotes(
      raterAvailabilities
    );

    String baseQuery = 'SELECT Id, State__c, LOB__c, Carrier__c, Renegade_Appointment__c, Rater_Availability__c, Remarks__c, Link__c FROM Carrier_Library__c';
    String orderQuery = ' ORDER BY State__c';

    List<String> querySteps = new List<String>();

    if (String.isNotBlank(states)) {
      List<String> allSeclectedStates = states.split(LIST_SEPARATOR);
      querySteps.add('State__c IN :allSeclectedStates');
    }
    if (String.isNotBlank(lobs)) {
      List<String> allSelectedLobs = lobs.split(LIST_SEPARATOR);
      querySteps.add('Lob__c IN :allSelectedLobs');
    }
    if (String.isNotBlank(carrierName)) {
      querySteps.add('Carrier__c LIKE : carrierSearchText');
    }
    if (String.isNotBlank(raterAvailabilities)) {
      List<String> allSelectedOptions = raterAvailabilities.split(
        LIST_SEPARATOR
      );
      querySteps.add('Rater_Availability__c IN :allSelectedOptions');
    }

    // query builder
    for (Integer i = 0; i < querySteps.size(); i++) {
      Boolean firstQueryStep = (i == 0);
      if (firstQueryStep) {
        baseQuery = baseQuery + WHERE_CLAUSE + querySteps.get(i);
      } else {
        baseQuery = baseQuery + AND_CLAUSE + querySteps.get(i);
      }
    }
    String query = String.escapeSingleQuotes(baseQuery + orderQuery);
    return Database.query(query);
  }
}
