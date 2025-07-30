/**
 * @description Service class that handles the creation and processing of Quick Submissions
 */
@SuppressWarnings('PMD.ApexCRUDViolation')
public with sharing class RI_QuickSubmissionService {
    /**
     * @description Get all prospective policies for a given account
     * @param accountId - Id of the account to get prospective policies for
     * @return List of prospective policies
     */
    @AuraEnabled(cacheable=true)
    public static List<VRNA__Policy__c> getProspectivePolicies(Id accountId) {
        return [
            SELECT
                Id,
                Name,
                VRNA__Policy_Type__c,
                VRNA__Status__c,
                VRNA__Effective_Date__c,
                VRNA__Expiration_Date__c,
                VRNA__Policy_Number__c,
                VRNA__Department__c
            FROM VRNA__Policy__c
            WHERE VRNA__Account__c = :accountId AND RecordType.DeveloperName LIKE '%Prospective%'
        ];
    }

    /**
     * @description Creates Account, Contact, Policy, and Opportunity records for Quick Submission flow
     * @param payload - CAOSubmissionPayload containing all form data
     * @return CAOSubmissionResult contains newly created Account and Policy records
     */
    @AuraEnabled
    public static CAOSubmissionResult submitCAODetails(RI_QuickSubmissionCAOPayload payload) {
        try {
            if (payload == null) {
                System.debug('Payload is null - deserialization failed');
                throw new AuraHandledException('Payload is null');
            }
            System.debug('submitCAODetails called with payload: ' + payload);

            Account newAccount = createAccount(payload);
            System.debug('newAccount: ' + newAccount);
            VRNA__Policy__c newPolicy = createPolicy(payload, newAccount);
            System.debug('newPolicy: ' + newPolicy);
            CAOSubmissionResult result = new CAOSubmissionResult(newAccount, newPolicy);
            System.debug('result: ' + result);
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
        Account acc = RI_SubmissionFieldMapper.mapAccountFields(payload);
        insert acc;
        System.debug('acc: ' + acc);
        return acc;
    }

    /**
     * @description Creates Policy record based on payload data
     * @param payload - CAOSubmissionPayload containing all form data
     * @param accountId - Id of the account to create the policy for
     * @return Policy record with mapped fields
     */
    private static VRNA__Policy__c createPolicy(RI_QuickSubmissionCAOPayload payload, Account account) {
        System.debug('createPolicy called with payload: ' + payload);
        if (account == null || String.isBlank(account.Id)) {
            return null;
        }

        VRNA__Policy__c policy = new VRNA__Policy__c();
        RI_QuickSubmissionCAOPayload.PolicyDetails policyData = payload.policyDetails;

        policy.VRNA__Account__c = account.Id;
        policy.VRNA__Policy_Type__c = policyData.policyCoverageType;
        policy.VRNA__Issuing_Carrier__c = policyData.carrier;
        policy.VRNA__Department__c = payload.department;

        if (String.isNotBlank(policyData.effectiveDate)) {
            policy.VRNA__Effective_Date__c = Date.valueOf(policyData.effectiveDate);
        }
        if (String.isNotBlank(policyData.expirationDate)) {
            policy.VRNA__Expiration_Date__c = Date.valueOf(policyData.expirationDate);
        }
        if (String.isNotBlank(policyData.premium)) {
            policy.VRNA__Initial_Premium_Amount__c = Decimal.valueOf(policyData.premium);
        }
        if (String.isNotBlank(policyData.wonQuoteOtherDetails)) {
            policy.Please_provide_more_detail__c = policyData.wonQuoteOtherDetails;
        }
        if (String.isNotBlank(policyData.policyTerm)) {
            policy.Policy_Term__c = policyData.policyTerm;
        }
        if (String.isNotBlank(account.VRNA__Account_Manager__c)) {
            policy.VRNA__Account_Manager__c = account.VRNA__Account_Manager__c;
        }
        if (String.isNotBlank(account.ShippingStateCode)) {
            policy.VRNA__Policy_Issuing_State_picklist__c = account.ShippingStateCode;
        }

        policy.VRNA__Status__c = 'Proposal';

        // Set record type based on LOB
        if (payload.lob == 'Commercial') {
            policy.RecordTypeId = RI_Constants.POLICY_COMMERCIAL_RT_ID;
        } else {
            policy.RecordTypeId = RI_Constants.POLICY_PERSONAL_RT_ID;
        }

        policy.VRNA__Primary_Producer__c = UserInfo.getUserId();

        insert policy;

        // Create Proposed carrier record in Won stage
        Proposed_Carrier__c proposedCarrier = new Proposed_Carrier__c();
        proposedCarrier.Policy__c = policy.Id;
        proposedCarrier.Carrier_Name__c = policyData.carrier;
        proposedCarrier.Status__c = 'Won';
        proposedCarrier.Premium__c = Decimal.valueOf(policyData.premium);
        proposedCarrier.Policy_Term__c = policyData.policyTerm;
        proposedCarrier.VRNA__Policy__c = policy.Id;
        if (isNotNullOrEmpty(policyData.wonQuoteOtherDetails)) {
            proposedCarrier.Comments__c = policyData.wonQuoteOtherDetails;
        }
        insert proposedCarrier;

        return policy;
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
}
