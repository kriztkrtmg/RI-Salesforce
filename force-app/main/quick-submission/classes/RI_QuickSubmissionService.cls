/**
 * @description Service class that handles the creation and processing of Quick Submissions
 */
public without sharing class RI_QuickSubmissionService {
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

            Account newAccount = RI_QuickSubmissionAccountHelper.createAccount(payload);
            VRNA__Policy__c newPolicy = RI_QuickSubmissionPolicyHelper.createPolicy(
                payload.policyDetails,
                newAccount,
                payload.department
            );
            CAOSubmissionResult result = new CAOSubmissionResult(newAccount, newPolicy);
            return result;
        } catch (Exception e) {
            Logger.debug('Error in submitCAODetails: ' + e.getMessage());
            throw new AuraHandledException('Error creating Quick Submission: ' + e.getMessage());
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

            // Ensure account has AM and CSR assigned if not already present
            if (String.isBlank(account.VRNA__Account_Manager__c) || String.isBlank(account.Customer_Service_Rep__c)) {
                RI_QuickSubmissionAccountManagerHelper.assignAccountManagerAndCSR(account);
                // Re-query the account to get updated AM and CSR fields
                account = RI_AccountSelector.getAccountsByAccountIds(new List<Id>{ accountId }).get(0);
            }

            VRNA__Policy__c newPolicy = RI_QuickSubmissionPolicyHelper.createPolicy(policyDetails, account, department);

            // Query the policy back with all the fields that the billing step expects
            List<VRNA__Policy__c> policies = RI_PolicySelector.getPolicyById(newPolicy.Id);
            VRNA__Policy__c completePolicy = policies.isEmpty() ? null : policies[0];

            CAOSubmissionResult result = new CAOSubmissionResult(account, completePolicy);
            return result;
        } catch (Exception e) {
            throw new AuraHandledException('Error creating Quick Submission: ' + e.getMessage());
        }
    }

    /**
     * @description Checks for duplicate accounts based on department-specific criteria
     * @param firstName - First name to check (for Personal accounts)
     * @param lastName - Last name to check (for Personal accounts)
     * @param companyName - Company name to check (for Commercial accounts)
     * @param email - Email to check
     * @param phone - Phone to check
     * @param department - Department (Personal/Commercial) to determine record type
     * @return DuplicateAccountResult containing duplicate account details if found
     */
    @AuraEnabled
    @SuppressWarnings('PMD.ExcessiveParameterList')
    public static DuplicateAccountResult checkDuplicateAccount(
        String firstName,
        String lastName,
        String companyName,
        String email,
        String phone,
        String department
    ) {
        return RI_QuickSubmissionDuplicateAccountHelper.checkDuplicateAccount(
            firstName,
            lastName,
            companyName,
            email,
            phone,
            department
        );
    }

    /**
     * @description Checks if a policy with the same policy number, effective date, carrier and type already exists
     * @param policyNumber - Policy number to check
     * @param effectiveDate - Effective date to check
     * @param carrierId - Carrier ID to check
     * @param policyType - Policy type to check
     * @return DuplicatePolicyResult containing duplicate policy details if found
     */
    @AuraEnabled
    @SuppressWarnings('PMD.ExcessiveParameterList')
    public static DuplicatePolicyResult checkDuplicatePolicy(
        String policyNumber,
        String effectiveDate,
        String carrierId,
        String policyType
    ) {
        try {
            if (
                String.isBlank(policyNumber) ||
                String.isBlank(effectiveDate) ||
                String.isBlank(carrierId) ||
                String.isBlank(policyType)
            ) {
                return new DuplicatePolicyResult(false, null);
            }

            if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
                throw new AuraHandledException('Insufficient permissions to access Policy records');
            }

            // Build duplicate identifier same as the system does
            String duplicateIdentifier = policyNumber.trim() + '_' + effectiveDate;

            List<VRNA__Policy__c> existingPolicies = [
                SELECT
                    Id,
                    VRNA__Policy_Number__c,
                    VRNA__Account__r.Name,
                    VRNA__Effective_Date__c,
                    VRNA__Issuing_Carrier__c,
                    VRNA__Policy_Type__c
                FROM VRNA__Policy__c
                WHERE
                    VRNA__Policy_Number__c = :policyNumber.trim()
                    AND VRNA__Issuing_Carrier__c = :carrierId
                    AND VRNA__Policy_Type__c = :policyType
                    AND Duplicate_Identifier__c = :duplicateIdentifier
                LIMIT 1
            ];

            if (existingPolicies.isEmpty()) {
                return new DuplicatePolicyResult(false, null);
            }

            return new DuplicatePolicyResult(true, existingPolicies[0]);
        } catch (Exception e) {
            Logger.debug('Error in checkDuplicatePolicy: ' + e.getMessage());
            throw new AuraHandledException('Error checking for duplicate policies: ' + e.getMessage());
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
     * @description Structure for duplicate account result
     */
    public class DuplicateAccountResult {
        @AuraEnabled
        public Boolean hasDuplicate;
        @AuraEnabled
        public Account duplicateAccount;
        @AuraEnabled
        public List<VRNA__Policy__c> policies;

        /**
         * @description Constructor for DuplicateAccountResult
         * @param hasDuplicate - True if a duplicate was found, false otherwise
         * @param duplicateAccount - The duplicate account record
         * @param policies - List of policies associated with the duplicate account
         */
        public DuplicateAccountResult(Boolean hasDuplicate, Account duplicateAccount, List<VRNA__Policy__c> policies) {
            this.hasDuplicate = hasDuplicate;
            this.duplicateAccount = duplicateAccount;
            this.policies = policies;
        }
    }

    /**
     * @description Structure for duplicate policy result
     */
    public class DuplicatePolicyResult {
        @AuraEnabled
        public Boolean hasDuplicate;
        @AuraEnabled
        public VRNA__Policy__c duplicatePolicy;

        /**
         * @description Constructor for DuplicatePolicyResult
         * @param hasDuplicate - True if a duplicate was found, false otherwise
         * @param duplicatePolicy - The duplicate policy record
         */
        public DuplicatePolicyResult(Boolean hasDuplicate, VRNA__Policy__c duplicatePolicy) {
            this.hasDuplicate = hasDuplicate;
            this.duplicatePolicy = duplicatePolicy;
        }
    }

    /**
     * @description Checks if a billing record exists for the given policy
     * @param policyId - The ID of the policy to check
     * @return Boolean true if billing record exists, false otherwise
     */
    @AuraEnabled(cacheable=true)
    public static Boolean hasBillingRecord(Id policyId) {
        if (policyId == null) {
            return false;
        }
        if (!Schema.sObjectType.AcctSeed__Billing__c.isAccessible()) {
            return false;
        }
        Integer billingCount = [
            SELECT COUNT()
            FROM AcctSeed__Billing__c
            WHERE VRAS__Policy__c = :policyId
            LIMIT 1
        ];
        return billingCount > 0;
    }

    /**
     * @description Fetches account and policy records for quick submission when both IDs are provided
     * @param accountId - The account ID
     * @param policyId - The policy ID
     * @return CAOSubmissionResult containing account and policy records
     */
    @AuraEnabled
    public static CAOSubmissionResult getAccountAndPolicyForSubmission(String accountId, String policyId) {
        try {
            if (String.isBlank(accountId) || String.isBlank(policyId)) {
                throw new AuraHandledException('Account ID and Policy ID are required');
            }

            Account account = RI_AccountSelector.getAccountsByAccountIds(new List<Id>{ accountId }).get(0);
            List<VRNA__Policy__c> policies = RI_PolicySelector.getPolicyById(policyId);

            if (policies.isEmpty()) {
                throw new AuraHandledException('Policy not found');
            }

            VRNA__Policy__c policy = policies[0];
            CAOSubmissionResult result = new CAOSubmissionResult(account, policy);
            return result;
        } catch (Exception e) {
            Logger.debug('Error in getAccountAndPolicyForSubmission: ' + e.getMessage());
            throw new AuraHandledException('Error fetching account and policy: ' + e.getMessage());
        }
    }
}
