/**
 * @description Helper class for policy creation and management logic
 * @author Salesforce Developer
 * @date 2025
 */
public with sharing class RI_QuickSubmissionPolicyHelper {
    /**
     * @description Creates Policy record based on payload data
     * @param policyData - PolicyDetails containing all form data
     * @param account - Account record to create the policy for
     * @param department - Department of the policy
     * @return VRNA__Policy__c - Policy record with mapped fields
     */
    public static VRNA__Policy__c createPolicy(
        RI_QuickSubmissionCAOPayload.PolicyDetails policyData,
        Account account,
        String department
    ) {
        if (account == null || String.isBlank(account.Id)) {
            return null;
        }

        VRNA__Policy__c policy = new VRNA__Policy__c();
        populatePolicyData(policy, policyData, account);
        handlePolicyInsertOrUpdate(policy, department);
        return policy;
    }

    /**
     * @description Handles policy insert or update operations
     * @param policy - Policy record to insert or update
     * @param department - Department of the policy
     */
    private static void handlePolicyInsertOrUpdate(VRNA__Policy__c policy, String department) {
        if (Schema.sObjectType.VRNA__Policy__c.isCreateable() && policy.Id == null) {
            setPolicyDefaults(policy, department);
            insert policy;
        } else if (Schema.sObjectType.VRNA__Policy__c.isUpdateable() && policy.Id != null) {
            update policy;
        }
    }

    /**
     * @description Sets default values for new policies
     * @param policy - Policy record to set defaults on
     * @param department - Department of the policy
     */
    private static void setPolicyDefaults(VRNA__Policy__c policy, String department) {
        policy.VRNA__Status__c = 'Proposal';
        policy.Approval_Status__c = 'Approved';
        policy.VRNA__Department__c = department;
        policy.RecordTypeId = getRecordTypeId(department);
        policy.VRNA__Primary_Producer__c = UserInfo.getUserId();
        policy.Creation_Source__c = 'Quick_Submission';
    }

    /**
     * @description Gets record type ID based on department
     * @param department - Department (Commercial/Personal)
     * @return Id - Record type ID
     */
    private static Id getRecordTypeId(String department) {
        return department == 'Commercial'
            ? RI_Utils.getRecordTypeIdByDevName('VRNA__Policy__c', 'Prospective_P_C')
            : RI_Utils.getRecordTypeIdByDevName('VRNA__Policy__c', 'Prospective_PL');
    }

    /**
     * @description Populates policy data from payload and account
     * @param policy - Policy record to populate
     * @param policyData - Policy details from payload
     * @param account - Account record
     */
    private static void populatePolicyData(
        VRNA__Policy__c policy,
        RI_QuickSubmissionCAOPayload.PolicyDetails policyData,
        Account account
    ) {
        setBasicPolicyFields(policy, policyData, account);
        setPolicyDates(policy, policyData);
        setPolicyFinancials(policy, policyData);
        setPolicyRelationships(policy, account, policyData);
    }

    /**
     * @description Sets basic policy fields
     * @param policy - Policy record
     * @param policyData - Policy details from payload
     * @param account - Account record
     */
    private static void setBasicPolicyFields(
        VRNA__Policy__c policy,
        RI_QuickSubmissionCAOPayload.PolicyDetails policyData,
        Account account
    ) {
        policy.VRNA__Account__c = account.Id;
        policy.VRNA__Policy_Type__c = policyData.policyCoverageType;
        policy.VRNA__Policy_Number__c = policyData.policyNumber;
        policy.VRNA__Issuing_Carrier__c = policyData.carrier;
        policy.VRNA__Agency_Code__c = policyData.agencyCode;
        if (String.isNotBlank(policyData.policyId)) {
            policy.Id = policyData.policyId;
        }
        policy.Policy_Term__c = calculatePolicyTerm(policy.VRNA__Effective_Date__c, policy.VRNA__Expiration_Date__c);
    }

    /**
     * @description Sets policy date fields
     * @param policy - Policy record
     * @param policyData - Policy details from payload
     */
    private static void setPolicyDates(VRNA__Policy__c policy, RI_QuickSubmissionCAOPayload.PolicyDetails policyData) {
        try {
            if (String.isNotBlank(policyData.effectiveDate)) {
                policy.VRNA__Effective_Date__c = Date.valueOf(policyData.effectiveDate);
            }
            if (String.isNotBlank(policyData.expirationDate)) {
                policy.VRNA__Expiration_Date__c = Date.valueOf(policyData.expirationDate);
            }
            if (String.isNotBlank(policyData.policyBoundDate)) {
                policy.Date_Bound__c = Date.valueOf(policyData.policyBoundDate);
            }
        } catch (Exception e) {
            throw new AuraHandledException('Invalid date format. Expected a valid date. Error: ' + e.getMessage());
        }
    }

    /**
     * @description Sets policy financial fields
     * @param policy - Policy record
     * @param policyData - Policy details from payload
     */
    private static void setPolicyFinancials(
        VRNA__Policy__c policy,
        RI_QuickSubmissionCAOPayload.PolicyDetails policyData
    ) {
        if (String.isNotBlank(policyData.premium)) {
            policy.VRNA__Initial_Premium_Amount__c = Decimal.valueOf(policyData.premium);
        }
    }

    /**
     * @description Sets policy relationship fields
     * @param policy - Policy record
     * @param account - Account record
     * @param policyData - Policy details from payload
     */
    private static void setPolicyRelationships(
        VRNA__Policy__c policy,
        Account account,
        RI_QuickSubmissionCAOPayload.PolicyDetails policyData
    ) {
        if (String.isNotBlank(policyData.premium)) {
            try {
                policy.VRNA__Initial_Premium_Amount__c = Decimal.valueOf(policyData.premium);
            } catch (Exception e) {
                throw new AuraHandledException(
                    'Invalid premium format. Expected a valid decimal number. Error: ' + e.getMessage()
                );
            }
        }
        if (String.isNotBlank(account.VRNA__Account_Manager__c)) {
            policy.VRNA__Account_Manager__c = account.VRNA__Account_Manager__c;
        }
        if (String.isNotBlank(account.Customer_Service_Rep__c)) {
            policy.Customer_Service_Representative__c = account.Customer_Service_Rep__c;
        }
        if (String.isNotBlank(account.VRNA__Primary_Producer__c) && !policyData.house) {
            policy.VRNA__Primary_Producer__c = account.VRNA__Primary_Producer__c;
        }
        if (String.isNotBlank(account.ShippingStateCode)) {
            policy.VRNA__Policy_Issuing_State_picklist__c = account.ShippingStateCode;
        }
    }

    /**
     * @description Calculate policy term in months from effective and expiration dates
     * Maps to valid picklist values: 3, 6, 9, 12, Other
     * @param effectiveDate - Effective date of the policy
     * @param expirationDate - Expiration date of the policy
     * @return String representation of policy term picklist value
     */
    public static String calculatePolicyTerm(Date effectiveDate, Date expirationDate) {
        if (effectiveDate == null || expirationDate == null || effectiveDate >= expirationDate) {
            return 'Other';
        }

        Integer months = effectiveDate.monthsBetween(expirationDate);

        // Adjust for day differences
        if (expirationDate.day() < effectiveDate.day()) {
            months--;
        }

        // Map to valid picklist values
        if (months <= 3) {
            return '3';
        } else if (months <= 6) {
            return '6';
        } else if (months <= 9) {
            return '9';
        } else if (months <= 12) {
            return '12';
        } else {
            return 'Other';
        }
    }
}
