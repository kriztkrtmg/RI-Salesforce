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
}
