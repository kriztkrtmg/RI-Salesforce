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

    // Business classification values for policy NB/Rewrite/Renewal determination
    public static final String BUSINESS_CLASS_NEW_BUSINESS = 'New Business';
    public static final String BUSINESS_CLASS_REWRITE = 'Rewrite';
    public static final String BUSINESS_CLASS_RENEWAL = 'Renewal';

    /**
     * @description Determines a policy's business classification (New Business / Rewrite / Renewal)
     *              from stable, on-record fields so it can be evaluated reliably at runtime,
     *              independent of the after-save/async flows that set VRNA__Agency_Business_Type__c.
     *              Logic:
     *                - No prior expired policy shell        => New Business
     *                - Has prior + issuing carrier changed  => Rewrite
     *                - Has prior + same carrier (fallback)   => Renewal
     * @param policyId The Id of the VRNA__Policy__c record
     * @return 'New Business', 'Rewrite', 'Renewal', or null if the policy cannot be found
     */
    public static String getBusinessClassification(Id policyId) {
        if (policyId == null) {
            return null;
        }
        List<VRNA__Policy__c> policies = [
            SELECT
                Id,
                VRNA__Prior_Expired_Policy__c,
                VRNA__Issuing_Carrier__c,
                VRNA__Prior_Expired_Policy__r.VRNA__Issuing_Carrier__c
            FROM VRNA__Policy__c
            WHERE Id = :policyId
            LIMIT 1
        ];
        if (policies.isEmpty()) {
            return null;
        }
        return getBusinessClassification(policies[0]);
    }

    /**
     * @description Classifies using live, caller-supplied prior-policy and current-carrier values
     *              (e.g. from an LWC). The prior policy's own issuing carrier is resolved from the
     *              database, keyed by the supplied prior id. This lets the classification re-evaluate
     *              the moment EITHER the prior policy lookup OR the current carrier changes in the UI,
     *              without depending on the current record's stored (possibly cached) values.
     *              Logic mirrors getBusinessClassification(VRNA__Policy__c):
     *                - No prior policy id                       => New Business
     *                - Prior + current carrier != prior carrier => Rewrite
     *                - Prior + same carrier (fallback)           => Renewal
     * @param priorExpiredPolicyId The policy's prior expired policy Id (null when none)
     * @param currentIssuingCarrierId The policy's current issuing carrier Id
     * @return 'New Business', 'Rewrite', or 'Renewal'
     */
    public static String getBusinessClassification(Id priorExpiredPolicyId, Id currentIssuingCarrierId) {
        // No prior policy shell -> treat as New Business
        if (priorExpiredPolicyId == null) {
            return BUSINESS_CLASS_NEW_BUSINESS;
        }
        // Resolve the prior policy's issuing carrier for comparison
        Id priorCarrierId = null;
        List<VRNA__Policy__c> priors = [
            SELECT VRNA__Issuing_Carrier__c
            FROM VRNA__Policy__c
            WHERE Id = :priorExpiredPolicyId
            LIMIT 1
        ];
        if (!priors.isEmpty()) {
            priorCarrierId = priors[0].VRNA__Issuing_Carrier__c;
        }
        // Has a prior shell: a changed (and populated) issuing carrier marks a Rewrite
        if (currentIssuingCarrierId != null && currentIssuingCarrierId != priorCarrierId) {
            return BUSINESS_CLASS_REWRITE;
        }
        // Otherwise it is a straight Renewal
        return BUSINESS_CLASS_RENEWAL;
    }

    /**
     * @description Overload that classifies an already-queried policy. The record must include
     *              VRNA__Prior_Expired_Policy__c, VRNA__Issuing_Carrier__c and the prior policy's
     *              VRNA__Issuing_Carrier__c for an accurate result.
     * @param policy The VRNA__Policy__c record
     * @return 'New Business', 'Rewrite', 'Renewal', or null if policy is null
     */
    public static String getBusinessClassification(VRNA__Policy__c policy) {
        if (policy == null) {
            return null;
        }
        // No prior policy shell -> treat as New Business
        if (policy.VRNA__Prior_Expired_Policy__c == null) {
            return BUSINESS_CLASS_NEW_BUSINESS;
        }
        // Has a prior shell: a changed (and populated) issuing carrier marks a Rewrite
        Id currentCarrier = policy.VRNA__Issuing_Carrier__c;
        Id priorCarrier = policy.VRNA__Prior_Expired_Policy__r != null
            ? policy.VRNA__Prior_Expired_Policy__r.VRNA__Issuing_Carrier__c
            : null;
        if (currentCarrier != null && currentCarrier != priorCarrier) {
            return BUSINESS_CLASS_REWRITE;
        }
        // Otherwise it is a straight Renewal
        return BUSINESS_CLASS_RENEWAL;
    }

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
