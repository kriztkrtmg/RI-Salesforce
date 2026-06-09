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
            List<String> sfFields = RI_RMFieldDefinitionHelper.getSFFieldsFromDefinition(
                lob,
                RI_QuestionCategoryType.SAGE_VEHICLE
            );
            return RI_VehicleSelector.getVehiclesForAccount(sfFields, accountId);
        } else if (assetType == DRIVER_TYPE) {
            List<String> sfFields = RI_RMFieldDefinitionHelper.getSFFieldsFromDefinition(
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
            List<String> sfFields = RI_RMFieldDefinitionHelper.getSFFieldsFromDefinition(
                lob,
                RI_QuestionCategoryType.SAGE_VEHICLE
            );
            List<Vehicle__c> vehicles = RI_VehicleSelector.getVehicleById(sfFields, assetId);
            return vehicles.isEmpty() ? null : vehicles[0];
        } else if (idType == DRIVER_OBJECT_TYPE) {
            List<String> sfFields = RI_RMFieldDefinitionHelper.getSFFieldsFromDefinition(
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
     * Uses sfObjectFieldSource / secondaryFieldSource mapping (populated by
     * RI_RatingMasterQuestionService.applyFieldDefinitions before this runs).
     * Overwrites existing answers — used for the explicit "user picked a chip" flow.
     */
    public static void fillupAnswerToQuestions(sObject asset, List<RI_RMQuestionWrapper> questions) {
        fillupAnswerToQuestions(asset, questions, false);
    }

    /**
     * @param fillBlanksOnly when true, skips questions that already have an answer.
     *        Used by the home prefill path so Property data never clobbers stored
     *        user edits or Phoenix defaults that the user has already accepted.
     */
    public static void fillupAnswerToQuestions(
        sObject asset,
        List<RI_RMQuestionWrapper> questions,
        Boolean fillBlanksOnly
    ) {
        if (asset == null || questions == null) {
            return;
        }
        for (RI_RMQuestionWrapper q : questions) {
            if (fillBlanksOnly && String.isNotBlank(q.answer)) {
                continue;
            }

            // Special case: VIN lookup follow-up determination (auto only)
            if (q.questionId == 'SAGEPL0012') {
                q.answer = safeGet(asset, 'VIN__c') != null ? 'VIN' : 'YEAR_MAKE_MODEL';
                continue;
            }

            Object value = q.sfObjectFieldSource != null ? safeGet(asset, q.sfObjectFieldSource) : null;
            if (value == null && q.secondaryFieldSource != null) {
                value = safeGet(asset, q.secondaryFieldSource);
            }

            if (value != null) {
                if (q.inputType != null && q.inputType.equalsIgnoreCase('address') && q.addressPrefix != null) {
                    // Address answers must be a JSON string (answer-shape keys) so the LWC can
                    // render them and convertAnswerForType can round-trip them. String.valueOf
                    // on the Map would emit a non-JSON dump ({street=...}) that breaks both
                    // (mirrors the JSON_Payload resolution path in
                    // RI_RatingMasterQuestionService.overrideSingleAnswer — VRNA-12416).
                    q.answer = JSON.serialize(
                        RI_AddressHelpers.pullAddressFromObjectWithPrefix(asset, q.addressPrefix)
                    );
                } else {
                    value = convertValueByType(q.inputType, value);
                    q.answer = String.valueOf(value);
                }
            }
        }
    }

    /**
     * Home/Flood prefill entry point.
     * Priority: JSON (key present) > Property > Phoenix default.
     * Questions whose acordPath was already resolved from JSON_Payload__c are passed in
     * via jsonResolvedIds and skipped — those answers reflect user intent (including an
     * explicit cleared/null). For the remaining questions, Property value overrides any
     * Phoenix default; when the Property field is blank, the Phoenix default is preserved
     * (fillupAnswerToQuestions only assigns when the SObject field has a non-null value).
     * Never calls Fenris — Fenris runs only when the user clicks the explicit lookup
     * button in the confirmation modal (Phase 3).
     */
    public static void prepopulateHomeQuestions(
        Quote_Request__c qr,
        List<RI_RMQuestionWrapper> questions,
        Set<String> jsonResolvedIds
    ) {
        if (qr == null || questions == null || questions.isEmpty()) {
            return;
        }
        RI_LineOfBusinessType lob;
        try {
            lob = RI_LineOfBusinessType.valueOf(qr.Line_of_Business_Type__c);
        } catch (Exception e) {
            return;
        }
        if (lob != RI_LineOfBusinessType.HOME && lob != RI_LineOfBusinessType.FLOOD) {
            return;
        }

        // Filter out anything already resolved from JSON — JSON wins over Property regardless of value.
        List<RI_RMQuestionWrapper> toFill = new List<RI_RMQuestionWrapper>();
        for (RI_RMQuestionWrapper q : questions) {
            if (q == null) {
                continue;
            }
            if (jsonResolvedIds != null && q.questionId != null && jsonResolvedIds.contains(q.questionId)) {
                continue;
            }
            toFill.add(q);
        }
        if (toFill.isEmpty()) {
            return;
        }

        List<String> propertyFields = collectPropertyFields(toFill);
        if (propertyFields.isEmpty()) {
            // No remaining question in this category maps to Property__c — nothing to do.
            return;
        }

        Property__c property = resolvePropertyForQuote(qr, propertyFields);
        if (property == null) {
            return;
        }
        // fillBlanksOnly=false: Property value overrides Phoenix default when Property has one.
        fillupAnswerToQuestions(property, toFill, false);
    }

    /**
     * Parties prefill entry point.
     * Fills any question whose Quote_Field_Definition__mdt maps it to the Contact object
     * (sObject_Source__c = Contact) from the Account's primary Contact
     * (IsPrimaryContact__c = true). Resolution: Quote_Request → Policy → Account → primary Contact.
     *
     * Driven entirely by sourceObjectType so future Contact-mapped fields/records work with no
     * code change — and it self-limits to Contact-sourced questions, so it no-ops on categories
     * that have none. Priority: JSON (key present) > Contact > Phoenix default. Questions already
     * resolved from JSON_Payload__c are passed in via jsonResolvedIds and skipped.
     *
     * No-ops (leaving Phoenix defaults intact) when the policy has no Account, no question in the
     * set is Contact-sourced, or the Account has no primary Contact.
     */
    public static void prepopulateContactQuestions(
        Quote_Request__c qr,
        List<RI_RMQuestionWrapper> questions,
        Set<String> jsonResolvedIds
    ) {
        if (qr == null || questions == null || questions.isEmpty()) {
            return;
        }
        Id accountId = qr.Policy__r != null ? qr.Policy__r.VRNA__Account__c : null;
        if (accountId == null) {
            return;
        }

        // Skip anything already resolved from JSON — JSON reflects user intent and wins over Contact.
        List<RI_RMQuestionWrapper> toFill = new List<RI_RMQuestionWrapper>();
        for (RI_RMQuestionWrapper q : questions) {
            if (q == null) {
                continue;
            }
            if (jsonResolvedIds != null && q.questionId != null && jsonResolvedIds.contains(q.questionId)) {
                continue;
            }
            toFill.add(q);
        }
        if (toFill.isEmpty()) {
            return;
        }

        List<String> contactFields = collectContactFields(toFill);
        if (contactFields.isEmpty()) {
            // No remaining question in this set maps to Contact — nothing to do.
            return;
        }

        List<Contact> primary = RI_ContactSelector.getPrimaryContactForAccount(contactFields, accountId);
        if (primary.isEmpty()) {
            // No IsPrimaryContact__c=true Contact — party prefill from Contact is not applicable.
            return;
        }

        // fillBlanksOnly=false: Contact value overrides Phoenix default (JSON already filtered out).
        fillupAnswerToQuestions(primary[0], toFill, false);
    }

    /**
     * Looks up an enriched Property__c for the quote without hitting Fenris.
     * Address-lookup priority (first non-blank wins for each field):
     *   1. Explicit Quote_Request__c.Property__c link, if set and Lookup_Source__c is non-blank.
     *   2. QR.Property__r address (if Property__c already links to a record).
     *   3. Policy Risk Address — authoritative for what we're actually quoting.
     *   4. Account shipping address — last-resort fallback for accounts with no
     *      Risk Address on the Policy.
     * Returns null if no enriched record exists — the caller should not trigger Fenris.
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    public static Property__c resolvePropertyForQuote(Quote_Request__c qr, List<String> propertyFields) {
        if (qr == null) {
            return null;
        }

        if (qr.Property__c != null) {
            List<Property__c> linked = RI_PropertySelector.getPropertyByIds(
                propertyFields,
                new List<Id>{ qr.Property__c }
            );
            if (!linked.isEmpty() && String.isNotBlank(linked[0].Lookup_Source__c)) {
                return linked[0];
            }
        }

        Id accountId = qr.Policy__r != null ? qr.Policy__r.VRNA__Account__c : null;
        if (accountId == null) {
            return null;
        }

        String street;
        String postal;
        String state;

        // 1. Property linked on QR (user may have picked a specific one).
        if (qr.Property__r != null) {
            street = qr.Property__r.Property_Street__c;
            postal = qr.Property__r.Property_Postal_Code__c;
            state = qr.Property__r.Property_State__c;
        }

        // 2. Policy's Risk Address — this is what the quote is actually for.
        //    Fill any blanks before falling through to Account shipping so an
        //    address change on the Policy is respected, even when the Account's
        //    shipping address still points to the old location.
        if (qr.Policy__r != null) {
            if (String.isBlank(street)) {
                street = qr.Policy__r.Risk_Address__Street__s;
            }
            if (String.isBlank(postal)) {
                postal = qr.Policy__r.Risk_Address__PostalCode__s;
            }
            if (String.isBlank(state)) {
                state = qr.Policy__r.Risk_Address__StateCode__s;
            }
        }

        // 3. Account shipping — last-resort fallback.
        if (String.isBlank(street) || String.isBlank(postal) || String.isBlank(state)) {
            if (!Account.SObjectType.getDescribe().isAccessible()) {
                return null;
            }
            List<Account> accounts = [
                SELECT Id, ShippingStreet, ShippingPostalCode, ShippingStateCode
                FROM Account
                WHERE Id = :accountId
                LIMIT 1
            ];
            if (accounts.isEmpty()) {
                return null;
            }
            if (String.isBlank(street)) {
                street = accounts[0].ShippingStreet;
            }
            if (String.isBlank(postal)) {
                postal = accounts[0].ShippingPostalCode;
            }
            if (String.isBlank(state)) {
                state = accounts[0].ShippingStateCode;
            }
        }

        if (String.isBlank(street) || String.isBlank(postal) || String.isBlank(state)) {
            return null;
        }

        // Unique_Key__c formula: SUBSTITUTE(Street + Postal + State, ' ', '')
        String uniqueKey = (street + postal + state).replace(' ', '');
        List<Property__c> matches = RI_PropertySelector.getPropertiesForUniqueKey(propertyFields, uniqueKey, accountId);
        for (Property__c p : matches) {
            if (String.isNotBlank(p.Lookup_Source__c)) {
                return p;
            }
        }
        return null;
    }

    /**
     * Auto chip-pick follow-up parity.
     * When a user picks a Vehicle__c/Driver__c chip for the parent entry, follow-ups
     * fetched afterwards should inherit that same asset's values. Uses the same
     * getAssetByAssetId helper as the chip flow, plus fillBlanksOnly=true so JSON-stored
     * edits or Property prefill (which ran first) aren't clobbered.
     */
    public static void prepopulateFromAsset(
        Quote_Request__c qr,
        List<RI_RMQuestionWrapper> questions,
        String assetId,
        Set<String> jsonResolvedIds
    ) {
        if (qr == null || questions == null || questions.isEmpty() || String.isBlank(assetId)) {
            return;
        }
        sObject asset = getAssetByAssetId(qr, assetId);
        if (asset == null) {
            return;
        }
        List<RI_RMQuestionWrapper> toFill = new List<RI_RMQuestionWrapper>();
        for (RI_RMQuestionWrapper q : questions) {
            if (q == null) {
                continue;
            }
            if (jsonResolvedIds != null && q.questionId != null && jsonResolvedIds.contains(q.questionId)) {
                continue;
            }
            toFill.add(q);
        }
        if (toFill.isEmpty()) {
            return;
        }
        fillupAnswerToQuestions(asset, toFill, true);
    }

    /**
     * Extracts unique Property__c field names referenced by the question list.
     * Used to fetch exactly the fields that the current category will prefill.
     *
     * Guards against two metadata quirks:
     * 1. Address-input questions (e.g. HOME_insured_address) map SF_Field__c to the
     *    compound 'Address' sentinel — not a real column. Their data is extracted at
     *    runtime via addressPrefix + RI_AddressHelpers.pullAddressFromObjectWithPrefix,
     *    which reads the prefixed fields already included in RI_PropertySelector.fieldList.
     *    So we skip address-type questions entirely.
     * 2. Any other field name that doesn't exist on Property__c is filtered via describe
     *    so the SOQL never references a non-column.
     */
    private static List<String> collectPropertyFields(List<RI_RMQuestionWrapper> questions) {
        Set<String> fields = new Set<String>();
        Map<String, Schema.SObjectField> propertyFieldMap = Schema.SObjectType.Property__c.fields.getMap();

        for (RI_RMQuestionWrapper q : questions) {
            if (q == null) {
                continue;
            }
            if (q.inputType != null && q.inputType.equalsIgnoreCase('address')) {
                continue;
            }
            if (q.sourceObjectType == 'Property__c' && isRealField(q.sfObjectFieldSource, propertyFieldMap)) {
                fields.add(q.sfObjectFieldSource);
            }
            if (q.secondaryObjectType == 'Property__c' && isRealField(q.secondaryFieldSource, propertyFieldMap)) {
                fields.add(q.secondaryFieldSource);
            }
        }
        return new List<String>(fields);
    }

    private static Boolean isRealField(String fieldName, Map<String, Schema.SObjectField> fieldMap) {
        return String.isNotBlank(fieldName) && fieldMap.containsKey(fieldName.toLowerCase());
    }

    /**
     * Extracts unique Contact field names referenced by the question list (primary source only).
     * Mirrors collectPropertyFields:
     * 1. Skips address-input questions — their compound data is handled via addressPrefix at
     *    runtime, not as a direct column. (Address is currently Property-sourced and out of scope
     *    for Contact prefill anyway.)
     * 2. Filters any field name that doesn't exist on Contact via describe, so the SOQL never
     *    references a non-column.
     * Only the primary sfObjectFieldSource is collected — the Account secondary source is
     * intentionally ignored (Contact-only prefill).
     */
    private static List<String> collectContactFields(List<RI_RMQuestionWrapper> questions) {
        Set<String> fields = new Set<String>();
        Map<String, Schema.SObjectField> contactFieldMap = Schema.SObjectType.Contact.fields.getMap();

        for (RI_RMQuestionWrapper q : questions) {
            if (q == null) {
                continue;
            }
            if (q.inputType != null && q.inputType.equalsIgnoreCase('address')) {
                continue;
            }
            if (q.sourceObjectType == 'Contact' && isRealField(q.sfObjectFieldSource, contactFieldMap)) {
                fields.add(q.sfObjectFieldSource);
            }
        }
        return new List<String>(fields);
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
