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

            Account newAccount = new AccountCreator().createAccount(payload);
            VRNA__Policy__c newPolicy = new PolicyCreator()
                .createPolicy(payload.policyDetails, newAccount, payload.department);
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
                new AccountManagerAssigner().assignAccountManagerAndCSR(account);
                // Re-query the account to get updated AM and CSR fields
                account = RI_AccountSelector.getAccountsByAccountIds(new List<Id>{ accountId }).get(0);
            }

            VRNA__Policy__c newPolicy = new PolicyCreator().createPolicy(policyDetails, account, department);

            // Query the policy back with all the fields that the billing step expects
            VRNA__Policy__c completePolicy = getCompletePolicy(newPolicy.Id);

            CAOSubmissionResult result = new CAOSubmissionResult(account, completePolicy);
            return result;
        } catch (Exception e) {
            throw new AuraHandledException('Error creating Quick Submission: ' + e.getMessage());
        }
    }

    /**
     *
     * @description Private inner class to handle account creation logic
     *
     */
    private with sharing class AccountCreator {
        /**
         * @description Creates Account record based on payload data
         * @param payload - CAOSubmissionPayload containing all form data
         * @return Account record with mapped fields
         */
        public Account createAccount(RI_QuickSubmissionCAOPayload payload) {
            Account acc = setupAccountFromPayload(payload);
            handleAccountInsertOrUpdate(acc);
            new AccountManagerAssigner().assignAccountManagerAndCSR(acc);
            return acc;
        }

        private Account setupAccountFromPayload(RI_QuickSubmissionCAOPayload payload) {
            User user = RI_UserSelector.getUserById(UserInfo.getUserId()).get(0);
            Account acc = RI_SubmissionFieldMapper.mapAccountFields(payload);
            acc.Agency__c = user.VRNA__Agency__c;
            acc.Branch__c = user.VRNA__Branch__c;
            acc.OwnerId = UserInfo.getUserId();
            acc.Creation_Source__c = 'Quick_Submission';
            return acc;
        }

        private void handleAccountInsertOrUpdate(Account account) {
            if (Schema.sObjectType.Account.isCreateable() && account.Id == null) {
                insert account;
            } else if (Schema.sObjectType.Account.isUpdateable() && account.Id != null) {
                update account;
            }
        }
    }

    /**
     * @description Private inner class to handle account manager and CSR assignment
     */
    private with sharing class AccountManagerAssigner {
        /**
         * @description Assigns Account Manager and CSR to the account
         * @param account - Account record to assign AM and CSR to
         */
        public void assignAccountManagerAndCSR(Account account) {
            try {
                Account employeeAccount = getEmployeeAccountForOwner(account.OwnerId);
                if (employeeAccount != null) {
                    assignAMAndCSRBasedOnRecordType(account, employeeAccount);
                    updateAccountWithAssignments(account);
                }
            } catch (Exception e) {
                Logger.debug('Error assigning Account Manager and CSR: ' + e.getMessage());
            }
        }

        private Account getEmployeeAccountForOwner(Id ownerId) {
            if (!Schema.sObjectType.Account.isAccessible()) {
                return null;
            }

            List<Account> employeeAccounts = [
                SELECT
                    Id,
                    VRNA__Account_Manager__c,
                    CL_Account_Manager__c,
                    VRNA__Producers_User_Record__c,
                    Customer_Service_Rep__c,
                    CL_Customer_Service_Rep__c
                FROM Account
                WHERE
                    Type = 'Employee'
                    AND VRNA__Producers_User_Record__c = :ownerId
                    AND (VRNA__Account_Manager__c != NULL
                    OR CL_Account_Manager__c != NULL
                    OR Customer_Service_Rep__c != NULL
                    OR CL_Customer_Service_Rep__c != NULL)
                ORDER BY CreatedDate DESC
                LIMIT 1
            ];
            return employeeAccounts.isEmpty() ? null : employeeAccounts[0];
        }

        private void assignAMAndCSRBasedOnRecordType(Account account, Account employeeAccount) {
            String recordTypeInitial = getRecordTypeInitial(account.RecordTypeId);

            if (recordTypeInitial == 'Individual') {
                assignPersonalLinesAMAndCSR(account, employeeAccount);
            } else if (recordTypeInitial == 'Business') {
                assignCommercialLinesAMAndCSR(account, employeeAccount);
            }

            account.VRNA__Primary_Producer__c = account.OwnerId;
        }

        private void assignPersonalLinesAMAndCSR(Account account, Account employeeAccount) {
            account.VRNA__Account_Manager__c = employeeAccount.VRNA__Account_Manager__c;
            account.Customer_Service_Rep__c = employeeAccount.Customer_Service_Rep__c;
        }

        private void assignCommercialLinesAMAndCSR(Account account, Account employeeAccount) {
            account.VRNA__Account_Manager__c = employeeAccount.CL_Account_Manager__c;
            account.Customer_Service_Rep__c = employeeAccount.CL_Customer_Service_Rep__c;
        }

        private void updateAccountWithAssignments(Account account) {
            if (Schema.sObjectType.Account.isUpdateable()) {
                update account;
            }
        }

        private String getRecordTypeInitial(Id recordTypeId) {
            try {
                if (!Schema.sObjectType.RecordType.isAccessible()) {
                    return null;
                }
                RecordType rt = [SELECT Name FROM RecordType WHERE Id = :recordTypeId LIMIT 1];
                return String.isNotBlank(rt.Name) ? rt.Name.split(' ')[0] : null;
            } catch (Exception e) {
                Logger.debug('Error getting record type initial: ' + e.getMessage());
                return null;
            }
        }
    }

    /**
     * @description Private inner class to handle policy creation logic
     */
    private with sharing class PolicyCreator {
        /**
         * @description Creates Policy record based on payload data
         * @param policyData - PolicyDetails containing all form data
         * @param account - Account record to create the policy for
         * @param department - Department of the policy
         * @return Policy record with mapped fields
         */
        public VRNA__Policy__c createPolicy(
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

        private void handlePolicyInsertOrUpdate(VRNA__Policy__c policy, String department) {
            if (Schema.sObjectType.VRNA__Policy__c.isCreateable() && policy.Id == null) {
                setPolicyDefaults(policy, department);
                insert policy;
            } else if (Schema.sObjectType.VRNA__Policy__c.isUpdateable() && policy.Id != null) {
                update policy;
            }
        }

        private void setPolicyDefaults(VRNA__Policy__c policy, String department) {
            policy.VRNA__Status__c = 'Proposal';
            policy.Approval_Status__c = 'Approved';
            policy.VRNA__Department__c = department;
            policy.RecordTypeId = getRecordTypeId(department);
            policy.VRNA__Primary_Producer__c = UserInfo.getUserId();
            policy.Creation_Source__c = 'Quick_Submission';
        }

        private Id getRecordTypeId(String department) {
            return department == 'Commercial'
                ? RI_Utils.getRecordTypeIdByDevName('VRNA__Policy__c', 'Prospective_P_C')
                : RI_Utils.getRecordTypeIdByDevName('VRNA__Policy__c', 'Prospective_PL');
        }

        private void populatePolicyData(
            VRNA__Policy__c policy,
            RI_QuickSubmissionCAOPayload.PolicyDetails policyData,
            Account account
        ) {
            setBasicPolicyFields(policy, policyData, account);
            setPolicyDates(policy, policyData);
            setPolicyFinancials(policy, policyData);
            setPolicyRelationships(policy, account, policyData);
        }

        private void setBasicPolicyFields(
            VRNA__Policy__c policy,
            RI_QuickSubmissionCAOPayload.PolicyDetails policyData,
            Account account
        ) {
            policy.VRNA__Account__c = account.Id;
            policy.VRNA__Policy_Type__c = policyData.policyCoverageType;
            policy.VRNA__Policy_Number__c = policyData.policyNumber;
            policy.VRNA__Issuing_Carrier__c = policyData.carrier;
            if (String.isNotBlank(policyData.policyId)) {
                policy.Id = policyData.policyId;
            }
            policy.Policy_Term__c = calculatePolicyTerm(
                policy.VRNA__Effective_Date__c,
                policy.VRNA__Expiration_Date__c
            );
        }

        private void setPolicyDates(VRNA__Policy__c policy, RI_QuickSubmissionCAOPayload.PolicyDetails policyData) {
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

        private void setPolicyFinancials(
            VRNA__Policy__c policy,
            RI_QuickSubmissionCAOPayload.PolicyDetails policyData
        ) {
            if (String.isNotBlank(policyData.premium)) {
                policy.VRNA__Initial_Premium_Amount__c = Decimal.valueOf(policyData.premium);
            }
        }

        private void setPolicyRelationships(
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
            if (String.isNotBlank(account.VRNA__Primary_Producer__c)) {
                policy.VRNA__Primary_Producer__c = account.VRNA__Primary_Producer__c;
            }
            if (String.isNotBlank(account.ShippingStateCode)) {
                policy.VRNA__Policy_Issuing_State_picklist__c = account.ShippingStateCode;
            }
        }
    }

    /**
     * @description Queries the policy with all the fields that the billing step expects
     * @param policyId - Policy ID to query
     * @return VRNA__Policy__c - Complete policy record with all required fields
     */
    private static VRNA__Policy__c getCompletePolicy(Id policyId) {
        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            return null;
        }

        // Use RI_PolicySelector to get the policy by ID with all required fields
        List<VRNA__Policy__c> policies = RI_PolicySelector.getPolicyById(policyId);
        return policies.isEmpty() ? null : policies[0];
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
    public static DuplicateAccountResult checkDuplicateAccount(
        String firstName,
        String lastName,
        String companyName,
        String email,
        String phone,
        String department
    ) {
        try {
            Logger.debug('Checking duplicate account for department: ' + department);
            Logger.debug('First name: ' + firstName);
            Logger.debug('Last name: ' + lastName);
            Logger.debug('Company name: ' + companyName);
            Logger.debug('Email: ' + email);
            Logger.debug('Phone: ' + phone);
            if (department == 'Personal') {
                // Personal account validation
                if (
                    String.isBlank(firstName) ||
                    String.isBlank(lastName) ||
                    (String.isBlank(email) && String.isBlank(phone))
                ) {
                    return new DuplicateAccountResult(false, null, null);
                }
            } else if (department == 'Commercial') {
                // Commercial account validation
                if (String.isBlank(companyName) || (String.isBlank(email) && String.isBlank(phone))) {
                    return new DuplicateAccountResult(false, null, null);
                }
            } else {
                return new DuplicateAccountResult(false, null, null);
            }

            // Build the query based on department-specific duplicate rule criteria
            String query;

            if (department == 'Personal') {
                query =
                    'SELECT Id, Name, VRNA__First_Name__c, VRNA__Last_Name__c, VRNA__Email__c, Phone, VRNA__Cell_Phone__c, ' +
                    'RecordType.Name, RecordType.DeveloperName, VRNA__Account_Manager__c, VRNA__Primary_Producer__c, ' +
                    'VRNA__Account_Manager__r.Name, VRNA__Primary_Producer__r.Name, ' +
                    'VRNA__Referral_Source__c, Partner__c, Customer_Name__c, ' +
                    'Normalized_Phone__c, ' +
                    'ShippingStreet, ShippingCity, ShippingState, ShippingPostalCode, ShippingCountry, ShippingStateCode ' +
                    'FROM Account ' +
                    'WHERE VRNA__First_Name__c != null ' +
                    'AND VRNA__Last_Name__c != null ' +
                    'AND (VRNA__Email__c != null OR Normalized_Phone__c != null) ' +
                    'AND RecordType.DeveloperName != null ' +
                    'AND (';
            } else {
                query =
                    'SELECT Id, Name, VRNA__First_Name__c, VRNA__Last_Name__c, VRNA__Email__c, Phone, VRNA__Cell_Phone__c, ' +
                    'RecordType.Name, RecordType.DeveloperName, VRNA__Account_Manager__c, VRNA__Primary_Producer__c, ' +
                    'VRNA__Account_Manager__r.Name, VRNA__Primary_Producer__r.Name, ' +
                    'VRNA__Referral_Source__c, Partner__c, Customer_Name__c, ' +
                    'Normalized_Phone__c, ' +
                    'ShippingStreet, ShippingCity, ShippingState, ShippingPostalCode, ShippingCountry, ShippingStateCode, ' +
                    'VRNA__D_B_A__c, VRNA__Date_Business_Started__c, Business_NAICS_Code__r.NAICS_Code__c, Business_NAICS_Code__r.NAICS_Description__c, Business_NAICS_Code__r.Industry_Title__c ' +
                    'FROM Account ' +
                    'WHERE Name != null ' +
                    'AND (VRNA__Email__c != null OR Normalized_Phone__c != null) ' +
                    'AND RecordType.DeveloperName != null ' +
                    'AND (';
            }

            if (department == 'Personal') {
                // Add fuzzy matching for first name (similar to First_NameFuzzy)
                query +=
                    'VRNA__First_Name__c LIKE \'%' +
                    String.escapeSingleQuotes(firstName.trim()) +
                    '%\' OR ' +
                    'VRNA__First_Name__c LIKE \'%' +
                    String.escapeSingleQuotes(firstName.trim().toLowerCase()) +
                    '%\' OR ' +
                    'VRNA__First_Name__c LIKE \'%' +
                    String.escapeSingleQuotes(firstName.trim().toUpperCase()) +
                    '%\'';

                query += ') AND (';

                // Add fuzzy matching for last name (similar to Last_NameFuzzy)
                query +=
                    'VRNA__Last_Name__c LIKE \'%' +
                    String.escapeSingleQuotes(lastName.trim()) +
                    '%\' OR ' +
                    'VRNA__Last_Name__c LIKE \'%' +
                    String.escapeSingleQuotes(lastName.trim().toLowerCase()) +
                    '%\' OR ' +
                    'VRNA__Last_Name__c LIKE \'%' +
                    String.escapeSingleQuotes(lastName.trim().toUpperCase()) +
                    '%\'';

                query += ') AND (';
            } else {
                // Add fuzzy matching for company name (similar to CompanyName matching method)
                query +=
                    'Name LIKE \'%' +
                    String.escapeSingleQuotes(companyName.trim()) +
                    '%\' OR ' +
                    'Name LIKE \'%' +
                    String.escapeSingleQuotes(companyName.trim().toLowerCase()) +
                    '%\' OR ' +
                    'Name LIKE \'%' +
                    String.escapeSingleQuotes(companyName.trim().toUpperCase()) +
                    '%\'';

                query += ') AND (';
            }

            // Add exact matching for email or phone based on department
            if (String.isNotBlank(email)) {
                query += 'VRNA__Email__c = \'' + String.escapeSingleQuotes(email.trim()) + '\'';
            }
            if (String.isNotBlank(phone)) {
                if (String.isNotBlank(email)) {
                    query += ' OR ';
                }
                if (department == 'Personal') {
                    // Personal accounts: use Normalized_Phone__c (exact match)
                    query += 'Normalized_Phone__c = \'' + String.escapeSingleQuotes(phone.trim()) + '\'';
                } else {
                    // Commercial accounts: use Normalized_Phone__c (exact match)
                    query += 'Normalized_Phone__c = \'' + String.escapeSingleQuotes(phone.trim()) + '\'';
                }
            }

            query +=
                ') AND RecordType.DeveloperName LIKE \'%' +
                (department == 'Personal' ? 'Individual' : 'Business') +
                '%\' ' +
                'ORDER BY CreatedDate DESC LIMIT 1';

            List<Account> duplicateAccounts = Database.query(query);

            if (!duplicateAccounts.isEmpty()) {
                Account duplicateAccount = duplicateAccounts[0];

                // Get policies for the duplicate account
                List<VRNA__Policy__c> policies = RI_PolicySelector.getPoliciesByAccountId(duplicateAccount.Id);

                return new DuplicateAccountResult(true, duplicateAccount, policies);
            }

            return new DuplicateAccountResult(false, null, null);
        } catch (Exception e) {
            Logger.debug('Error in checkDuplicateAccount: ' + e.getMessage());
            throw new AuraHandledException('Error checking for duplicate accounts: ' + e.getMessage());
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
}
