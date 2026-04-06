/**
 * Asset service for ratingMaster module.
 * Handles vehicle/driver asset listing, prepopulation, and policy lookup.
 * Cloned from RI_QuotingQuestionHelper + RI_QuotingPicklistControllerHelper for module independence.
 */
public with sharing class RI_RMAssetService {
    private static final Schema.SObjectType VEHICLE_OBJECT_TYPE = Vehicle__c.SObjectType;
    private static final Schema.SObjectType DRIVER_OBJECT_TYPE = Driver__c.SObjectType;
    private static final String VEHICLE_TYPE = 'Vehicle';
    private static final String DRIVER_TYPE = 'Driver';

    /**
     * Returns all vehicle or driver assets for the account linked to the quote request.
     */
    public static List<sObject> getAllAssetsByType(Id quoteRequestId, String assetType) {
        Quote_Request__c qr = RI_RatingMasterSelector.queryQuoteRequest(quoteRequestId);
        if (qr == null) {
            return new List<sObject>();
        }
        Id accountId = qr.Policy__r.VRNA__Account__c;
        RI_LineOfBusinessType lob = RI_LineOfBusinessType.valueOf(qr.Line_of_Business_Type__c);

        if (assetType == VEHICLE_TYPE) {
            List<String> sfFields = RI_QuoteFieldDefinitionHelper.getSFFieldsFromDefinition(
                lob,
                RI_QuestionCategoryType.SAGE_VEHICLE
            );
            return RI_VehicleSelector.getVehiclesForAccount(sfFields, accountId);
        } else if (assetType == DRIVER_TYPE) {
            List<String> sfFields = RI_QuoteFieldDefinitionHelper.getSFFieldsFromDefinition(
                lob,
                RI_QuestionCategoryType.SAGE_DRIVER
            );
            return RI_DriverSelector.getDriversForAccount(sfFields, accountId);
        }
        return new List<sObject>();
    }

    /**
     * Populates form questions with data from a specific Salesforce asset (Vehicle or Driver).
     * Returns a wrapper with nickname, display name, and prepopulated questions.
     */
    public static PopulatedQuestionWrapper populateQuestionsWithAsset(
        Id quoteRequestId,
        String assetId,
        List<RI_RMQuestionWrapper> questions
    ) {
        Quote_Request__c qr = RI_RatingMasterSelector.queryQuoteRequest(quoteRequestId);
        if (qr == null) {
            throw new AuraHandledException('Quote Request not found.');
        }
        sObject asset = getAssetByAssetId(qr, assetId);
        if (asset == null) {
            throw new AuraHandledException('Asset not found: ' + assetId);
        }

        fillupAnswerToQuestions(asset, questions);

        PopulatedQuestionWrapper result = new PopulatedQuestionWrapper();
        if (asset.Id.getSobjectType() == DRIVER_OBJECT_TYPE) {
            result.nickname = String.valueOf(asset.get('Name'));
        } else {
            result.nickname = asset.Id;
        }
        result.displayName = getAssetName(asset);
        result.questions = questions;
        return result;
    }

    /**
     * Gets policy ID and Fenris lookup status for a quote request.
     */
    public static Map<String, String> getPolicyData(Id quoteRequestId) {
        Quote_Request__c qr = RI_RatingMasterSelector.queryQuoteRequest(quoteRequestId);
        if (qr == null) {
            return new Map<String, String>{ 'policyId' => null, 'lookupStatus' => 'NO' };
        }
        String policyId = qr.Policy__c;
        // Check if already looked up
        VRNA__Policy__c policy = [
            SELECT Lookup_Source__c
            FROM VRNA__Policy__c
            WHERE Id = :policyId
            LIMIT 1
        ];
        Boolean alreadyLookedUp = policy != null && String.isNotBlank(policy.Lookup_Source__c);
        return new Map<String, String>{ 'policyId' => policyId, 'lookupStatus' => alreadyLookedUp ? 'YES' : 'NO' };
    }

    // ── Private Helpers ──

    /**
     * Retrieves a Vehicle__c or Driver__c record by ID, using dynamically resolved fields.
     */
    private static sObject getAssetByAssetId(Quote_Request__c qr, String assetId) {
        if (String.isBlank(assetId) || !(assetId instanceof Id)) {
            return null;
        }
        Id tempAssetId = Id.valueOf(assetId);
        Schema.SObjectType idType = tempAssetId.getSobjectType();
        RI_LineOfBusinessType lob = RI_LineOfBusinessType.valueOf(qr.Line_of_Business_Type__c);

        if (idType == VEHICLE_OBJECT_TYPE) {
            List<String> sfFields = RI_QuoteFieldDefinitionHelper.getSFFieldsFromDefinition(
                lob,
                RI_QuestionCategoryType.SAGE_VEHICLE
            );
            List<Vehicle__c> vehicles = RI_VehicleSelector.getVehicleById(sfFields, assetId);
            return vehicles.isEmpty() ? null : vehicles[0];
        } else if (idType == DRIVER_OBJECT_TYPE) {
            List<String> sfFields = RI_QuoteFieldDefinitionHelper.getSFFieldsFromDefinition(
                lob,
                RI_QuestionCategoryType.SAGE_DRIVER
            );
            List<Driver__c> drivers = RI_DriverSelector.getDriverById(sfFields, assetId);
            return drivers.isEmpty() ? null : drivers[0];
        }
        return null;
    }

    /**
     * Populates question answers from SObject field values.
     * Uses sfObjectFieldSource / secondaryFieldSource mapping from Phoenix API.
     */
    public static void fillupAnswerToQuestions(sObject asset, List<RI_RMQuestionWrapper> questions) {
        if (asset == null) {
            return;
        }
        for (RI_RMQuestionWrapper q : questions) {
            // Special case: VIN lookup follow-up determination
            if (q.questionId == 'SAGEPL0012') {
                q.answer = asset.get('VIN__c') != null ? 'VIN' : 'YEAR_MAKE_MODEL';
            }

            Object value = q.sfObjectFieldSource != null ? safeGet(asset, q.sfObjectFieldSource) : null;
            if (value == null && q.secondaryFieldSource != null) {
                value = safeGet(asset, q.secondaryFieldSource);
            }

            if (value != null) {
                if (q.inputType != null && q.inputType.equalsIgnoreCase('address') && q.addressPrefix != null) {
                    value = RI_AddressHelpers.pullAddressFromObjectWithPrefix(asset, q.addressPrefix);
                } else {
                    value = convertValueByType(q.inputType, value);
                }
                q.answer = String.valueOf(value);
            }
        }
    }

    /**
     * Formats an asset's display name for card labels.
     */
    private static String getAssetName(sObject asset) {
        if (asset == null) {
            return '';
        }
        Schema.SObjectType idType = asset.Id.getSobjectType();
        if (idType == VEHICLE_OBJECT_TYPE) {
            if (asset.get('Make__c') != null) {
                return asset.get('Year__c') + ', ' + asset.get('Make__c') + ', ' + asset.get('Model__c');
            } else if (asset.get('VIN__c') != null) {
                return 'VIN: ' + asset.get('VIN__c');
            }
            return 'Vehicle ID: ' + asset.Id;
        } else if (idType == DRIVER_OBJECT_TYPE) {
            String firstName = String.valueOf(asset.get('First_Name__c'));
            String lastName = String.valueOf(asset.get('Last_Name__c'));
            if (String.isNotBlank(firstName) && String.isNotBlank(lastName)) {
                return lastName + ', ' + firstName;
            }
            String driverName = String.valueOf(asset.get('Name'));
            if (String.isNotBlank(driverName)) {
                return driverName;
            }
            return 'Driver ID: ' + asset.Id;
        }
        return '';
    }

    private static Object safeGet(sObject record, String fieldName) {
        try {
            return record.get(fieldName);
        } catch (Exception e) {
            return null;
        }
    }

    private static Object convertValueByType(String inputType, Object value) {
        if (value == null || String.isBlank(inputType)) {
            return value;
        }
        String stringValue = String.valueOf(value);
        if (inputType.equalsIgnoreCase('boolean')) {
            return stringValue.equalsIgnoreCase('true') || stringValue.equalsIgnoreCase('yes');
        }
        if (inputType.equalsIgnoreCase('integer')) {
            try {
                return Integer.valueOf(stringValue);
            } catch (Exception e) {
                return stringValue;
            }
        }
        if (inputType.equalsIgnoreCase('date') && value instanceof Date) {
            Date d = (Date) value;
            return d.year() +
                '-' +
                String.valueOf(d.month()).leftPad(2, '0') +
                '-' +
                String.valueOf(d.day()).leftPad(2, '0');
        }
        return stringValue;
    }

    // ── Wrapper ──

    public class PopulatedQuestionWrapper {
        @AuraEnabled
        public String nickname { get; set; }
        @AuraEnabled
        public String displayName { get; set; }
        @AuraEnabled
        public List<RI_RMQuestionWrapper> questions { get; set; }
    }
}
