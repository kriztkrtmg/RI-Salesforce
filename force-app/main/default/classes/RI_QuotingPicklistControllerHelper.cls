/**
 * @description Helper class for the quoting picklist component
 */
public without sharing class RI_QuotingPicklistControllerHelper {
    static final String VEHICLE_TYPE = 'Vehicle';
    static final String DRIVER_TYPE = 'Driver';
    public static final String RATER_AVAILABLE = 'RATER_AVAILABLE';
    public static final String RENEGADE_APPOINTED = 'RENEGADE_APPOINTED';

    /**
     * @description get all existing assets by type
     * @param quoteRequestId
     * @param assetType
     * @return List<RI_ChoiceWrapper>
     */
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
        return getChoiceWrappers(assets, assetType);
    }

    /**
     * @description get choice wrappers for assets
     * @param assets
     * @param assetType
     * @return List<RI_ChoiceWrapper>
     */
    private static List<RI_ChoiceWrapper> getChoiceWrappers(List<sObject> assets, String assetType) {
        Integer assetCount = 1;
        List<RI_ChoiceWrapper> choices = new List<RI_ChoiceWrapper>();
        for (sObject obj : assets) {
            String assetName = getAssetName(obj, assetType);
            RI_ChoiceWrapper cwr = new RI_ChoiceWrapper();
            cwr.name = String.isNotBlank(assetName) ? assetName : assetType + ': #' + assetCount;
            cwr.code = (String) obj.get('Id');
            cwr.priority = String.valueOf(assetCount);
            choices.add(cwr);
            assetCount++;
        }
        return choices;
    }

    /**
     * @description get asset name
     * @param obj
     * @param assetType
     * @return String
     */
    private static String getAssetName(sObject obj, String assetType) {
        if (assetType == VEHICLE_TYPE) {
            return getVehicleAssetName(obj, assetType);
        } else if (assetType == DRIVER_TYPE) {
            return getDriverAssetName(obj, assetType);
        }
        return '';
    }

    /**
     * @description get vehicle asset name
     * @param obj
     * @param assetType
     * @return String
     */
    private static String getVehicleAssetName(sObject obj, String assetType) {
        if (obj.get('Make__c') != null) {
            String year = obj.get('Year__c') != null ? String.valueOf(obj.get('Year__c')) : '';
            String make = obj.get('Make__c') != null ? String.valueOf(obj.get('Make__c')) : '';
            String model = obj.get('Model__c') != null ? String.valueOf(obj.get('Model__c')) : '';

            String assetName = year + ', ' + make + ', ' + model;
            assetName = assetName.replace(', , ', ', '); //if no make remove comma
            return assetName.endsWith(', ') ? assetName.substringBeforeLast(', ') : assetName; //if no model remove comma
        } else if (obj.get('VIN__c') != null) {
            return 'VIN: ' + obj.get('VIN__c');
        }
        return '';
    }

    /**
     * @description get driver asset name
     * @param obj
     * @param assetType
     * @return String
     */
    private static String getDriverAssetName(sObject obj, String assetType) {
        String firstName = String.valueOf(obj.get('First_Name__c'));
        String lastName = String.valueOf(obj.get('Last_Name__c'));
        String driverName = String.valueOf(obj.get('Name'));
        if (String.isNotBlank(firstName) && String.isNotBlank(lastName)) {
            return lastName + ', ' + firstName;
        } else if (String.isNotBlank(driverName)) {
            String[] splitName = driverName.split(' ');
            if (splitName.size() == 1) {
                return driverName;
            } else {
                String lastComponent = splitName.remove(splitName.size() - 1); //Grab what we expect to be the last name
                return lastComponent + ', ' + String.join(splitName, ' '); //Put everything back together
            }
        }
        return '';
    }

    /**
     * @description get all existing assets by type
     * @param quoteRequestId
     * @param assetType
     * @return List<sObject>
     */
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

    /**
     * @description get policy id and if policy already looked up earlier
     * @param quoteRequestId
     * @return Map<String, String>
     */
    @AuraEnabled
    public static Map<String, String> getPolicyIdByQuoteRequestId(Id quoteRequestId) {
        if (!Schema.sObjectType.Quote_Request__c.isAccessible()) {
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
