/**
 * @description Service class that handles the creation and processing of Quick Submissions
 */
public with sharing class RI_QuickSubmissionService {
    /**
     * @description Creates Account, Contact, Policy, and Opportunity records for Quick Submission flow
     * @param payload - CAOSubmissionPayload containing all form data
     * @return CAOSubmissionResult contains newly created Account and Policy records
     */
    @AuraEnabled
    public static CAOSubmissionResult submitCAODetails(RI_QuickSubmissionCAOPayload payload) {
        try {
            if (payload == null) {
                throw new AuraHandledException('Payload cannot be null');
            }

            Account newAccount = createAccount(payload);
            VRNA__Policy__c newPolicy = createPolicy(payload.policyDetails, newAccount, payload.department);
            CAOSubmissionResult result = new CAOSubmissionResult(newAccount, newPolicy);
            return result;
        } catch (Exception e) {
            Logger.debug('Error in submitCAODetails: ' + e.getMessage());
            throw new AuraHandledException('Error creating Quick Submission: ' + e.getMessage());
        }
    }

    /**
     * @description Creates Account record based on payload data
     * @param payload - CAOSubmissionPayload containing all form data
     * @return Account record with mapped fields
     */
    private static Account createAccount(RI_QuickSubmissionCAOPayload payload) {
        User user = RI_UserSelector.getUserById(UserInfo.getUserId()).get(0);
        Account acc = RI_SubmissionFieldMapper.mapAccountFields(payload);
        acc.Agency__c = user.VRNA__Agency__c;
        acc.Branch__c = user.VRNA__Branch__c;
        if (Schema.sObjectType.Account.isCreateable()) {
            insert acc;
        }
        return acc;
    }

    /**
     * @description Creates Policy record based on payload data
     * @param policyData - PolicyDetails containing all form data
     * @param account - Account record to create the policy for
     * @param department - Department of the policy
     * @return Policy record with mapped fields
     */
    private static VRNA__Policy__c createPolicy(
        RI_QuickSubmissionCAOPayload.PolicyDetails policyData,
        Account account,
        String department
    ) {
        if (account == null || String.isBlank(account.Id)) {
            return null;
        }

        VRNA__Policy__c policy = new VRNA__Policy__c();
        populatePolicyData(policy, policyData, account);

        policy.VRNA__Department__c = department;
        policy.VRNA__Status__c = 'Proposal';
        policy.Approval_Status__c = 'Approved';

        if (department == 'Commercial') {
            policy.RecordTypeId = RI_Utils.getRecordTypeIdByDevName('VRNA__Policy__c', 'Prospective_P_C');
        } else {
            policy.RecordTypeId = RI_Utils.getRecordTypeIdByDevName('VRNA__Policy__c', 'Prospective_PL');
        }
        policy.VRNA__Primary_Producer__c = UserInfo.getUserId();

        if (Schema.sObjectType.VRNA__Policy__c.isCreateable()) {
            insert policy;
        }

        createProposedCarrier(policy, policyData);

        return policy;
    }

    private static void populatePolicyData(
        VRNA__Policy__c policy,
        RI_QuickSubmissionCAOPayload.PolicyDetails policyData,
        Account account
    ) {
        policy.VRNA__Account__c = account.Id;
        policy.VRNA__Policy_Type__c = policyData.policyCoverageType;
        policy.VRNA__Policy_Number__c = policyData.policyNumber;
        policy.VRNA__Issuing_Carrier__c = policyData.carrier;

        if (String.isNotBlank(policyData.effectiveDate)) {
            policy.VRNA__Effective_Date__c = Date.valueOf(policyData.effectiveDate);
        }
        if (String.isNotBlank(policyData.expirationDate)) {
            policy.VRNA__Expiration_Date__c = Date.valueOf(policyData.expirationDate);
        }
        if (String.isNotBlank(policyData.policyBoundDate)) {
            policy.Date_Bound__c = Date.valueOf(policyData.policyBoundDate);
        }
        if (String.isNotBlank(policyData.premium)) {
            policy.VRNA__Initial_Premium_Amount__c = Decimal.valueOf(policyData.premium);
        }
        if (String.isNotBlank(policyData.wonQuoteOtherDetails)) {
            policy.Please_provide_more_detail__c = policyData.wonQuoteOtherDetails;
        }

        policy.Policy_Term__c = calculatePolicyTerm(policy.VRNA__Effective_Date__c, policy.VRNA__Expiration_Date__c);

        if (String.isNotBlank(account.VRNA__Account_Manager__c)) {
            policy.VRNA__Account_Manager__c = account.VRNA__Account_Manager__c;
        }
        if (String.isNotBlank(account.ShippingStateCode)) {
            policy.VRNA__Policy_Issuing_State_picklist__c = account.ShippingStateCode;
        }
    }

    /**
     * @description Calculate policy term in months from effective and expiration dates
     * Maps to valid picklist values: 3, 6, 9, 12, Other
     *
     * @param effectiveDate - Effective date of the policy
     * @param expirationDate - Expiration date of the policy
     * @return String representation of policy term picklist value
     */
    private static String calculatePolicyTerm(Date effectiveDate, Date expirationDate) {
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

    private static void createProposedCarrier(
        VRNA__Policy__c policy,
        RI_QuickSubmissionCAOPayload.PolicyDetails policyData
    ) {
        Proposed_Carrier__c proposedCarrier = new Proposed_Carrier__c();
        proposedCarrier.Policy__c = policy.Id;
        proposedCarrier.Carrier_Name__c = policyData.carrier;
        proposedCarrier.Status__c = 'Won';
        proposedCarrier.Premium__c = Decimal.valueOf(policyData.premium);
        proposedCarrier.Policy_Term__c = policy.Policy_Term__c;
        if (String.isNotBlank(policyData.wonQuoteOtherDetails)) {
            proposedCarrier.Comments__c = policyData.wonQuoteOtherDetails;
        }
        if (Schema.sObjectType.Proposed_Carrier__c.isCreateable()) {
            insert proposedCarrier;
        }
    }

    /**
     * @description Structure for CAO submission result
     */
    public class CAOSubmissionResult {
        @AuraEnabled
        public Account account;
        @AuraEnabled
        public VRNA__Policy__c policy;

        /**
         * @description Constructor for CAOSubmissionResult
         * @param account - Account record
         * @param policy - Policy record
         */
        public CAOSubmissionResult(Account account, VRNA__Policy__c policy) {
            this.account = account;
            this.policy = policy;
        }
    }

    /**
     * @description Creates Policy record based on payload data
     * @param policyDetails - PolicyDetails containing all form data
     * @param accountId - Id of the account to create the policy for
     * @param department - Department of the policy
     * @return Policy record with mapped fields
     */
    @AuraEnabled
    public static CAOSubmissionResult submitPolicyDetails(
        RI_QuickSubmissionCAOPayload.PolicyDetails policyDetails,
        String accountId,
        String department
    ) {
        if (policyDetails == null) {
            throw new AuraHandledException('policyDetails is null');
        }

        try {
            Account account = RI_AccountSelector.getAccountsByAccountIds(new List<Id>{ accountId }).get(0);

            VRNA__Policy__c newPolicy = createPolicy(policyDetails, account, department);
            CAOSubmissionResult result = new CAOSubmissionResult(account, newPolicy);
            return result;
        } catch (Exception e) {
            throw new AuraHandledException('Error creating Quick Submission: ' + e.getMessage());
        }
    }
}
