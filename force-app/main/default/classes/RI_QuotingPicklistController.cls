@SuppressWarnings(
    'PMD.NcssMethodCount, PMD.AvoidDeeplyNestedIfStmts, PMD.EmptyStatementBlock, PMD.CognitiveComplexity, PMD.ExcessivePublicCount, PMD.ExcessiveParameterList'
)
public without sharing class RI_QuotingPicklistController {
    static final String VEHICLE_TYPE = 'Vehicle';
    static final String DRIVER_TYPE = 'Driver';
    public static final String RATER_AVAILABLE = 'RATER_AVAILABLE';
    public static final String RENEGADE_APPOINTED = 'RENEGADE_APPOINTED';

    @AuraEnabled
    public static List<Map<String, String>> getAddressForConfirmation(String lobType, Id policyId) {
        /**
         * For Home - if there is a property, use the property address.
         * For Auto - use the primary contact mailing address.
         * If it’s Home and there is no property, default to the mailing address but then they can still add a different address to quote with
         *  -Eric
         */

        VRNA__Policy__c policy = [
            SELECT Id, VRNA__Account__c
            FROM VRNA__Policy__c
            WHERE Id = :policyId
        ];

        //Default to the property object if it exists else use mailing address
        if (lobType.equalsIgnorecase(RI_LineOfBusinessType.HOME.name())) {
            List<Property__c> properties = RI_PropertySelector.getPropertiesForAccount(policy.VRNA__Account__c);
            if (!properties.isEmpty()) {
                //selector should sort by lastModifiedDate
                List<Map<String, String>> addressesForAccount = new List<Map<String, String>>();
                for (Property__c prop : properties) {
                    addressesForAccount.add(RI_AddressHelpers.pullAddressFromObjectWithPrefix(prop, 'Property'));
                }
                return addressesForAccount;
            }
        }
        // using Shipping address for now and making use of the Mailing County__c field
        // need to confirm which address to use and make it visible in the page layout.
        Account associatedAccount = [
            SELECT
                Id,
                ShippingStreet,
                ShippingCity,
                ShippingStateCode,
                ShippingPostalCode,
                ShippingCountryCode,
                Mailing_County__c
            FROM Account
            WHERE Id = :policy.VRNA__Account__c
        ];
        //Our default case for home and auto
        /*return new List<Map<String, String>>{
            new Map<String, String>{
                'street' => policy.Primary_Contact__r.MailingStreet,
                'city'   => policy.Primary_Contact__r.MailingCity,
                'stateCode' => policy.Primary_Contact__r.MailingStateCode,
                'postalCode' => policy.Primary_Contact__r.MailingPostalCode,
                'country' => policy.Primary_Contact__r.MailingCountryCode,
                'county' => policy.Primary_Contact__r.Mailing_County__c
            }
        };*/

        return new List<Map<String, String>>{
            new Map<String, String>{
                'street' => associatedAccount.ShippingStreet,
                'city' => associatedAccount.ShippingCity,
                'stateCode' => associatedAccount.ShippingStateCode,
                'postalCode' => associatedAccount.ShippingPostalCode,
                'country' => associatedAccount.ShippingCountryCode,
                'county' => associatedAccount.Mailing_County__c
            }
        };
    }

    /**
     * Called when you are searching for addresses in the type ahead
     */
    @AuraEnabled
    public static List<Map<String, Object>> getAddressesForTerm(String searchTerm) {
        RI_GoogleApiResponseClasses.GooglePlacesResponse predictions = RI_GoogleApis.findPlacesForTerm(searchTerm);
        List<Map<String, Object>> choices = new List<Map<String, Object>>();
        for (RI_GoogleApiResponseClasses.Candidate candidate : predictions.results) {
            choices.add(
                new Map<String, Object>{ 'value' => candidate.place_id, 'label' => candidate.formatted_address }
            );
        }
        return choices;
    }

    @AuraEnabled
    public static List<Map<String, String>> getStateCodes() {
        List<Map<String, String>> options = new List<Map<String, String>>();
        Schema.DescribeFieldResult fieldResult = Driver__c.State__c.getDescribe();
        List<Schema.PicklistEntry> ple = fieldResult.getPicklistValues();
        for (Schema.PicklistEntry f : ple) {
            options.add(new Map<String, String>{ 'label' => f.getLabel(), 'value' => f.getValue() });
        }
        return options;
    }
    /**
     * Called when wanting to get the list of Carriers that serve the State (Jurisdiction) for that LOB
     */
    @AuraEnabled
    public static Map<String, List<RI_CarrierWrapper>> getCarriersForOpportunityAndLOB(
        String lobType,
        Id quoteRequestId
    ) {
        Quote_Request__c quoteRequest = RI_QuoteRequestSelector.getRequestById(quoteRequestId)[0];
        //extract state code based on the LOB
        //String stateCode = quoteRequest.Policy__r.Primary_Contact__r.MailingStateCode;
        Account associatedAccount = [
            SELECT Id, ShippingStateCode
            FROM Account
            WHERE Id = :quoteRequest.Policy__r.VRNA__Account__c
        ];
        String stateCode = associatedAccount.ShippingStateCode;
        if (quoteRequest.Line_of_Business_Type__c.equalsIgnorecase('HOME') && quoteRequest.Property__c != null) {
            stateCode = quoteRequest.Property__r.Property_State__c;
        }

        List<RI_CarrierWrapper> carriers = new List<RI_CarrierWrapper>();
        if (String.isNotBlank(stateCode)) {
            List<RI_LOBCarrier> lobCarriers = RI_LOBCarrierService.getCarriersByStateAndlobType(stateCode, lobType);
            carriers = RI_LOBCarrier.convertToCarrierWrapper(lobCarriers);
        }
        return groupCarrierWrapper(carriers);
    }

    @AuraEnabled
    public static List<RI_CarrierWrapper> fetchRenegadeAppointedCarriers(Id quoteRequestId) {
        try {
            List<Quote_Request__c> quoteRequests = RI_QuoteRequestSelector.getRequestById(quoteRequestId);

            if (quoteRequests == null) {
                Logger.error('No Quote Request found for quoteRequestId ', quoteRequestId);
                Logger.saveLog();
                return null;
            }

            Quote_Request__c quoteRequest = quoteRequests[0];
            String stateCode = extractRatingState(quoteRequest);
            String lobType = quoteRequest.Line_of_Business_Type__c;
            String integrationType = 'RENEGADE_APPOINTED';

            if (String.isBlank(stateCode) || String.isBlank(lobType)) {
                Logger.error(
                    'Both State and Lob type are required to fetch Renegade Appointed carriers for quoteRequestId = ',
                    quoteRequestId
                );
                Logger.saveLog();
                return null;
            }

            List<RI_LOBCarrier> lobCarriers = RI_LOBCarrierService.getCarriersByStateLobTypeAndIntegrationType(
                lobType,
                stateCode,
                integrationType
            );
            return RI_LOBCarrier.convertToCarrierWrapper(lobCarriers);
        } catch (Exception e) {
            Logger.error(
                'Exception while Fetching Renegade Appointed carriers for quoteRequestId = ' + quoteRequestId,
                e.getMessage()
            );
            Logger.saveLog();
            return null;
        }
    }

    @AuraEnabled
    public static List<Carrier_Attribute__c> fetchAppointedCarriers(Id quoteRequestId) {
        List<Quote_Request__c> quoteRequests = RI_QuoteRequestSelector.getRequestById(quoteRequestId);

        if (quoteRequests == null) {
            Logger.error('No Quote Request found for quoteRequestId ', quoteRequestId);
            Logger.saveLog();
            return null;
        }

        try {
            Quote_Request__c quoteRequest = quoteRequests[0];
            String stateCode = extractRatingState(quoteRequest);
            String policyLob = quoteRequest.Policy__r.VRNA__Policy_Type__c;

            //use new custom metadata later.
            String carrierAttributeState = stateCode + ' - ';
            String carrierAttributeLob = policyLob == 'AUTO' ? 'Auto' : policyLob;

            RI_CarrierAttributeFilter filter = new RI_CarrierAttributeFilter();
            filter.state = carrierAttributeState;
            filter.lob = carrierAttributeLob;
            filter.raterAvailable = 'false';

            String baseQuery = RI_CarrierAttributeController.getSimpleQuery();

            return RI_CarrierAttributeController.fetchCarrierAttributes(filter, baseQuery);
        } catch (Exception e) {
            Logger.error(
                'Exception while Fetching Appetite Appointed carriers for quoteRequestId = ' +
                    quoteRequestId +
                    ' message::' +
                    e.getMessage()
            );
            Logger.saveLog();
            return null;
        }
    }

    @AuraEnabled
    public static List<Carrier_Attribute__c> fetchAppointedCarriersForPolicy(Id policyId) {
        List<VRNA__Policy__c> policies = RI_PolicySelector.getPolicyById(policyId);

        if (policies == null) {
            Logger.error('No policies found for policyId ', policyId);
            Logger.saveLog();
            return null;
        }

        try {
            VRNA__Policy__c policy = policies[0];

            //use new custom metadata later.
            String carrierAttributeState = policy.VRNA__Policy_Issuing_State_picklist__c + ' - ';
            String carrierAttributeLob = policy.VRNA__Policy_Type__c == 'AUTO' ? 'Auto' : policy.VRNA__Policy_Type__c;
            List<String> appetites = new List<String>{ 'Accepting with Restrictions', 'Accepting' };

            RI_CarrierAttributeFilter filter = new RI_CarrierAttributeFilter();
            filter.state = carrierAttributeState;
            filter.lob = carrierAttributeLob;
            filter.appetites = appetites;
            filter.raterAvailable = 'false';

            String baseQuery = RI_CarrierAttributeController.getSimpleQuery();

            return RI_CarrierAttributeController.fetchCarrierAttributes(filter, baseQuery);
        } catch (Exception e) {
            Logger.error(
                'Exception while Fetching Appetite Appointed carriers for policyId = ' +
                    policyId +
                    ' message::' +
                    e.getMessage()
            );
            Logger.saveLog();
            return null;
        }
    }

    public static String extractRatingState(Quote_Request__c quoteRequest) {
        try {
            if (quoteRequest.Line_of_Business_Type__c.equalsIgnoreCase('HOME') && quoteRequest.Property__c != null) {
                return quoteRequest.Property__r.Property_State__c;
            } else {
                Account associatedAccount = [
                    SELECT Id, ShippingStateCode
                    FROM Account
                    WHERE Id = :quoteRequest.Policy__r.VRNA__Account__c
                ];
                return associatedAccount.ShippingStateCode;
            }
        } catch (Exception e) {
            Logger.error('Exception while Extracting State Rating Code', e.getMessage());
            Logger.saveLog();
            return null;
        }
    }

    public static Map<String, List<RI_CarrierWrapper>> groupCarrierWrapper(List<RI_CarrierWrapper> carrierWrappers) {
        Map<String, List<RI_CarrierWrapper>> groupedCarrierWrapper = new Map<String, List<RI_CarrierWrapper>>();
        List<RI_CarrierWrapper> raterAvailableCarriers = new List<RI_CarrierWrapper>();
        List<RI_CarrierWrapper> renegadeAppointedCarriers = new List<RI_CarrierWrapper>();

        for (RI_CarrierWrapper c : carrierWrappers) {
            if (RI_ProviderSelector.ENABLE_MANAGE_CREDENTIAL_FOR_INTEGRATION_TYPES.contains(c.integrationType)) {
                raterAvailableCarriers.add(c);
            } else {
                renegadeAppointedCarriers.add(c);
            }
        }

        groupedCarrierWrapper.put(RATER_AVAILABLE, raterAvailableCarriers);
        groupedCarrierWrapper.put(RENEGADE_APPOINTED, renegadeAppointedCarriers);

        return groupedCarrierWrapper;
    }

    @AuraEnabled
    public static List<RI_ChoiceWrapper> getAssetsByType(Id quoteRequestId, String assetType) {
        Quote_Request__c quoteRequest = RI_QuoteRequestSelector.getRequestById(quoteRequestId)[0];
        List<sObject> assets = new List<sObject>();
        Id accountId = quoteRequest.Policy__r.VRNA__Account__c;
        RI_LineOfBusinessType lob = RI_LineOfBusinessType.valueOf(quoteRequest.Line_of_Business_Type__c);
        if (assetType == VEHICLE_TYPE) {
            List<String> sfFields = RI_QuoteFieldDefinitionHelper.getSFFieldsFromDefinition(
                lob,
                RI_QuestionCategoryType.SAGE_VEHICLE
            );
            assets = RI_VehicleSelector.getVehiclesForAccount(sfFields, accountId);
        } else if (assetType == DRIVER_TYPE) {
            List<String> sfFields = RI_QuoteFieldDefinitionHelper.getSFFieldsFromDefinition(
                lob,
                RI_QuestionCategoryType.SAGE_DRIVER
            );
            assets = RI_DriverSelector.getDriversForAccount(sfFields, accountId);
        }
        List<RI_ChoiceWrapper> choices = new List<RI_ChoiceWrapper>();
        Integer assetCount = 1;
        for (sObject obj : assets) {
            String assetName = assetType + ': #' + assetCount;
            if (assetType == VEHICLE_TYPE) {
                if (obj.get('Make__c') != null) {
                    String year = obj.get('Year__c') != null ? String.valueOf(obj.get('Year__c')) : '';
                    String make = obj.get('Make__c') != null ? String.valueOf(obj.get('Make__c')) : '';
                    String model = obj.get('Model__c') != null ? String.valueOf(obj.get('Model__c')) : '';
                    assetName = year + ', ' + make + ', ' + model;
                    assetName = assetName.replace(', , ', ', '); //if no make remove comma
                    assetName = assetName.endsWith(', ') ? assetName.substringBeforeLast(', ') : assetName; //if no model remove comma
                } else if (obj.get('VIN__c') != null) {
                    assetName = 'VIN: ' + obj.get('VIN__c');
                }
            } else if (assetType == DRIVER_TYPE) {
                String firstName = String.valueOf(obj.get('First_Name__c'));
                String lastName = String.valueOf(obj.get('Last_Name__c'));
                String driverName = String.valueOf(obj.get('Name'));
                if (String.isNotBlank(firstName) && String.isNotBlank(lastName)) {
                    assetName = lastName + ', ' + firstName;
                } else if (String.isNotBlank(driverName)) {
                    String[] splitName = driverName.split(' ');
                    if (splitName.size() == 1) {
                        assetName = driverName;
                    } else {
                        String lastComponent = splitName.remove(splitName.size() - 1); //Grab what we expect to be the last name
                        assetName = lastComponent + ', ' + String.join(splitName, ' '); //Put everything back together
                    }
                }
            }
            RI_ChoiceWrapper cwr = new RI_ChoiceWrapper();
            cwr.name = assetName;
            cwr.code = (String) obj.get('Id');
            cwr.priority = String.valueOf(assetCount);
            choices.add(cwr);
            assetCount++;
        }
        return choices;
    }

    // get all existing assets by type
    @AuraEnabled
    public static List<sObject> getAllAssetsByType(Id quoteRequestId, String assetType) {
        Quote_Request__c quoteRequest = RI_QuoteRequestSelector.getRequestById(quoteRequestId)[0];
        List<sObject> assets = new List<sObject>();
        Id accountId = quoteRequest.Policy__r.VRNA__Account__c;
        RI_LineOfBusinessType lob = RI_LineOfBusinessType.valueOf(quoteRequest.Line_of_Business_Type__c);
        if (assetType == VEHICLE_TYPE) {
            List<String> sfFields = RI_QuoteFieldDefinitionHelper.getSFFieldsFromDefinition(
                lob,
                RI_QuestionCategoryType.SAGE_VEHICLE
            );
            assets = RI_VehicleSelector.getVehiclesForAccount(sfFields, accountId);
        } else if (assetType == DRIVER_TYPE) {
            List<String> sfFields = RI_QuoteFieldDefinitionHelper.getSFFieldsFromDefinition(
                lob,
                RI_QuestionCategoryType.SAGE_DRIVER
            );
            assets = RI_DriverSelector.getDriversForAccount(sfFields, accountId);
        }
        return assets;
    }

    // get policy id and if policy already looked up earlier
    @AuraEnabled
    public static Map<String, String> getPolicyIdByQuoteRequestId(Id quoteRequestId) {
        if (!Quote_Request__c.sObjectType.getDescribe().isAccessible()) {
            return new Map<String, String>{ 'policyId' => null, 'lookupStatus' => 'NO' };
        }

        Quote_Request__c quoteRequest = [
            SELECT Policy__c, Policy__r.Lookup_Source__c
            FROM Quote_Request__c
            WHERE Id = :quoteRequestId
            LIMIT 1
        ];
        String policyId = quoteRequest.Policy__c;
        Boolean alreadyLookedUp = String.isNotBlank(quoteRequest.Policy__r.Lookup_Source__c);
        String lookupStatus = alreadyLookedUp ? 'YES' : 'NO';

        return new Map<String, String>{ 'policyId' => policyId, 'lookupStatus' => lookupStatus };
    }
}
