/**
 * Class to handle Address verification for different
 * objects and populate county field in Account
 */
@SuppressWarnings( 'PMD.CognitiveComplexity, PMD.ApexSOQLInjection' )
public with sharing class RI_AddressVerificationService {

    @Future(callout=true)
    public static void processAddressVerifications(String objectType, Set<Id> objectIds){
        queryAndProcessAddressVerification(objectType, objectIds);
    }
    
    private static void queryAndProcessAddressVerification(String objectType, Set<Id> objectIds){
        try{
            List<SObject> sObjectsToProcess;
            Map<Id, Map<String, String>> addressMapByIds;
            switch on objectType{
                when 'Account'{
                    sObjectsToProcess = queryAccounts(objectIds);
                    addressMapByIds = buildAccountAddressMap(sObjectsToProcess);
                }
            }
            List<SObject> objectsForUpdate = new List<SObject>();
            for(SObject objectToUpdate : sObjectsToProcess){
                if(addressMapByIds.containsKey(objectToUpdate.Id)){
                    Map<String, String> objectAddressMap = addressMapByIds.get(objectToUpdate.Id);
                    RI_GoogleApiResponseClasses.GooglePlacesResponse googlePlacesResponse = 
                        RI_GoogleApis.findPlacesForTerm(objectAddressMap.get('streetToQuery'));
                    String formattedStreet = objectAddressMap.get('street').replaceAll('[^a-zA-Z0-9\\s+]', '').toLowerCase();
                    
                    Set<String> placeIds = new Set<String>();
                    for (RI_GoogleApiResponseClasses.Candidate candidate : googlePlacesResponse.results) {
                        String googleFormattedAddress = candidate.formatted_address.replaceAll('[^a-zA-Z0-9\\s+]', '').toLowerCase();
                        if (googleFormattedAddress.contains(formattedStreet)) {
                            String placeId = candidate.place_id;
                            placeIds.add(placeId);
                        }
                    }
                    
                    if (placeIds.isEmpty()) {
                        continue;
                    }
                    // Now to get the Place Details from Google API for place ids that might match
                    Integer detailsCounter = 0;
                    Map<String, String> addressMapToUse = new Map<String, String>();
                    for (String placeId : placeIds) {
                        // Capping the number of callouts to 5 for place details for now, unless we want to increase it
                        if (detailsCounter == 5) {
                            break;
                        }
                        RI_GoogleApiResponseClasses.GoogleDetailsResponse detailsResponse =
                            RI_GoogleApis.getDetailsForPlace(placeId);
                        Map<String, String> addressMap = RI_AddressHelpers.buildGoogleAddressPayload(detailsResponse);
                        // Here we check the same original city before using the result to populate fields
                        if (
                            objectAddressMap.containsKey('city') &&
                            objectAddressMap.get('city').toLowerCase() == addressMap.get('city').toLowerCase()
                        ) {
                            addressMapToUse = addressMap;
                            break;
                        }
                        detailsCounter++;
                    }
                    
                    if (addressMapToUse != null && !addressMapToUse.isEmpty()) {
                        switch on objectType {
                            when 'Account' {
                                Account account = populateAccountFields(objectToUpdate, addressMapToUse);
                                RI_Account.addressVerified = true;
                                objectsForUpdate.add(account);

                            }
                        }
                    }
                }
            }
            if (!objectsForUpdate.isEmpty()) {
                update objectsForUpdate;
            }
        }
        catch(Exception ex){
            Logger.error(ex.getMessage(), ex);
            Logger.saveLog();
        }
    }
    
    public static Account populateAccountFields(SObject objectToUpdate, Map<String, String> addressMap) {
        Account account = (Account)objectToUpdate;
        account.ShippingStreet = addressMap.containsKey('street') ? addressMap.get('street') : account.ShippingStreet;
        account.ShippingCity = addressMap.containsKey('city') ? addressMap.get('city') : account.ShippingCity;
        account.ShippingStateCode = addressMap.containsKey('stateCode') ? addressMap.get('stateCode') : account.ShippingStateCode;
        account.ShippingPostalCode = addressMap.containsKey('postalCode') ? addressMap.get('postalCode') : account.ShippingPostalCode;
        account.Mailing_County__c = addressMap.containsKey('county') ? addressMap.get('county') : account.Mailing_County__c;
        return account;
    }
    
    public static List<SObject> queryAccounts(Set<Id> objectIds){
        String queryString = 'SELECT Id, ShippingStreet, ShippingCity, ShippingStateCode, ShippingPostalCode, Mailing_County__c FROM Account WHERE Id IN : objectIds';
        List<SObject> sobjects = Database.query(queryString);
        return sobjects;
    }
    
    public static Map<Id, Map<String, String>> buildAccountAddressMap(List<SObject> objectsToProcess){
        Map<Id, Map<String, String>> addressMapByAccountIds = new Map<Id, Map<String, String>>();
        for(SObject objectToProcess : objectsToProcess){
            Account account = (Account) objectToProcess;
            if (
                String.isNotBlank(account.ShippingStreet) &&
                String.isNotBlank(account.ShippingCity) &&
                String.isNotBlank(account.ShippingStateCode) &&
                String.isNotBlank(account.ShippingPostalCode)
            ){
                Map<String, String> addressMap = new Map<String, String>();
                String streetToUse = RI_AddressHelpers.buildFormattedStreet(account.ShippingStreet);
                String streetToQuery = streetToUse + ', ' + account.ShippingCity;
                
                addressMap.put('streetToQuery', streetToQuery);
                addressMap.put('street', streetToUse);
                addressMap.put('city', account.ShippingCity);
                addressMap.put('stateCode', account.ShippingStateCode);
                addressMap.put('postalCode', account.ShippingPostalCode);
                addressMapByAccountIds.put(account.Id, addressMap);
            }
        }
        return addressMapByAccountIds;
    }
}