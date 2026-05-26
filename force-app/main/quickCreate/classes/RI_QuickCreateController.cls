/**
 * @description Controller class for Quick Create LWC component.
 *              Handles account search and retrieval operations.
 *
 * @author Sumee
 * @since 2026-03-31
 */
@SuppressWarnings('PMD.CognitiveComplexity, PMD.CyclomaticComplexity, PMD.StdCyclomaticComplexity, PMD.NcssMethodCount')
public with sharing class RI_QuickCreateController {
    private static final Integer SEARCH_PAGE_SIZE = 10;
    private static final Integer MIN_SEARCH_LENGTH = 3;

    private static final Set<String> ELIGIBLE_RECORD_TYPES = new Set<String>{
        'Individual_Account_Customer',
        'Individual_Account_Suspect_Prospect',
        'Business_Account_Customer',
        'Business_Account_Suspect_Prospect'
    };

    /**
     * @description Returns the most recently viewed Accounts eligible for Quick Create,
     *              preserving LastViewedDate ordering.
     * @param maxResults The maximum number of records to return (null/<=0 defaults to 5)
     * @return List of AccountWrapper records ordered by most recently viewed first
     */
    @AuraEnabled(cacheable=true)
    public static List<AccountWrapper> getRecentAccounts(Integer maxResults) {
        Integer lim = (maxResults != null && maxResults > 0) ? maxResults : 5;
        try {
            List<Account> accounts = [
                SELECT
                    Id,
                    Name,
                    RecordType.DeveloperName,
                    Phone,
                    VRNA__Email__c,
                    BillingStreet,
                    BillingCity,
                    BillingState,
                    BillingStateCode,
                    BillingPostalCode
                FROM Account
                WHERE LastViewedDate != NULL AND RecordType.DeveloperName IN :ELIGIBLE_RECORD_TYPES
                WITH USER_MODE
                ORDER BY LastViewedDate DESC
                LIMIT :lim
            ];

            List<AccountWrapper> results = new List<AccountWrapper>();
            for (Account acc : accounts) {
                results.add(createAccountWrapper(acc));
            }
            return results;
        } catch (Exception e) {
            RI_ExceptionUtils.throwAuraHandledException('Error loading recent accounts: ' + e.getMessage());
            return new List<AccountWrapper>();
        }
    }

    /**
     * @description Searches for accounts matching the search term.
     *              Also searches related contacts (first name, last name, email, phone)
     * @param searchTerm The search term to search for
     * @param offset The offset for pagination (reserved for future use)
     * @return List of AccountWrapper records
     */
    @AuraEnabled(cacheable=true)
    public static List<AccountWrapper> searchAccounts(String searchTerm, Integer offset) {
        if (!isValidSearchTerm(searchTerm)) {
            return new List<AccountWrapper>();
        }

        try {
            Set<Id> matchingAccountIds = findMatchingAccountIds(searchTerm.trim());

            if (matchingAccountIds.isEmpty()) {
                return new List<AccountWrapper>();
            }

            return queryAndTransformAccounts(matchingAccountIds, offset != null ? offset : 0, searchTerm.trim());
        } catch (Exception e) {
            RI_ExceptionUtils.throwAuraHandledException('Error searching accounts: ' + e.getMessage());
            return new List<AccountWrapper>();
        }
    }

    /**
     * @description Gets an account by ID
     * @param accountId The ID of the account to retrieve
     * @return The AccountWrapper record or null if not found
     */
    @AuraEnabled(cacheable=true)
    public static AccountWrapper getAccountById(String accountId) {
        if (String.isBlank(accountId)) {
            return null;
        }

        try {
            List<Account> accounts = [
                SELECT
                    Id,
                    Name,
                    RecordType.DeveloperName,
                    Phone,
                    VRNA__Email__c,
                    BillingStreet,
                    BillingCity,
                    BillingState,
                    BillingStateCode,
                    BillingPostalCode
                FROM Account
                WHERE Id = :accountId
                WITH USER_MODE
                LIMIT 1
            ];

            return accounts.isEmpty() ? null : createAccountWrapper(accounts[0]);
        } catch (Exception e) {
            RI_ExceptionUtils.throwAuraHandledException('Error retrieving account: ' + e.getMessage());
            return null;
        }
    }

    /**
     * @description Validates if the search term is valid
     * @param searchTerm The search term to validate
     * @return True if the search term is valid, false otherwise
     */

    private static Boolean isValidSearchTerm(String searchTerm) {
        return String.isNotBlank(searchTerm) && searchTerm.length() >= MIN_SEARCH_LENGTH;
    }

    private static Set<Id> findMatchingAccountIds(String searchTerm) {
        Set<Id> matchingIds = new Set<Id>();
        String sanitizedTerm = String.escapeSingleQuotes(searchTerm);

        // Search 1: Name fields (Account.Name, Contact.FirstName, Contact.LastName)
        searchInNameFields(sanitizedTerm, matchingIds);

        // Search 2: Email fields (Contact.Email)
        searchInEmailFields(sanitizedTerm, matchingIds);

        // Search 3: Phone fields (Contact.Phone, Contact.MobilePhone)
        searchInPhoneFields(sanitizedTerm, matchingIds);

        return matchingIds;
    }

    private static void searchInNameFields(String sanitizedTerm, Set<Id> matchingIds) {
        String searchQuery =
            'FIND \'' +
            sanitizedTerm +
            '*\' IN NAME FIELDS ' +
            'RETURNING ' +
            'Account(Id WHERE RecordType.DeveloperName IN (\'' +
            String.join(ELIGIBLE_RECORD_TYPES, '\',\'') +
            '\')), ' +
            'Contact(AccountId WHERE AccountId != null)';

        List<List<SObject>> searchResults = Search.query(searchQuery);
        collectAccountIds(searchResults, matchingIds);
        collectContactAccountIds(searchResults, 1, matchingIds);
    }

    private static void searchInEmailFields(String sanitizedTerm, Set<Id> matchingIds) {
        String searchQuery =
            'FIND \'' +
            sanitizedTerm +
            '*\' IN EMAIL FIELDS ' +
            'RETURNING Contact(AccountId WHERE AccountId != null)';

        List<List<SObject>> searchResults = Search.query(searchQuery);
        collectContactAccountIds(searchResults, 0, matchingIds);
    }

    private static void searchInPhoneFields(String sanitizedTerm, Set<Id> matchingIds) {
        String normalizedPhone = RI_PhoneUtility.stripFormatting(sanitizedTerm);

        if (String.isBlank(normalizedPhone) || normalizedPhone.length() < 3) {
            return;
        }

        String searchQuery =
            'FIND \'' +
            normalizedPhone +
            '*\' IN PHONE FIELDS ' +
            'RETURNING Contact(AccountId WHERE AccountId != null)';

        List<List<SObject>> searchResults = Search.query(searchQuery);
        collectContactAccountIds(searchResults, 0, matchingIds);
    }

    private static void collectAccountIds(List<List<SObject>> searchResults, Set<Id> matchingIds) {
        if (searchResults.isEmpty() || searchResults[0] == null) {
            return;
        }
        for (SObject sobj : searchResults[0]) {
            matchingIds.add(sobj.Id);
        }
    }

    private static void collectContactAccountIds(
        List<List<SObject>> searchResults,
        Integer resultIndex,
        Set<Id> matchingIds
    ) {
        if (searchResults.size() <= resultIndex || searchResults[resultIndex] == null) {
            return;
        }
        for (SObject sobj : searchResults[resultIndex]) {
            Contact con = (Contact) sobj;
            if (con.AccountId != null) {
                matchingIds.add(con.AccountId);
            }
        }
    }

    /**
     * @description Queries and transforms the accounts
     * @param matchingAccountIds The set of account IDs to query
     * @param offset The pagination offset
     * @param searchTerm The user-entered search term used for relevance ranking
     * @return The list of AccountWrapper records
     */
    private static List<AccountWrapper> queryAndTransformAccounts(
        Set<Id> matchingAccountIds,
        Integer offset,
        String searchTerm
    ) {
        List<AccountWrapper> results = new List<AccountWrapper>();

        // Query candidate records, then apply relevance ranking in Apex:
        // name match first, then phone, then email.
        List<Account> accounts = [
            SELECT
                Id,
                Name,
                RecordType.DeveloperName,
                Phone,
                VRNA__Email__c,
                BillingStreet,
                BillingCity,
                BillingState,
                BillingStateCode,
                BillingPostalCode
            FROM Account
            WHERE Id IN :matchingAccountIds AND RecordType.DeveloperName IN :ELIGIBLE_RECORD_TYPES
            WITH USER_MODE
        ];

        List<Account> rankedAccounts = rankAccountsBySearchRelevance(accounts, searchTerm);
        Integer startIndex = Math.max(0, offset);
        Integer endIndex = Math.min(startIndex + SEARCH_PAGE_SIZE, rankedAccounts.size());

        for (Integer i = startIndex; i < endIndex; i++) {
            results.add(createAccountWrapper(rankedAccounts[i]));
        }

        return results;
    }

    private static List<Account> rankAccountsBySearchRelevance(List<Account> accounts, String searchTerm) {
        if (accounts == null || accounts.isEmpty()) {
            return new List<Account>();
        }

        String term = String.isBlank(searchTerm) ? '' : searchTerm.trim().toLowerCase();
        String termDigits = RI_PhoneUtility.stripFormatting(searchTerm == null ? '' : searchTerm);

        List<AccountSearchRankItem> ranked = new List<AccountSearchRankItem>();
        for (Account acc : accounts) {
            ranked.add(new AccountSearchRankItem(acc, term, termDigits));
        }

        ranked.sort();

        List<Account> sortedAccounts = new List<Account>();
        for (AccountSearchRankItem item : ranked) {
            sortedAccounts.add(item.accountRecord);
        }
        return sortedAccounts;
    }

    private class AccountSearchRankItem implements Comparable {
        public Account accountRecord;
        private Integer rankBucket;
        private String nameSortValue;

        AccountSearchRankItem(Account acc, String term, String termDigits) {
            this.accountRecord = acc;
            this.nameSortValue = normalizeForNameMatching(acc.Name);
            this.rankBucket = calculateRankBucket(acc, this.nameSortValue, term, termDigits);
        }

        /**
         * @description Compares two ranked account entries for relevance sorting.
         * @param other The other AccountSearchRankItem to compare against.
         * @return Negative if this should sort first, positive if after, zero if equal.
         */
        public Integer compareTo(Object other) {
            AccountSearchRankItem that = (AccountSearchRankItem) other;
            if (this.rankBucket != that.rankBucket) {
                return this.rankBucket < that.rankBucket ? -1 : 1;
            }
            return this.nameSortValue.compareTo(that.nameSortValue);
        }

        private Integer calculateRankBucket(Account acc, String nameValue, String term, String termDigits) {
            String normalizedName = normalizeForNameMatching(nameValue);
            String normalizedTerm = normalizeForNameMatching(term);

            if (String.isNotBlank(normalizedTerm)) {
                if (normalizedName.startsWith(normalizedTerm))
                    return 0;
                if (startsWithAnyWord(normalizedName, normalizedTerm))
                    return 1;
                if (normalizedName.contains(normalizedTerm))
                    return 2;
                if (containsAllWords(normalizedName, normalizedTerm))
                    return 2;
            }

            String phoneDigits = RI_PhoneUtility.stripFormatting(acc.Phone == null ? '' : acc.Phone);
            if (String.isNotBlank(termDigits) && String.isNotBlank(phoneDigits) && phoneDigits.contains(termDigits)) {
                return 3;
            }

            String email = acc.VRNA__Email__c == null ? '' : acc.VRNA__Email__c.toLowerCase();
            if (String.isNotBlank(term) && String.isNotBlank(email) && email.contains(term)) {
                return 4;
            }

            return 5;
        }

        private Boolean startsWithAnyWord(String nameValue, String term) {
            if (String.isBlank(nameValue) || String.isBlank(term)) {
                return false;
            }
            for (String word : nameValue.split('\\s+')) {
                if (String.isNotBlank(word) && word.startsWith(term)) {
                    return true;
                }
            }
            return false;
        }

        private Boolean containsAllWords(String nameValue, String term) {
            if (String.isBlank(nameValue) || String.isBlank(term)) {
                return false;
            }
            List<String> termWords = term.split('\\s+');
            for (String termWord : termWords) {
                if (String.isBlank(termWord)) {
                    continue;
                }
                if (!nameValue.contains(termWord)) {
                    return false;
                }
            }
            return termWords.size() > 1;
        }

        private String normalizeForNameMatching(String value) {
            if (String.isBlank(value)) {
                return '';
            }
            return value.toLowerCase().replaceAll('[^a-z0-9]+', ' ').replaceAll('\\s+', ' ').trim();
        }
    }

    /**
     * @description Creates an AccountWrapper record for the given Account
     * @param acc The Account record to create the wrapper from
     * @return The AccountWrapper record with the account information
     */

    private static AccountWrapper createAccountWrapper(Account acc) {
        AccountWrapper wrapper = new AccountWrapper();
        wrapper.id = acc.Id;
        wrapper.name = acc.Name;
        wrapper.phone = acc.Phone;
        wrapper.email = acc.VRNA__Email__c;
        wrapper.formattedAddress = buildFormattedAddress(acc);

        setAccountTypeInfo(wrapper, acc);

        return wrapper;
    }

    /**
     * @description Sets the account type information for the given Account
     * @param wrapper The AccountWrapper record to set the account type information to
     * @param acc The Account record to get the account type information from
     */
    private static void setAccountTypeInfo(AccountWrapper wrapper, Account acc) {
        String recordTypeName = acc.RecordType != null ? acc.RecordType.DeveloperName : null;

        if (String.isBlank(recordTypeName)) {
            wrapper.isPersonal = false;
            wrapper.isCommercial = false;
            return;
        }

        String rtLower = recordTypeName.toLowerCase();

        if (rtLower.contains('individual') || rtLower.contains('personal')) {
            wrapper.accountType = 'Personal';
            wrapper.isPersonal = true;
            wrapper.isCommercial = false;
        } else if (rtLower.contains('business') || rtLower.contains('commercial')) {
            wrapper.accountType = 'Business';
            wrapper.isPersonal = false;
            wrapper.isCommercial = true;
        }
    }

    private static String buildFormattedAddress(Account acc) {
        List<String> parts = new List<String>();

        if (String.isNotBlank(acc.BillingStreet)) {
            parts.add(acc.BillingStreet.split('\n')[0].trim());
        }

        String cityStateZip = buildCityStateZip(acc);
        if (String.isNotBlank(cityStateZip)) {
            parts.add(cityStateZip);
        }

        return String.join(parts, ', ');
    }

    private static String buildCityStateZip(Account acc) {
        List<String> components = new List<String>();

        if (String.isNotBlank(acc.BillingCity)) {
            components.add(acc.BillingCity);
        }
        if (String.isNotBlank(acc.BillingStateCode)) {
            components.add(acc.BillingStateCode);
        } else if (String.isNotBlank(acc.BillingState)) {
            components.add(acc.BillingState);
        }
        if (String.isNotBlank(acc.BillingPostalCode)) {
            components.add(acc.BillingPostalCode);
        }

        return String.join(components, ', ');
    }

    /**
     * @description Creates a Personal Account with associated Primary Contact.
     *              Delegates to RI_QuickCreateAccountHelper for field mapping.
     * @param payload RI_QuickCreatePayload containing account and contact data
     * @return AccountCreationResult with the created account and contact IDs
     */
    @AuraEnabled
    public static AccountCreationResult createPersonalAccount(RI_QuickCreatePayload payload) {
        return createAccountInternal(payload, 'Personal');
    }

    /**
     * @description Creates a Commercial Account with associated Primary Contact.
     *              Delegates to RI_QuickCreateAccountHelper for field mapping.
     * @param payload RI_QuickCreatePayload containing account and contact data
     * @return AccountCreationResult with the created account and contact IDs
     */
    @AuraEnabled
    public static AccountCreationResult createCommercialAccount(RI_QuickCreatePayload payload) {
        return createAccountInternal(payload, 'Commercial');
    }

    /**
     * @description Internal method that handles account creation for both Personal and Commercial types.
     * @param payload RI_QuickCreatePayload containing account and contact data
     * @param department The department type ('Personal' or 'Commercial')
     * @return AccountCreationResult with the created account and contact IDs
     */
    private static AccountCreationResult createAccountInternal(RI_QuickCreatePayload payload, String department) {
        if (payload == null || payload.accountDetails == null) {
            RI_ExceptionUtils.throwAuraHandledException('Account data is required');
        }

        try {
            payload.department = department;
            Account newAccount = RI_QuickCreateAccountHelper.createAccount(payload);
            Contact primaryContact = RI_QuickCreateAccountHelper.createPrimaryContact(payload, newAccount.Id);

            AccountCreationResult result = new AccountCreationResult();
            result.accountId = newAccount.Id;
            result.contactId = primaryContact.Id;
            result.accountName = newAccount.Name;
            result.isSuccess = true;
            return result;
        } catch (RI_QuickCreateAccountHelper.DuplicateDetectedException dupEx) {
            return buildDuplicateResult(dupEx.matchedAccountId);
        } catch (Exception e) {
            RI_ExceptionUtils.throwAuraHandledException(
                'Error creating ' + department.toLowerCase() + ' account: ' + e.getMessage()
            );
            return null;
        }
    }

    @SuppressWarnings('PMD.ApexCRUDViolation')
    private static AccountCreationResult buildDuplicateResult(Id matchedAccountId) {
        AccountCreationResult result = new AccountCreationResult();
        result.isSuccess = false;
        result.hasDuplicate = true;

        if (matchedAccountId != null) {
            List<Account> dupes = [
                SELECT
                    Id,
                    Name,
                    RecordType.Name,
                    RecordType.DeveloperName,
                    Phone,
                    VRNA__Email__c,
                    ShippingStreet,
                    ShippingCity,
                    ShippingStateCode,
                    ShippingPostalCode,
                    VRNA__Account_Manager__r.Name,
                    VRNA__Primary_Producer__r.Name
                FROM Account
                WHERE Id = :matchedAccountId
                WITH USER_MODE
                LIMIT 1
            ];
            if (!dupes.isEmpty()) {
                result.duplicateAccount = dupes[0];
            }
        }

        return result;
    }

    /**
     * @description Creates a new Policy record with Pre-Qualification status for the given account.
     * @param accountId  The Account to link the policy to
     * @param policyType VRNA__Policy_Type__c picklist value (required)
     * @param effectiveDate ISO date string for VRNA__Effective_Date__c (optional)
     * @param expirationDate ISO date string for VRNA__Expiration_Date__c (optional)
     * @param targetPremium Decimal value for VRNA__Target_Premium__c (required)
     * @param primaryProducerId User Id for VRNA__Primary_Producer__c (optional)
     * @param accountManagerId User Id for VRNA__Account_Manager__c (optional)
     * @param csrId User Id for Customer_Service_Representative__c, sourced from the Account (optional)
     * @param isCommercial Whether this is a commercial policy
     * @param riskState Policy issuing state picklist value (optional)
     * @return Id of the newly created policy
     */
    @AuraEnabled
    @SuppressWarnings('PMD.ExcessiveParameterList')
    public static String createPolicy(
        String accountId,
        String policyType,
        String effectiveDate,
        String expirationDate,
        Decimal targetPremium,
        String primaryProducerId,
        String accountManagerId,
        String csrId,
        Boolean isCommercial,
        String riskState
    ) {
        if (String.isBlank(accountId)) {
            RI_ExceptionUtils.throwAuraHandledException('Account ID is required');
        }
        if (String.isBlank(policyType)) {
            RI_ExceptionUtils.throwAuraHandledException('Policy Coverage Type is required');
        }
        if (targetPremium == null) {
            RI_ExceptionUtils.throwAuraHandledException('Target Premium is required');
        }

        try {
            String rtDevName = (isCommercial == true) ? 'Prospective_P_C' : 'Prospective_PL';
            Id recordTypeId = UTILS_RecordTypeCache.getRecordTypeId('VRNA__Policy__c', rtDevName);

            VRNA__Policy__c policy = new VRNA__Policy__c();
            policy.VRNA__Account__c = accountId;
            policy.VRNA__Policy_Type__c = policyType;
            policy.VRNA__Department__c = (isCommercial == true) ? 'Commercial' : 'Personal';
            policy.VRNA__Status__c = 'Pre-Qualification';
            policy.Creation_Source__c = 'QuickCreate';
            policy.VRNA__Target_Premium__c = targetPremium;
            policy.RecordTypeId = recordTypeId;
            policy.VRNA__NAICS_Code__c = getAccountNaicsCode(accountId);

            if (String.isNotBlank(effectiveDate)) {
                policy.VRNA__Effective_Date__c = Date.valueOf(effectiveDate);
            }
            if (String.isNotBlank(expirationDate)) {
                policy.VRNA__Expiration_Date__c = Date.valueOf(expirationDate);
            }
            if (String.isNotBlank(primaryProducerId)) {
                policy.VRNA__Primary_Producer__c = primaryProducerId;
            }
            if (String.isNotBlank(accountManagerId)) {
                policy.VRNA__Account_Manager__c = accountManagerId;
            }
            if (String.isNotBlank(csrId)) {
                policy.Customer_Service_Representative__c = csrId;
            }
            if (String.isNotBlank(riskState)) {
                policy.VRNA__Policy_Issuing_State_picklist__c = riskState;
            }

            insert as user policy;
            return policy.Id;
        } catch (Exception e) {
            RI_ExceptionUtils.throwAuraHandledException('Error creating policy: ' + e.getMessage());
            return null;
        }
    }

    /**
     * @description Creates a Won (bound) policy record from the Policy Information modal.
     * @param accountId    The Account to link the policy to (required)
     * @param policyType   VRNA__Policy_Type__c picklist value (required)
     * @param effectiveDate    ISO date string for VRNA__Effective_Date__c (optional)
     * @param expirationDate   ISO date string for VRNA__Expiration_Date__c (optional)
     * @param carrierId        Account Id for VRNA__Issuing_Carrier__c (optional)
     * @param premiumAmount    Decimal for VRNA__Initial_Premium_Amount__c (optional)
     * @param policyNumber     VRNA__Policy_Number__c value (optional)
     * @param policyBoundDate  ISO date string for Date_Bound__c (optional)
     * @param primaryProducerId User Id for VRNA__Primary_Producer__c (optional)
     * @param accountManagerId User Id for VRNA__Account_Manager__c (optional)
     * @param csrId User Id for Customer_Service_Representative__c, sourced from the Account (optional)
     * @param isCommercial Whether this is a commercial policy
     * @param riskState Policy issuing state picklist value (optional)
     * @return Id of the newly created policy
     */
    @AuraEnabled
    @SuppressWarnings('PMD.ExcessiveParameterList')
    public static String createWonPolicy(
        String accountId,
        String policyType,
        String effectiveDate,
        String expirationDate,
        String carrierId,
        Decimal premiumAmount,
        String policyNumber,
        String policyBoundDate,
        String primaryProducerId,
        String accountManagerId,
        String csrId,
        Boolean isCommercial,
        String riskState
    ) {
        if (String.isBlank(accountId)) {
            RI_ExceptionUtils.throwAuraHandledException('Account ID is required');
        }
        if (String.isBlank(policyType)) {
            RI_ExceptionUtils.throwAuraHandledException('Policy Coverage Type is required');
        }

        try {
            String rtDevName = (isCommercial == true) ? 'Prospective_P_C' : 'Prospective_PL';
            Id recordTypeId = UTILS_RecordTypeCache.getRecordTypeId('VRNA__Policy__c', rtDevName);

            VRNA__Policy__c policy = new VRNA__Policy__c();
            policy.VRNA__Account__c = accountId;
            policy.VRNA__Policy_Type__c = policyType;
            policy.VRNA__Department__c = (isCommercial == true) ? 'Commercial' : 'Personal';
            policy.VRNA__Status__c = 'Proposal';
            policy.RecordTypeId = recordTypeId;
            policy.VRNA__NAICS_Code__c = getAccountNaicsCode(accountId);
            policy.Creation_Source__c = 'QuickCreate';

            if (String.isNotBlank(effectiveDate)) {
                policy.VRNA__Effective_Date__c = Date.valueOf(effectiveDate);
            }
            if (String.isNotBlank(expirationDate)) {
                policy.VRNA__Expiration_Date__c = Date.valueOf(expirationDate);
            }
            if (String.isNotBlank(carrierId)) {
                policy.VRNA__Issuing_Carrier__c = carrierId;
            }
            if (premiumAmount != null) {
                policy.VRNA__Initial_Premium_Amount__c = premiumAmount;
            }
            if (String.isNotBlank(policyNumber)) {
                policy.VRNA__Policy_Number__c = policyNumber;
            }
            if (String.isNotBlank(policyBoundDate)) {
                policy.Date_Bound__c = Date.valueOf(policyBoundDate);
            }
            if (String.isNotBlank(primaryProducerId)) {
                policy.VRNA__Primary_Producer__c = primaryProducerId;
            }
            if (String.isNotBlank(accountManagerId)) {
                policy.VRNA__Account_Manager__c = accountManagerId;
            }
            if (String.isNotBlank(csrId)) {
                policy.Customer_Service_Representative__c = csrId;
            }
            if (String.isNotBlank(riskState)) {
                policy.VRNA__Policy_Issuing_State_picklist__c = riskState;
            }

            insert as user policy;
            return policy.Id;
        } catch (Exception e) {
            RI_ExceptionUtils.throwAuraHandledException('Error creating won policy: ' + e.getMessage());
            return null;
        }
    }

    /**
     * @description Creates child LOB policies linked to a parent package policy.
     *              Marks the parent as Package Parent and creates each child with
     *              inherited fields from the parent.
     * @param parentPolicyId The Id of the parent policy to link children to (required)
     * @param childrenJson   JSON array of ChildPolicyData objects (required)
     * @return Comma-separated list of newly created child policy Ids
     */
    @AuraEnabled
    public static String createChildPolicies(String parentPolicyId, String childrenJson) {
        if (String.isBlank(parentPolicyId)) {
            RI_ExceptionUtils.throwAuraHandledException('Parent Policy ID is required');
        }
        if (String.isBlank(childrenJson)) {
            RI_ExceptionUtils.throwAuraHandledException('Child opportunities data is required');
        }

        List<ChildPolicyData> children = (List<ChildPolicyData>) JSON.deserialize(
            childrenJson,
            List<ChildPolicyData>.class
        );
        if (children.isEmpty()) {
            RI_ExceptionUtils.throwAuraHandledException('At least one child opportunity is required');
        }

        // Validate all children before touching the parent — avoids partial side effects
        // (parent gets updated to Package Parent even when a child is invalid).
        for (ChildPolicyData child : children) {
            if (String.isBlank(child.policyCoverageType)) {
                RI_ExceptionUtils.throwAuraHandledException(
                    'All child opportunities must have a Policy / Coverage Type'
                );
            }
        }

        try {
            VRNA__Policy__c parent = [
                SELECT
                    Id,
                    VRNA__Account__c,
                    VRNA__Department__c,
                    VRNA__Effective_Date__c,
                    VRNA__Expiration_Date__c,
                    VRNA__Primary_Producer__c,
                    VRNA__Account_Manager__c,
                    Customer_Service_Representative__c,
                    VRNA__Policy_Issuing_State_picklist__c,
                    VRNA__Status__c,
                    VRNA__NAICS_Code__c
                FROM VRNA__Policy__c
                WHERE Id = :parentPolicyId
                WITH USER_MODE
                LIMIT 1
            ];

            parent.VRNA__Package_Type__c = 'Package Parent';
            update as user parent;

            Boolean isCommercial = parent.VRNA__Department__c == 'Commercial';
            String lobRtDevName = isCommercial ? 'Prospective_P_C_LOB' : 'Prospective_PL_LOB';
            Id lobRecordTypeId = UTILS_RecordTypeCache.getRecordTypeId('VRNA__Policy__c', lobRtDevName);

            List<VRNA__Policy__c> childPolicies = new List<VRNA__Policy__c>();
            for (ChildPolicyData child : children) {
                VRNA__Policy__c lob = new VRNA__Policy__c();
                lob.VRNA__LOBs_Parent_Policy__c = parentPolicyId;
                lob.VRNA__Package_Type__c = 'Package LOB';
                lob.RecordTypeId = lobRecordTypeId;
                lob.VRNA__Policy_Type__c = child.policyCoverageType;
                lob.VRNA__Target_Premium__c = child.targetPremium;
                if (child.premiumAmount != null) {
                    lob.VRNA__Initial_Premium_Amount__c = child.premiumAmount;
                }
                lob.VRNA__Account__c = parent.VRNA__Account__c;
                lob.VRNA__Department__c = parent.VRNA__Department__c;
                lob.VRNA__Effective_Date__c = parent.VRNA__Effective_Date__c;
                lob.VRNA__Expiration_Date__c = parent.VRNA__Expiration_Date__c;
                lob.VRNA__Primary_Producer__c = parent.VRNA__Primary_Producer__c;
                lob.VRNA__Account_Manager__c = parent.VRNA__Account_Manager__c;
                lob.Customer_Service_Representative__c = parent.Customer_Service_Representative__c;
                lob.VRNA__Policy_Issuing_State_picklist__c = parent.VRNA__Policy_Issuing_State_picklist__c;
                lob.VRNA__Status__c = parent.VRNA__Status__c;
                lob.VRNA__NAICS_Code__c = parent.VRNA__NAICS_Code__c;
                lob.Creation_Source__c = 'QuickCreate';
                childPolicies.add(lob);
            }

            insert as user childPolicies;

            List<String> childIds = new List<String>();
            for (VRNA__Policy__c cp : childPolicies) {
                childIds.add(cp.Id);
            }
            return String.join(childIds, ',');
        } catch (AuraHandledException ahe) {
            throw ahe;
        } catch (Exception e) {
            RI_ExceptionUtils.throwAuraHandledException('Error creating child policies: ' + e.getMessage());
            return null;
        }
    }

    /**
     * @description Retrieves existing child LOB policies for a given parent package policy.
     * @param parentPolicyId The Id of the parent package policy
     * @return List of ChildPolicyResult with id, type, and premium
     */
    @AuraEnabled
    public static List<ChildPolicyResult> getChildPolicies(String parentPolicyId) {
        if (String.isBlank(parentPolicyId)) {
            return new List<ChildPolicyResult>();
        }
        try {
            List<VRNA__Policy__c> children = [
                SELECT Id, VRNA__Policy_Type__c, VRNA__Initial_Premium_Amount__c
                FROM VRNA__Policy__c
                WHERE VRNA__LOBs_Parent_Policy__c = :parentPolicyId AND VRNA__Package_Type__c = 'Package LOB'
                WITH USER_MODE
                ORDER BY CreatedDate ASC
            ];
            List<ChildPolicyResult> results = new List<ChildPolicyResult>();
            for (VRNA__Policy__c child : children) {
                results.add(new ChildPolicyResult(child));
            }
            return results;
        } catch (Exception e) {
            RI_ExceptionUtils.throwAuraHandledException('Error loading child policies: ' + e.getMessage());
            return null;
        }
    }

    /**
     * @description Updates the initial premium amount on existing child LOB policies.
     * @param childPremiumsJson JSON array of ChildPremiumUpdate objects [{id, premiumAmount}]
     */
    @AuraEnabled
    public static void updateChildPolicyPremiums(String childPremiumsJson) {
        if (String.isBlank(childPremiumsJson)) {
            return;
        }
        try {
            List<ChildPremiumUpdate> updates = (List<ChildPremiumUpdate>) JSON.deserialize(
                childPremiumsJson,
                List<ChildPremiumUpdate>.class
            );
            List<VRNA__Policy__c> toUpdate = new List<VRNA__Policy__c>();
            for (ChildPremiumUpdate cpu : updates) {
                if (String.isNotBlank(cpu.id)) {
                    toUpdate.add(new VRNA__Policy__c(Id = cpu.id, VRNA__Initial_Premium_Amount__c = cpu.premiumAmount));
                }
            }
            if (!toUpdate.isEmpty()) {
                update as user toUpdate;
            }
        } catch (Exception e) {
            RI_ExceptionUtils.throwAuraHandledException('Error updating child policy premiums: ' + e.getMessage());
        }
    }

    /**
     * @description Checks for duplicate accounts using the same fuzzy matching logic
     *              as Quick Submission. Delegates to RI_QuickSubmissionDuplicateAccountHelper.
     * @param firstName First name (Personal accounts)
     * @param lastName Last name (Personal accounts)
     * @param companyName Company name (Commercial accounts)
     * @param email Email to check
     * @param phone Phone to check
     * @param department Department (Personal/Commercial)
     * @return RI_QuickSubmissionService.DuplicateAccountResult with duplicate details
     */
    @AuraEnabled
    @SuppressWarnings('PMD.ExcessiveParameterList')
    public static RI_QuickSubmissionService.DuplicateAccountResult checkDuplicateAccount(
        String firstName,
        String lastName,
        String companyName,
        String email,
        String phone,
        String department
    ) {
        try {
            return RI_QuickSubmissionDuplicateAccountHelper.checkDuplicateAccount(
                firstName,
                lastName,
                companyName,
                email,
                phone,
                department
            );
        } catch (Exception e) {
            RI_ExceptionUtils.throwAuraHandledException('Error checking for duplicates: ' + e.getMessage());
            return null;
        }
    }

    /**
     * @description Checks for existing active policies on the same account with the same policy type.
     *              Mirrors the Check_Existing_Policy logic from the Veruna_Personal_Track flow.
     * @param accountId The Account ID to check policies for
     * @param policyType The Policy Type picklist value to match
     * @return DuplicatePolicyCheckResult with duplicate details if found
     */
    @AuraEnabled
    public static DuplicatePolicyCheckResult checkDuplicatePolicy(String accountId, String policyType) {
        try {
            if (String.isBlank(accountId) || String.isBlank(policyType)) {
                return new DuplicatePolicyCheckResult(false, null);
            }

            List<VRNA__Policy__c> existingPolicies = [
                SELECT
                    Id,
                    VRNA__Account__r.Name,
                    VRNA__Policy_Type__c,
                    VRNA__Effective_Date__c,
                    VRNA__Status__c,
                    RecordType.Name
                FROM VRNA__Policy__c
                WHERE
                    VRNA__Account__c = :accountId
                    AND VRNA__Policy_Type__c = :policyType
                    AND VRNA__Status__c != 'Expired'
                    AND VRNA__Status__c != 'Cancelled'
                    AND VRNA__Status__c != 'Pending Cancellation'
                    AND (NOT RecordType.Name LIKE '%Written%')
                WITH USER_MODE
                ORDER BY LastModifiedDate DESC
                LIMIT 1
            ];

            if (existingPolicies.isEmpty()) {
                return new DuplicatePolicyCheckResult(false, null);
            }

            VRNA__Policy__c policy = existingPolicies[0];
            DuplicatePolicyCheckResult result = new DuplicatePolicyCheckResult(true, policy);
            result.policyId = policy.Id;
            result.accountName = policy.VRNA__Account__r?.Name;
            result.policyType = policy.VRNA__Policy_Type__c;
            result.effectiveDate = policy.VRNA__Effective_Date__c != null
                ? String.valueOf(policy.VRNA__Effective_Date__c)
                : null;
            result.stage = policy.VRNA__Status__c;
            return result;
        } catch (Exception e) {
            RI_ExceptionUtils.throwAuraHandledException('Error checking for duplicate policy: ' + e.getMessage());
            return null;
        }
    }

    /**
     * @description Updates an existing policy record with new form values instead of creating a duplicate.
     * @param policyId The Id of the existing policy to update
     * @param effectiveDate ISO date string for VRNA__Effective_Date__c (optional)
     * @param expirationDate ISO date string for VRNA__Expiration_Date__c (optional)
     * @param targetPremium Decimal for VRNA__Target_Premium__c (optional)
     * @param premiumAmount Decimal for VRNA__Initial_Premium_Amount__c (optional)
     * @param carrierId Account Id for VRNA__Issuing_Carrier__c (optional)
     * @param policyNumber VRNA__Policy_Number__c value (optional)
     * @param policyBoundDate ISO date string for Date_Bound__c (optional)
     * @param primaryProducerId User Id for VRNA__Primary_Producer__c (optional)
     * @param accountManagerId User Id for VRNA__Account_Manager__c (optional)
     * @return Id of the updated policy
     */
    @AuraEnabled
    @SuppressWarnings('PMD.ExcessiveParameterList')
    public static String updateExistingPolicy(
        String policyId,
        String effectiveDate,
        String expirationDate,
        Decimal targetPremium,
        Decimal premiumAmount,
        String carrierId,
        String policyNumber,
        String policyBoundDate,
        String primaryProducerId,
        String accountManagerId
    ) {
        if (String.isBlank(policyId)) {
            RI_ExceptionUtils.throwAuraHandledException('Policy ID is required');
        }

        try {
            VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c WHERE Id = :policyId WITH USER_MODE LIMIT 1];

            if (String.isNotBlank(effectiveDate)) {
                policy.VRNA__Effective_Date__c = Date.valueOf(effectiveDate);
            }
            if (String.isNotBlank(expirationDate)) {
                policy.VRNA__Expiration_Date__c = Date.valueOf(expirationDate);
            }
            if (targetPremium != null) {
                policy.VRNA__Target_Premium__c = targetPremium;
            }
            if (premiumAmount != null) {
                policy.VRNA__Initial_Premium_Amount__c = premiumAmount;
            }
            if (String.isNotBlank(carrierId)) {
                policy.VRNA__Issuing_Carrier__c = carrierId;
            }
            if (String.isNotBlank(policyNumber)) {
                policy.VRNA__Policy_Number__c = policyNumber;
            }
            if (String.isNotBlank(policyBoundDate)) {
                policy.Date_Bound__c = Date.valueOf(policyBoundDate);
            }
            if (String.isNotBlank(primaryProducerId)) {
                policy.VRNA__Primary_Producer__c = primaryProducerId;
            }
            if (String.isNotBlank(accountManagerId)) {
                policy.VRNA__Account_Manager__c = accountManagerId;
            }

            update as user policy;
            return policy.Id;
        } catch (Exception e) {
            RI_ExceptionUtils.throwAuraHandledException('Error updating existing policy: ' + e.getMessage());
            return null;
        }
    }

    /**
     * @description Retrieves the Primary Producer and Account Manager for prefill.
     *              Primary Producer = logged-in User Id (if user is a producer).
     *              Account Manager  = VRNA__Account_Manager__c for Personal accounts,
     *                                 CL_Account_Manager__c for Commercial accounts,
     *                                 from the logged-in user's Employee Account record.
     *              Mirrors the logic in Veruna_Personal_Track flow.
     * @param isCommercial True for commercial (Business) accounts, false for personal
     * @return Map with keys 'primaryProducerId' and 'accountManagerId'
     */
    @AuraEnabled(cacheable=true)
    @SuppressWarnings('PMD.ApexCRUDViolation')
    public static Map<String, String> getLoggedInUserEmployeeInfo(Boolean isCommercial) {
        Map<String, String> result = new Map<String, String>();
        try {
            Id currentUserId = UserInfo.getUserId();

            // Primary Producer = current user if they are flagged as a producer
            User currentUser = [
                SELECT Id, VRNA__Producer__c
                FROM User
                WHERE Id = :currentUserId
                LIMIT 1
            ];
            if (currentUser.VRNA__Producer__c == true) {
                result.put('primaryProducerId', String.valueOf(currentUserId));
            }

            // Account Manager field differs by line of business
            List<Account> employeeAccounts = [
                SELECT Id, VRNA__Account_Manager__c, CL_Account_Manager__c, Trucking_Account_Manager__c
                FROM Account
                WHERE VRNA__Producers_User_Record__c = :currentUserId AND VRNA__Account_Manager__c != NULL
                ORDER BY CreatedDate DESC
                LIMIT 1
            ];
            if (!employeeAccounts.isEmpty()) {
                Account emp = employeeAccounts[0];
                Id accountManagerId = (isCommercial == true) ? emp.CL_Account_Manager__c : emp.VRNA__Account_Manager__c;
                if (accountManagerId != null) {
                    result.put('accountManagerId', String.valueOf(accountManagerId));
                }
                if (emp.Trucking_Account_Manager__c != null) {
                    result.put('truckingAccountManagerId', String.valueOf(emp.Trucking_Account_Manager__c));
                }
            }
        } catch (Exception e) {
            //NOPMD - EmptyCatchBlock: intentionally swallowed; return empty map on failure
            // Fields remain unpopulated — non-critical prefill data
        }
        return result;
    }

    /**
     * @description Wrapper class for Account data displayed in the UI
     */
    public class AccountWrapper {
        @AuraEnabled
        public String id;
        @AuraEnabled
        public String name;
        @AuraEnabled
        public String accountType;
        @AuraEnabled
        public Boolean isPersonal;
        @AuraEnabled
        public Boolean isCommercial;
        @AuraEnabled
        public String formattedAddress;
        @AuraEnabled
        public String phone;
        @AuraEnabled
        public String email;
    }

    /**
     * @description Wrapper class for Account creation results
     */
    public class AccountCreationResult {
        @AuraEnabled
        public String accountId;
        @AuraEnabled
        public String contactId;
        @AuraEnabled
        public String accountName;
        @AuraEnabled
        public Boolean isSuccess;
        @AuraEnabled
        public Boolean hasDuplicate;
        @AuraEnabled
        public Account duplicateAccount;
    }

    /**
     * @description Result wrapper for duplicate policy check
     */
    public class DuplicatePolicyCheckResult {
        @AuraEnabled
        public Boolean hasDuplicate;
        @AuraEnabled
        public String policyId;
        @AuraEnabled
        public String accountName;
        @AuraEnabled
        public String policyType;
        @AuraEnabled
        public String effectiveDate;
        @AuraEnabled
        public String stage;

        /** @description Constructs a duplicate policy check result */
        public DuplicatePolicyCheckResult(Boolean hasDuplicate, VRNA__Policy__c policy) {
            this.hasDuplicate = hasDuplicate;
        }
    }

    /**
     * @description DTO for child opportunity data passed from LWC as JSON
     */
    public class ChildPolicyData {
        @AuraEnabled
        public String policyCoverageType;
        @AuraEnabled
        public Decimal targetPremium;
        @AuraEnabled
        public Decimal premiumAmount;
    }

    /**
     * @description Result wrapper for child policy query
     */
    public class ChildPolicyResult {
        @AuraEnabled
        public String id;
        @AuraEnabled
        public String policyCoverageType;
        @AuraEnabled
        public Decimal premiumAmount;

        /** @description Constructs result from a policy record */
        public ChildPolicyResult(VRNA__Policy__c p) {
            this.id = p.Id;
            this.policyCoverageType = p.VRNA__Policy_Type__c;
            this.premiumAmount = p.VRNA__Initial_Premium_Amount__c;
        }
    }

    /**
     * @description DTO for child policy premium bulk updates
     */
    public class ChildPremiumUpdate {
        @AuraEnabled
        public String id;
        @AuraEnabled
        public Decimal premiumAmount;
    }

    @SuppressWarnings('PMD.ApexCRUDViolation')
    private static String getAccountNaicsCode(String accountId) {
        if (String.isBlank(accountId)) {
            return null;
        }

        try {
            List<Account> accounts = [
                SELECT Business_NAICS_Code__r.NAICS_Code__c
                FROM Account
                WHERE Id = :accountId
                WITH USER_MODE
                LIMIT 1
            ];

            if (accounts.isEmpty()) {
                return null;
            }

            return accounts[0].Business_NAICS_Code__r != null ? accounts[0].Business_NAICS_Code__r.NAICS_Code__c : null;
        } catch (Exception e) {
            return null;
        }
    }
}
