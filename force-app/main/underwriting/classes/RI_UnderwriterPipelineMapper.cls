/**
 * @description Mapper class for Underwriting_Submission__c records.
 * Extracted from RI_UnderwriterPipelineUtil to reduce complexity.
 */
public class RI_UnderwriterPipelineMapper {
    /**
     * @description
     *   Maps a list of Underwriting_Submission__c records to a list of maps for LWC consumption.
     * @param records List of Underwriting_Submission__c records.
     * @return List of maps representing pipeline records.
     */
    public static List<Map<String, Object>> mapResults(List<Underwriting_Submission__c> records) {
        if (records == null) {
            return new List<Map<String, Object>>();
        }

        List<Map<String, Object>> result = new List<Map<String, Object>>();
        for (Underwriting_Submission__c rec : records) {
            result.add(mapSingleRecord(rec));
        }
        return result;
    }

    /**
     * @description
     *   Maps a single Underwriting_Submission__c record to a map for LWC consumption.
     *   @param rec The Underwriting_Submission__c record to map.
     *   @return Map representing the pipeline record.
     */
    public static Map<String, Object> mapSingleRecord(Underwriting_Submission__c rec) {
        Map<String, Object> result = new Map<String, Object>{
            'Id' => rec.Id,
            'Name' => rec.Name,
            'Status__c' => rec.Status__c
        };

        // Add policy-related fields
        result.putAll(mapPolicyFields(rec));

        // Add user-related fields
        result.putAll(mapUserFields(rec));

        return result;
    }

    /**
     * @description
     *   Maps policy-related fields from the record.
     *   @param rec The Underwriting_Submission__c record.
     *   @return Map of policy-related fields.
     */
    private static Map<String, Object> mapPolicyFields(Underwriting_Submission__c rec) {
        Map<String, Object> policyFields = new Map<String, Object>();

        if (rec.Policy__r != null) {
            policyFields.put('policyName', rec.Policy__r.Name);
            policyFields.put('lob', rec.Policy__r.VRNA__Policy_Type__c);
            policyFields.put('riskState', rec.Policy__r.VRNA__Policy_Issuing_State_picklist__c);
            policyFields.put('targetPremium', rec.Policy__r.VRNA__Target_Premium__c);
            policyFields.put('Effective_Date__c', rec.Policy__r.VRNA__Effective_Date__c);
            policyFields.put('expirationDate', rec.Policy__r.VRNA__Expiration_Date__c);

            // Add account-related fields
            policyFields.putAll(mapAccountFields(rec.Policy__r));
        } else {
            // Set default values when policy is null
            policyFields.putAll(getDefaultPolicyFields());
        }

        return policyFields;
    }

    /**
     * @description
     *   Maps account-related fields from the policy record.
     *   @param policy The Policy__r record.
     *   @return Map of account-related fields.
     */
    private static Map<String, Object> mapAccountFields(VRNA__Policy__c policy) {
        Map<String, Object> accountFields = new Map<String, Object>();

        if (policy.VRNA__Account__r != null) {
            accountFields.put('accountName', policy.VRNA__Account__r.Name);
            accountFields.put('accountId', policy.VRNA__Account__r.Id);
            accountFields.put('industry', getIndustryTitle(policy.VRNA__Account__r));
        } else {
            accountFields.putAll(getDefaultAccountFields());
        }

        return accountFields;
    }

    /**
     * @description
     *   Maps user-related fields from the record.
     *   @param rec The Underwriting_Submission__c record.
     *   @return Map of user-related fields.
     */
    private static Map<String, Object> mapUserFields(Underwriting_Submission__c rec) {
        Map<String, Object> userFields = new Map<String, Object>();

        userFields.put('submitterName', rec.Submitted_By__r != null ? rec.Submitted_By__r.Name : '');
        userFields.put('ownerName', rec.Owner != null ? rec.Owner.Name : '');

        return userFields;
    }

    /**
     * @description
     *   Gets the industry title from the account record.
     *   @param account The Account__r record.
     *   @return The industry title or empty string.
     */
    private static String getIndustryTitle(Account account) {
        if (account.Business_NAICS_Code__r != null) {
            return account.Business_NAICS_Code__r.Industry_Title__c;
        }
        return '';
    }

    /**
     * @description
     *   Returns default policy fields when policy is null.
     *   @return Map of default policy fields.
     */
    private static Map<String, Object> getDefaultPolicyFields() {
        return new Map<String, Object>{
            'policyName' => '',
            'lob' => '',
            'riskState' => '',
            'targetPremium' => null,
            'Effective_Date__c' => null,
            'expirationDate' => null,
            'accountName' => '',
            'accountId' => '',
            'industry' => ''
        };
    }

    /**
     * @description
     *   Returns default account fields when account is null.
     *   @return Map of default account fields.
     */
    private static Map<String, Object> getDefaultAccountFields() {
        return new Map<String, Object>{ 'accountName' => '', 'accountId' => '', 'industry' => '' };
    }
}
