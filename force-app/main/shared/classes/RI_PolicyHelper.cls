/**
 * @description       : Helper class for Policy operations including cloning and date adjustments
 * @author            : Sumee
 * @group             :
 * @last modified on  : 01-27-2026
 * @last modified by  : Ranjan Koirala
 **/
@SuppressWarnings('PMD.ApexCRUDViolation')
@TestVisible
public with sharing class RI_PolicyHelper {
    public static final String WRITTEN_COMMERCIAL = 'Written_P_and_C';
    public static final String REMARKET_COMMERCIAL = 'Remarket_P_C';
    public static final String WRITTEN_COMMERCIAL_LOB = 'Written_CL_PL_LOB';
    public static final String REMARKET_COMMERCIAL_LOB = 'Remarket_P_C_LOB';
    public static final String WRITTEN_PL_LOB = 'Written_PL_LOB';
    public static final String REMARKET_PL_LOB = 'Remarket_PL_LOB';
    public static final String WRITTEN_BENIFITS = 'Written_Benefits';
    public static final String REMARKET_BENEFITS = 'Remarket_Basic_Benefits';
    public static final String WRITTEN_PL = 'Written_PL';
    public static final String REMARKET_PL = 'Remarket_PL';
    public static final String PROSPECTIVE_PL = 'Prospective_PL';
    public static final String PROSPECTIVE_COMMERCIAL = 'Prospective_P_C';
    public static final String PROSPECTIVE_PL_LOB = 'Prospective_PL_LOB';
    public static final String PROSPECTIVE_COMMERCIAL_LOB = 'Prospective_P_C_LOB';
    public static final String PROSPECTIVE_BENEFITS = 'Prospective_Basic_Benefits';

    private static final Map<String, RecordTypeInfo> POLICY_RECORD_TYPE_INFOS = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName();
    public static final Map<String, Id> PL_TO_RTID = new Map<String, Id>{
        REMARKET_COMMERCIAL => POLICY_RECORD_TYPE_INFOS.get(REMARKET_COMMERCIAL).getRecordTypeId(),
        WRITTEN_COMMERCIAL => POLICY_RECORD_TYPE_INFOS.get(WRITTEN_COMMERCIAL).getRecordTypeId(),
        REMARKET_PL => POLICY_RECORD_TYPE_INFOS.get(REMARKET_PL).getRecordTypeId(),
        WRITTEN_PL => POLICY_RECORD_TYPE_INFOS.get(WRITTEN_PL).getRecordTypeId(),
        REMARKET_COMMERCIAL_LOB => POLICY_RECORD_TYPE_INFOS.get(REMARKET_COMMERCIAL_LOB).getRecordTypeId(),
        WRITTEN_COMMERCIAL_LOB => POLICY_RECORD_TYPE_INFOS.get(WRITTEN_COMMERCIAL_LOB).getRecordTypeId(),
        REMARKET_PL_LOB => POLICY_RECORD_TYPE_INFOS.get(REMARKET_PL_LOB).getRecordTypeId(),
        WRITTEN_PL_LOB => POLICY_RECORD_TYPE_INFOS.get(WRITTEN_PL_LOB).getRecordTypeId(),
        REMARKET_BENEFITS => POLICY_RECORD_TYPE_INFOS.get(REMARKET_BENEFITS).getRecordTypeId(),
        WRITTEN_BENIFITS => POLICY_RECORD_TYPE_INFOS.get(WRITTEN_BENIFITS).getRecordTypeId(),
        PROSPECTIVE_PL => POLICY_RECORD_TYPE_INFOS.get(PROSPECTIVE_PL).getRecordTypeId(),
        PROSPECTIVE_COMMERCIAL => POLICY_RECORD_TYPE_INFOS.get(PROSPECTIVE_COMMERCIAL).getRecordTypeId(),
        PROSPECTIVE_PL_LOB => POLICY_RECORD_TYPE_INFOS.get(PROSPECTIVE_PL_LOB).getRecordTypeId(),
        PROSPECTIVE_COMMERCIAL_LOB => POLICY_RECORD_TYPE_INFOS.get(PROSPECTIVE_COMMERCIAL_LOB).getRecordTypeId(),
        PROSPECTIVE_BENEFITS => POLICY_RECORD_TYPE_INFOS.get(PROSPECTIVE_BENEFITS).getRecordTypeId()
    };

    private static final Map<Id, Id> WRITTEN_TO_REMARKET_RT_MAP = new Map<Id, Id>{
        PL_TO_RTID.get(WRITTEN_COMMERCIAL) => PL_TO_RTID.get(REMARKET_COMMERCIAL),
        PL_TO_RTID.get(WRITTEN_PL) => PL_TO_RTID.get(REMARKET_PL),
        PL_TO_RTID.get(WRITTEN_COMMERCIAL_LOB) => PL_TO_RTID.get(REMARKET_COMMERCIAL_LOB),
        PL_TO_RTID.get(WRITTEN_PL_LOB) => PL_TO_RTID.get(REMARKET_PL_LOB),
        PL_TO_RTID.get(WRITTEN_BENIFITS) => PL_TO_RTID.get(REMARKET_BENEFITS)
    };

    public static final Map<String, Id> SOURCE_TO_PROSPECTIVE_RT_MAP = new Map<String, Id>{
        WRITTEN_PL => PL_TO_RTID.get(PROSPECTIVE_PL),
        WRITTEN_COMMERCIAL => PL_TO_RTID.get(PROSPECTIVE_COMMERCIAL),
        WRITTEN_PL_LOB => PL_TO_RTID.get(PROSPECTIVE_PL_LOB),
        WRITTEN_COMMERCIAL_LOB => PL_TO_RTID.get(PROSPECTIVE_COMMERCIAL_LOB),
        WRITTEN_BENIFITS => PL_TO_RTID.get(PROSPECTIVE_BENEFITS),
        REMARKET_PL => PL_TO_RTID.get(PROSPECTIVE_PL),
        REMARKET_COMMERCIAL => PL_TO_RTID.get(PROSPECTIVE_COMMERCIAL),
        REMARKET_PL_LOB => PL_TO_RTID.get(PROSPECTIVE_PL_LOB),
        REMARKET_COMMERCIAL_LOB => PL_TO_RTID.get(PROSPECTIVE_COMMERCIAL_LOB),
        REMARKET_BENEFITS => PL_TO_RTID.get(PROSPECTIVE_BENEFITS),
        PROSPECTIVE_PL => PL_TO_RTID.get(PROSPECTIVE_PL),
        PROSPECTIVE_COMMERCIAL => PL_TO_RTID.get(PROSPECTIVE_COMMERCIAL),
        PROSPECTIVE_PL_LOB => PL_TO_RTID.get(PROSPECTIVE_PL_LOB),
        PROSPECTIVE_COMMERCIAL_LOB => PL_TO_RTID.get(PROSPECTIVE_COMMERCIAL_LOB),
        PROSPECTIVE_BENEFITS => PL_TO_RTID.get(PROSPECTIVE_BENEFITS)
    };

    private static final Integer MAX_NAME_LENGTH = 80;

    /**
     * @description Clones a policy for remarket with appropriate record type mapping and date adjustments
     * @param originalPolicy The original policy to clone
     * @return VRNA__Policy__c The cloned policy configured for remarket
     */
    public static VRNA__Policy__c getPolicyClonedForRemarket(VRNA__Policy__c originalPolicy) {
        VRNA__Policy__c clonedPolicy = originalPolicy.clone(false, true, false, false);
        clonedPolicy.RecordTypeId = WRITTEN_TO_REMARKET_RT_MAP.get(originalPolicy.RecordTypeId);
        clonedPolicy.VRNA__Effective_Date__c = originalPolicy.VRNA__Expiration_Date__c;

        if (originalPolicy.VRNA__Effective_Date__c != null && originalPolicy.VRNA__Expiration_Date__c != null) {
            Date expiryDate = adjustClonedPolicyExpiration(
                originalPolicy.VRNA__Effective_Date__c,
                originalPolicy.VRNA__Expiration_Date__c
            );
            clonedPolicy.VRNA__Expiration_Date__c = expiryDate;
            clonedPolicy.Name = buildPolicyName(
                originalPolicy.VRNA__First_Named_Insured__c,
                originalPolicy.VRNA__Policy_Type__c,
                expiryDate
            );
        }

        clonedPolicy.VRNA__Prior_Expired_Policy__c = originalPolicy.Id;
        clonedPolicy.VRNA__Prior_Policy_Expiration_Date__c = null;
        clonedPolicy.OwnerId = originalPolicy.OwnerId;
        clonedPolicy.VRNA__Status__c = 'Renewal Prep';
        clonedPolicy.VRNA__Policy_Issuing_State_picklist__c = originalPolicy.VRNA__Policy_Issuing_State_picklist__c;
        clonedPolicy.VRNA__Department__c = originalPolicy.VRNA__Department__c;
        clonedPolicy.VRNA__Package_Type__c = originalPolicy.VRNA__Package_Type__c;
        clonedPolicy.VRNA__Agency_Business_Type__c = 'Renewal';
        clonedPolicy.VRNA__Carrier_Business_Type__c = 'Renewal';
        clonedPolicy.VRNA__Billing_Company__c = originalPolicy.VRNA__Billing_Company__c;
        clonedPolicy.VRNA__Billing_Frequency__c = originalPolicy.VRNA__Billing_Frequency__c;
        clonedPolicy.VRNA__Billing_Type__c = originalPolicy.VRNA__Billing_Type__c;
        clonedPolicy.Lookup_Source__c = null;

        return clonedPolicy;
    }

    /**
     * @description Clones a policy for winback with appropriate Prospective record type mapping
     * @param originalPolicy The original policy to clone
     * @param nextXDate The next X-date string to set on the winback policy (nullable)
     * @return VRNA__Policy__c The cloned policy configured as a winback prospect
     */
    public static VRNA__Policy__c getPolicyClonedForWinback(VRNA__Policy__c originalPolicy, String nextXDate) {
        return getPolicyClonedForWinback(originalPolicy, nextXDate, null);
    }

    /**
     * @description Clones a policy for winback; optional package LOB parent links the clone under a new package-parent winback
     * @param originalPolicy The original policy to clone
     * @param nextXDate The next X-date string to set on the winback policy (nullable)
     * @param lobsParentWinbackId When set, clone is a Package LOB child of this prospective parent
     * @return VRNA__Policy__c The cloned policy configured as a winback prospect
     */
    public static VRNA__Policy__c getPolicyClonedForWinback(
        VRNA__Policy__c originalPolicy,
        String nextXDate,
        Id lobsParentWinbackId
    ) {
        VRNA__Policy__c winbackPolicy = new VRNA__Policy__c();

        // Set Prospective record type
        String sourceRtDevName = originalPolicy.RecordType.DeveloperName;
        Id prospectiveRtId = SOURCE_TO_PROSPECTIVE_RT_MAP.get(sourceRtDevName);
        if (prospectiveRtId != null) {
            winbackPolicy.RecordTypeId = prospectiveRtId;
        }

        // Winback-specific fields
        winbackPolicy.Policy_Identifier_Tag__c = 'Winback';
        winbackPolicy.NB_Policy_Follow_Up_Reason__c = 'Win-Back Follow-Up';
        winbackPolicy.VRNA__Status__c = 'Pre-Qualification';

        if (String.isNotBlank(nextXDate)) {
            winbackPolicy.VRNA__Next_X_Date__c = Date.valueOf(nextXDate);
            winbackPolicy.NB_Policy_Follow_Up_Date__c = Date.valueOf(nextXDate);
        }

        // Copy only required fields from original policy
        winbackPolicy.VRNA__Policy_Type__c = originalPolicy.VRNA__Policy_Type__c;
        winbackPolicy.VRNA__Account__c = originalPolicy.VRNA__Account__c;
        winbackPolicy.VRNA__First_Named_Insured__c = originalPolicy.VRNA__First_Named_Insured__c;
        winbackPolicy.VRNA__Agency__c = originalPolicy.VRNA__Agency__c;
        winbackPolicy.VRNA__Branch__c = originalPolicy.VRNA__Branch__c;
        winbackPolicy.VRNA__Department__c = originalPolicy.VRNA__Department__c;
        if (originalPolicy.VRNA__House__c == true) {
            winbackPolicy.VRNA__House__c = true;
        } else {
            winbackPolicy.VRNA__House__c = false;
            winbackPolicy.VRNA__Primary_Producer__c = originalPolicy.VRNA__Primary_Producer__c;
            winbackPolicy.VRNA__Account_Manager__c = originalPolicy.VRNA__Account_Manager__c;
        }
        winbackPolicy.Customer_Service_Representative__c = originalPolicy.Customer_Service_Representative__c;
        winbackPolicy.VRNA__Policy_Issuing_State_picklist__c = originalPolicy.VRNA__Policy_Issuing_State_picklist__c;
        winbackPolicy.Risk_Address__Street__s = originalPolicy.Risk_Address__Street__s;
        winbackPolicy.Risk_Address__City__s = originalPolicy.Risk_Address__City__s;
        winbackPolicy.Risk_Address__StateCode__s = originalPolicy.Risk_Address__StateCode__s;
        winbackPolicy.Risk_Address__PostalCode__s = originalPolicy.Risk_Address__PostalCode__s;
        winbackPolicy.Risk_Address__CountryCode__s = originalPolicy.Risk_Address__CountryCode__s;

        String originalPackageType = originalPolicy.getPopulatedFieldsAsMap().containsKey('VRNA__Package_Type__c')
            ? (String) originalPolicy.get('VRNA__Package_Type__c')
            : null;
        if (lobsParentWinbackId != null) {
            winbackPolicy.VRNA__LOBs_Parent_Policy__c = lobsParentWinbackId;
            winbackPolicy.VRNA__Package_Type__c = 'Package LOB';
        } else if (originalPackageType == 'Package Parent') {
            winbackPolicy.VRNA__Package_Type__c = 'Package Parent';
        } else {
            winbackPolicy.VRNA__Package_Type__c = originalPackageType;
        }

        return winbackPolicy;
    }

    /**
     * @description Builds the policy name ensuring it doesn't exceed 80 characters
     * @param firstNamedInsured The first named insured value
     * @param policyType The policy type value
     * @param expiryDate The expiration date
     * @return String The formatted policy name trimmed to 80 characters if needed
     */
    private static String buildPolicyName(String firstNamedInsured, String policyType, Date expiryDate) {
        String dateString = RI_Utils.convertDateToStringDDMMYYYY(expiryDate);
        String safePolicyType = policyType != null ? policyType : '';
        String safeFirstNamedInsured = firstNamedInsured != null ? firstNamedInsured : '';
        String fixedPart = ' - ' + safePolicyType + ' Exp: ' + dateString;
        Integer maxFirstNamedInsuredLength = MAX_NAME_LENGTH - fixedPart.length();

        if (maxFirstNamedInsuredLength > 0 && safeFirstNamedInsured.length() > maxFirstNamedInsuredLength) {
            safeFirstNamedInsured = safeFirstNamedInsured.substring(0, maxFirstNamedInsuredLength);
        } else if (maxFirstNamedInsuredLength <= 0) {
            safeFirstNamedInsured = '';
        }

        String finalName = safeFirstNamedInsured + fixedPart;
        return finalName.length() > MAX_NAME_LENGTH ? finalName.substring(0, MAX_NAME_LENGTH) : finalName;
    }

    /**
     * @description Adjusts the expiration date for a cloned policy based on original effective and expiration dates
     * @param originalEffectiveDate The original effective date
     * @param originalExpirationDate The original expiration date
     * @return Date The adjusted expiration date for the cloned policy
     */
    private static Date adjustClonedPolicyExpiration(Date originalEffectiveDate, Date originalExpirationDate) {
        Integer totalMonths = originalEffectiveDate.monthsBetween(originalExpirationDate);
        if (originalExpirationDate.day() > originalEffectiveDate.day()) {
            totalMonths++;
        }
        return originalExpirationDate.addMonths(totalMonths);
    }

    /**
     * @description Determines the effective date for a quote request, defaulting to current time if past
     * @param quoteRequest The quote request to determine effective date for
     * @return Long The effective date as epoch timestamp
     */
    public static Long determineEffectiveDate(Quote_Request__c quoteRequest) {
        Date effectiveDate = quoteRequest.Policy__r.VRNA__Effective_Date__c;
        if (RI_Utils.isPastDate(effectiveDate)) {
            Logger.debug('Effective Date is in Past Defaulting to Now for transactionId ' + quoteRequest.Id);
            return RI_Utils.epochLongNow();
        }
        return RI_Utils.convertDateStringToEpochLong(String.valueOf(effectiveDate));
    }

    /**
     * @description Checks if policy effective date is in the past and updates it to current date if needed
     * @param policyId The ID of the policy to check and potentially update
     */
    public static void checkIfEffectiveDateIsPastThenUpdateToNow(Id policyId) {
        VRNA__Policy__c policy = [SELECT Id, VRNA__Effective_Date__c FROM VRNA__Policy__c WHERE Id = :policyId];
        Date effectiveDate = policy.VRNA__Effective_Date__c;
        if (RI_Utils.isPastDate(effectiveDate)) {
            policy.VRNA__Effective_Date__c = Date.today();
            try {
                update policy;
            } catch (Exception e) {
                Logger.error(e.getMessage(), e);
                Logger.saveLog();
                throw new AuraHandledException(e.getMessage());
            }
        }
    }
}
