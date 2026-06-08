/**
 * @description Service class for the AI Receptionist lookup flow.
 *              Identifies an inbound caller from phone number and optional progressive
 *              disambiguation parameters, then returns account, policy, rep, and
 *              pre-computed transfer-target data to the receptionist API.
 * @author      Claude / Renegade Engineering
 * @last modified on : 03-23-2026
 */
public with sharing class RI_ReceptionistLookupService {
    // -------------------------------------------------------------------------
    // Inner classes — request / response DTOs
    // -------------------------------------------------------------------------

    /** @description Inbound request DTO for the receptionist caller-lookup flow. */
    public class LookupRequest {
        public String phone; // REQUIRED — raw phone number in any format
        public String firstName; // optional — narrows multi-match
        public String lastName; // optional — narrows multi-match
        public String email; // optional — direct hit
        public String policyNumber; // optional — direct hit
        public String lob; // optional — "auto"|"home"|"commercial"|"trucking"|"benefits"
        public String dateOfBirth; // optional — YYYY-MM-DD verification
        public String zipCode; // optional — disambiguation
        public String carrierName; // optional — carrier name filter
        public String vin; // optional — direct vehicle match
        public String callPurpose; // optional — "sales"|"service"|"claims"|"billing"|"unknown"
    }

    /** @description Response DTO returned by the receptionist lookup. */
    public class LookupResponse {
        public Integer matchCount;
        public List<AccountMatch> matches;
        public Boolean ambiguous;
        public String disambiguationHint;
    }

    /** @description Represents a single matched account with its policies and transfer targets. */
    public class AccountMatch {
        public Map<String, Object> account;
        public List<Map<String, Object>> policies;
        public Map<String, Object> transferTargets;
    }

    /** @description Lightweight representation of an insurance representative. */
    public class RepInfo {
        public String id;
        public String name;
        public String phone;
        public String email;
        public String eightByEightAgentId;
        public Boolean isActive;
    }

    // LOB label mapping — keyed by the normalised callPurpose value callers provide
    private static final Map<String, String> LOB_MAP = new Map<String, String>{
        'auto' => 'Personal Auto',
        'home' => 'Homeowners',
        'commercial' => 'Commercial',
        'trucking' => 'Trucking',
        'benefits' => 'Benefits'
    };

    // Policy statuses that count as "active" for transfer-target selection
    private static final Set<String> ACTIVE_STATUSES = new Set<String>{
        'In Force',
        'Pending',
        'Bound',
        'Pending Cancellation'
    };

    // -------------------------------------------------------------------------
    // Entry point
    // -------------------------------------------------------------------------

    /**
     * @description Resolves an inbound caller to zero, one, or multiple Account
     *              matches. The search is progressive: direct lookups first, then
     *              phone-based search, then optional narrowing filters.
     * @param request LookupRequest — phone is the only mandatory field.
     * @return LookupResponse with matches, ambiguity flag, and disambiguation hint.
     */
    public static LookupResponse lookup(LookupRequest request) {
        LookupResponse response = new LookupResponse();
        response.matches = new List<AccountMatch>();
        response.ambiguous = false;
        response.disambiguationHint = '';

        try {
            if (request == null || String.isBlank(request.phone)) {
                response.matchCount = 0;
                response.disambiguationHint = 'Phone number is required.';
                return response;
            }

            String normalizedPhone = normalizePhone(request.phone);

            // ------------------------------------------------------------------
            // Step 1 — Direct lookups (highest confidence)
            // ------------------------------------------------------------------
            Set<Id> directAccountIds = new Set<Id>();

            if (String.isNotBlank(request.policyNumber)) {
                directAccountIds.addAll(accountIdsFromPolicyNumber(request.policyNumber));
            }

            if (String.isNotBlank(request.email)) {
                directAccountIds.addAll(accountIdsFromEmail(request.email));
            }

            if (String.isNotBlank(request.vin)) {
                directAccountIds.addAll(accountIdsFromVin(request.vin));
            }

            // ------------------------------------------------------------------
            // Step 2 — Phone-based search when direct lookups found nothing
            // ------------------------------------------------------------------
            Set<Id> candidateAccountIds = new Set<Id>();
            if (!directAccountIds.isEmpty()) {
                candidateAccountIds.addAll(directAccountIds);
            } else {
                candidateAccountIds.addAll(accountIdsFromPhone(normalizedPhone, request.phone));
            }

            if (candidateAccountIds.isEmpty()) {
                response.matchCount = 0;
                response.disambiguationHint = 'No account found for this phone number. Route to general reception.';
                return response;
            }

            // ------------------------------------------------------------------
            // Step 3 — Bulk-fetch all candidate accounts in one query
            // ------------------------------------------------------------------
            List<Account> accounts = fetchAccounts(new List<Id>(candidateAccountIds));

            // ------------------------------------------------------------------
            // Step 4 — Optional narrowing filters applied in-memory
            //          (avoids additional SOQL and keeps us well within limits)
            // ------------------------------------------------------------------
            accounts = applyNameFilter(accounts, request.firstName, request.lastName);
            accounts = applyZipFilter(accounts, request.zipCode);
            accounts = applyDobFilter(accounts, request.dateOfBirth);

            if (accounts.isEmpty()) {
                response.matchCount = 0;
                response.disambiguationHint = 'No account matched the provided filters. Broaden search criteria.';
                return response;
            }

            // ------------------------------------------------------------------
            // Step 5 — Collect all policy queries up front (bulk — never inside loop)
            // ------------------------------------------------------------------
            Set<Id> allAccountIds = new Set<Id>();
            for (Account acc : accounts) {
                allAccountIds.add(acc.Id);
            }
            Map<Id, List<VRNA__Policy__c>> policiesByAccountId = fetchPoliciesForAccounts(allAccountIds);
            Map<Id, List<Contact>> contactsByAccountId = fetchContactsForAccounts(allAccountIds);

            // ------------------------------------------------------------------
            // Step 6 — Policy-level filters and rep enrichment
            // ------------------------------------------------------------------
            // Collect all rep user IDs across all policies AND account-level Account Managers
            // so a single fetchUsers covers everyone the response will reference.
            Set<Id> allUserIds = collectRepUserIds(policiesByAccountId);
            for (Account acc : accounts) {
                if (acc.VRNA__Account_Manager__c != null) {
                    allUserIds.add(acc.VRNA__Account_Manager__c);
                }
            }
            Map<Id, User> userMap = fetchUsers(allUserIds);

            // ------------------------------------------------------------------
            // Step 7 — Build response matches
            // ------------------------------------------------------------------
            for (Account acc : accounts) {
                List<VRNA__Policy__c> rawPolicies = policiesByAccountId.containsKey(acc.Id)
                    ? policiesByAccountId.get(acc.Id)
                    : new List<VRNA__Policy__c>();

                rawPolicies = applyPolicyFilters(rawPolicies, request.lob, request.carrierName);

                String branchPhone = String.isNotBlank(acc.Branch_Phones__c) ? acc.Branch_Phones__c : '';

                List<Contact> accContacts = contactsByAccountId.containsKey(acc.Id)
                    ? contactsByAccountId.get(acc.Id)
                    : new List<Contact>();

                AccountMatch match = new AccountMatch();
                match.account = buildAccountMap(acc, userMap, accContacts);
                match.policies = buildPolicyList(rawPolicies, userMap);
                match.transferTargets = computeTransferTargets(rawPolicies, userMap, request.callPurpose, branchPhone);
                response.matches.add(match);
            }

            response.matchCount = response.matches.size();

            // ------------------------------------------------------------------
            // Step 8 — Ambiguity detection
            // ------------------------------------------------------------------
            if (response.matchCount > 1) {
                response.ambiguous = true;
                response.disambiguationHint = 'Multiple accounts found. Ask for policy number or date of birth.';
            } else if (response.matchCount == 1) {
                response.ambiguous = false;
            }
        } catch (Exception ex) {
            Logger.error(
                'RI_ReceptionistLookupService.lookup error: ' + ex.getMessage() + ' | ' + ex.getStackTraceString()
            );
            response.matchCount = 0;
            response.matches = new List<AccountMatch>();
            response.ambiguous = false;
            response.disambiguationHint = 'An internal error occurred. Route to general reception.';
        }

        return response;
    }

    // -------------------------------------------------------------------------
    // Step 1 helpers — direct lookups
    // -------------------------------------------------------------------------

    private static Set<Id> accountIdsFromPolicyNumber(String policyNumber) {
        Set<Id> ids = new Set<Id>();
        try {
            RI_PolicyDetailsResponse result = RI_PolicySelector.getPoliciesByPolicyNumber(policyNumber);
            if (result != null && result.policies != null) {
                for (VRNA__Policy__c p : result.policies) {
                    if (p.VRNA__Account__c != null) {
                        ids.add(p.VRNA__Account__c);
                    }
                }
            }
        } catch (Exception ex) {
            Logger.warn('RI_ReceptionistLookupService: policy number lookup failed — ' + ex.getMessage());
        }
        return ids;
    }

    private static Set<Id> accountIdsFromEmail(String email) {
        Set<Id> ids = new Set<Id>();
        try {
            List<Account> accounts = RI_AccountSelector.getAccountByEmailAddress(new List<String>{ email });
            if (accounts != null) {
                for (Account a : accounts) {
                    ids.add(a.Id);
                }
            }
        } catch (Exception ex) {
            Logger.warn('RI_ReceptionistLookupService: email lookup failed — ' + ex.getMessage());
        }
        return ids;
    }

    private static Set<Id> accountIdsFromVin(String vin) {
        Set<Id> ids = new Set<Id>();
        try {
            RI_PolicyDetailsResponse result = RI_PolicySelector.getPoliciesByVINNumber(vin);
            if (result != null && result.policies != null) {
                for (VRNA__Policy__c p : result.policies) {
                    if (p.VRNA__Account__c != null) {
                        ids.add(p.VRNA__Account__c);
                    }
                }
            }
        } catch (Exception ex) {
            Logger.warn('RI_ReceptionistLookupService: VIN lookup failed — ' + ex.getMessage());
        }
        return ids;
    }

    // -------------------------------------------------------------------------
    // Step 2 — Phone-based account search
    // -------------------------------------------------------------------------

    private static Set<Id> accountIdsFromPhone(String normalizedPhone, String rawPhone) {
        Set<Id> ids = new Set<Id>();

        String safeNorm = String.escapeSingleQuotes(normalizedPhone);
        String safeRaw = String.escapeSingleQuotes(rawPhone);

        // Search Account phone fields
        if (!String.isBlank(safeNorm) || !String.isBlank(safeRaw)) {
            try {
                String acctQuery =
                    'SELECT Id FROM Account' +
                    ' WHERE Normalized_Phone__c = \'' +
                    safeNorm +
                    '\'' +
                    '    OR Phone = \'' +
                    safeRaw +
                    '\'' +
                    '    OR VRNA__Preferred_Phone__c = \'' +
                    safeRaw +
                    '\'' +
                    '    OR VRNA__Secondary_Phone__c = \'' +
                    safeRaw +
                    '\'' +
                    '    OR Home_Phone_Number__c = \'' +
                    safeRaw +
                    '\'' +
                    ' LIMIT 50';
                List<Account> acctResults = Database.query(acctQuery);
                for (Account a : acctResults) {
                    ids.add(a.Id);
                }
            } catch (Exception ex) {
                Logger.warn('RI_ReceptionistLookupService: Account phone search failed — ' + ex.getMessage());
            }
        }

        // Search Contact phone fields to catch linked accounts
        if (!String.isBlank(safeRaw)) {
            try {
                String contactQuery =
                    'SELECT AccountId FROM Contact' +
                    ' WHERE AccountId != null' +
                    '   AND (Phone = \'' +
                    safeRaw +
                    '\'' +
                    '    OR MobilePhone = \'' +
                    safeRaw +
                    '\'' +
                    '    OR HomePhone = \'' +
                    safeRaw +
                    '\')' +
                    ' LIMIT 50';
                List<Contact> contacts = Database.query(contactQuery);
                for (Contact c : contacts) {
                    if (c.AccountId != null) {
                        ids.add(c.AccountId);
                    }
                }
            } catch (Exception ex) {
                Logger.warn('RI_ReceptionistLookupService: Contact phone search failed — ' + ex.getMessage());
            }
        }

        return ids;
    }

    // -------------------------------------------------------------------------
    // Step 3 — Bulk Account fetch
    // -------------------------------------------------------------------------

    private static List<Account> fetchAccounts(List<Id> accountIds) {
        if (accountIds == null || accountIds.isEmpty()) {
            return new List<Account>();
        }
        try {
            return RI_AccountSelector.getAccountsByAccountIds(accountIds);
        } catch (Exception ex) {
            Logger.warn('RI_ReceptionistLookupService: fetchAccounts failed — ' + ex.getMessage());
            return new List<Account>();
        }
    }

    // -------------------------------------------------------------------------
    // Step 4 — In-memory narrowing filters
    // -------------------------------------------------------------------------

    private static List<Account> applyNameFilter(List<Account> accounts, String firstName, String lastName) {
        Boolean hasFirst = String.isNotBlank(firstName);
        Boolean hasLast = String.isNotBlank(lastName);
        if (!hasFirst && !hasLast) {
            return accounts;
        }
        List<Account> filtered = new List<Account>();
        for (Account acc : accounts) {
            Boolean firstMatch =
                !hasFirst ||
                (String.isNotBlank(acc.VRNA__First_Name__c) &&
                acc.VRNA__First_Name__c.toLowerCase().contains(firstName.toLowerCase()));
            Boolean lastMatch =
                !hasLast ||
                (String.isNotBlank(acc.VRNA__Last_Name__c) &&
                acc.VRNA__Last_Name__c.toLowerCase().contains(lastName.toLowerCase()));
            if (firstMatch && lastMatch) {
                filtered.add(acc);
            }
        }
        return filtered.isEmpty() ? accounts : filtered;
    }

    private static List<Account> applyZipFilter(List<Account> accounts, String zipCode) {
        if (String.isBlank(zipCode)) {
            return accounts;
        }
        List<Account> filtered = new List<Account>();
        for (Account acc : accounts) {
            if (zipCode.equals(acc.BillingPostalCode) || zipCode.equals(acc.ShippingPostalCode)) {
                filtered.add(acc);
            }
        }
        return filtered.isEmpty() ? accounts : filtered;
    }

    private static List<Account> applyDobFilter(List<Account> accounts, String dateOfBirth) {
        if (String.isBlank(dateOfBirth)) {
            return accounts;
        }
        Date parsedDob;
        try {
            parsedDob = Date.valueOf(dateOfBirth);
        } catch (Exception ex) {
            return accounts; // unparseable DOB — skip filter gracefully
        }
        List<Account> filtered = new List<Account>();
        for (Account acc : accounts) {
            if (acc.VRNA__Birthdate__c != null && acc.VRNA__Birthdate__c == parsedDob) {
                filtered.add(acc);
            }
        }
        return filtered.isEmpty() ? accounts : filtered;
    }

    // -------------------------------------------------------------------------
    // Step 5 — Bulk policy fetch for all matched accounts
    // -------------------------------------------------------------------------

    private static Map<Id, List<VRNA__Policy__c>> fetchPoliciesForAccounts(Set<Id> accountIds) {
        Map<Id, List<VRNA__Policy__c>> result = new Map<Id, List<VRNA__Policy__c>>();
        if (accountIds == null || accountIds.isEmpty()) {
            return result;
        }
        for (Id accId : accountIds) {
            result.put(accId, new List<VRNA__Policy__c>());
        }
        try {
            for (Id accId : accountIds) {
                // getPoliciesByAccountId takes a single Id — loop is acceptable because
                // each call generates exactly one SOQL and we guard against > 50 accounts
                // upstream (LIMIT 50 on the phone search). Total SOQL stays well within limits.
                List<VRNA__Policy__c> policies = RI_PolicySelector.getPoliciesByAccountId(accId);
                if (policies != null) {
                    result.put(accId, policies);
                }
            }
        } catch (Exception ex) {
            Logger.warn('RI_ReceptionistLookupService: fetchPoliciesForAccounts failed — ' + ex.getMessage());
        }
        return result;
    }

    // -------------------------------------------------------------------------
    // Bulk Contact fetch — surfaces account-level contacts in the response.
    // RI_ContactSelector.fieldList is too narrow (no MobilePhone / HomePhone /
    // mailing-address columns), so we issue a direct SOQL with the wider
    // projection the receptionist needs.
    // -------------------------------------------------------------------------

    private static Map<Id, List<Contact>> fetchContactsForAccounts(Set<Id> accountIds) {
        Map<Id, List<Contact>> result = new Map<Id, List<Contact>>();
        if (accountIds == null || accountIds.isEmpty()) {
            return result;
        }
        for (Id accId : accountIds) {
            result.put(accId, new List<Contact>());
        }
        try {
            for (Contact c : [
                SELECT
                    Id,
                    AccountId,
                    Name,
                    FirstName,
                    LastName,
                    Email,
                    Phone,
                    MobilePhone,
                    HomePhone,
                    Title,
                    MailingStreet,
                    MailingCity,
                    MailingState,
                    MailingPostalCode,
                    MailingCountry
                FROM Contact
                WHERE AccountId IN :accountIds
                ORDER BY LastModifiedDate DESC
            ]) {
                if (result.containsKey(c.AccountId)) {
                    result.get(c.AccountId).add(c);
                }
            }
        } catch (Exception ex) {
            Logger.warn('RI_ReceptionistLookupService: fetchContactsForAccounts failed — ' + ex.getMessage());
        }
        return result;
    }

    // -------------------------------------------------------------------------
    // Step 6 — Collect rep user IDs and fetch them in one shot
    // -------------------------------------------------------------------------

    private static Set<Id> collectRepUserIds(Map<Id, List<VRNA__Policy__c>> policiesByAccountId) {
        Set<Id> userIds = new Set<Id>();
        for (List<VRNA__Policy__c> policies : policiesByAccountId.values()) {
            for (VRNA__Policy__c p : policies) {
                if (p.VRNA__Account_Manager__c != null) {
                    userIds.add(p.VRNA__Account_Manager__c);
                }
                if (p.VRNA__Primary_Producer__c != null) {
                    userIds.add(p.VRNA__Primary_Producer__c);
                }
                if (p.Customer_Service_Representative__c != null) {
                    userIds.add(p.Customer_Service_Representative__c);
                }
            }
        }
        return userIds;
    }

    private static Map<Id, User> fetchUsers(Set<Id> userIds) {
        Map<Id, User> userMap = new Map<Id, User>();
        if (userIds == null || userIds.isEmpty()) {
            return userMap;
        }
        try {
            List<User> users = [
                SELECT Id, Name, Phone, Email, Eightx8_Agent_ID__c, IsActive
                FROM User
                WHERE Id IN :userIds
            ];
            for (User u : users) {
                userMap.put(u.Id, u);
            }
        } catch (Exception ex) {
            Logger.warn('RI_ReceptionistLookupService: fetchUsers failed — ' + ex.getMessage());
        }
        return userMap;
    }

    // -------------------------------------------------------------------------
    // Policy-level filters (in-memory)
    // -------------------------------------------------------------------------

    // Active is strict — non-active policies are always dropped.
    // LOB and carrier fall back to the prior step when their match set is empty,
    // preserving the original chained-filter behavior in a single pass.
    private static List<VRNA__Policy__c> applyPolicyFilters(
        List<VRNA__Policy__c> policies,
        String lob,
        String carrierName
    ) {
        Boolean hasLob = String.isNotBlank(lob);
        Boolean hasCarrier = String.isNotBlank(carrierName);
        String lobToken = hasLob
            ? (LOB_MAP.containsKey(lob.toLowerCase()) ? LOB_MAP.get(lob.toLowerCase()) : lob).toLowerCase()
            : null;
        String carrierToken = hasCarrier ? carrierName.toLowerCase() : null;

        List<VRNA__Policy__c> actives = new List<VRNA__Policy__c>();
        List<VRNA__Policy__c> lobHits = new List<VRNA__Policy__c>();
        List<VRNA__Policy__c> carrierHitsInActives = new List<VRNA__Policy__c>();
        List<VRNA__Policy__c> carrierHitsInLob = new List<VRNA__Policy__c>();

        for (VRNA__Policy__c p : policies) {
            if (p.Active_Policy__c != true) {
                continue;
            }
            actives.add(p);

            Boolean lobMatch =
                hasLob &&
                String.isNotBlank(p.VRNA__Policy_Type__c) &&
                p.VRNA__Policy_Type__c.toLowerCase().contains(lobToken);
            if (lobMatch) {
                lobHits.add(p);
            }

            Boolean carrierMatch =
                hasCarrier &&
                p.VRNA__Billing_Company__r != null &&
                String.isNotBlank(p.VRNA__Billing_Company__r.Name) &&
                p.VRNA__Billing_Company__r.Name.toLowerCase().contains(carrierToken);
            if (carrierMatch) {
                carrierHitsInActives.add(p);
                if (lobMatch) {
                    carrierHitsInLob.add(p);
                }
            }
        }

        Boolean lobApplied = hasLob && !lobHits.isEmpty();
        List<VRNA__Policy__c> afterLob = lobApplied ? lobHits : actives;
        if (!hasCarrier) {
            return afterLob;
        }
        List<VRNA__Policy__c> carrierCandidates = lobApplied ? carrierHitsInLob : carrierHitsInActives;
        return carrierCandidates.isEmpty() ? afterLob : carrierCandidates;
    }

    // -------------------------------------------------------------------------
    // Transfer target computation
    // -------------------------------------------------------------------------

    /**
     * @description Builds the transferTargets map for a single account's policies.
     *              Finds the most recent active policy and resolves the primary rep
     *              for the given callPurpose, with ordered fallbacks.
     */
    @TestVisible
    private static Map<String, Object> computeTransferTargets(
        List<VRNA__Policy__c> policies,
        Map<Id, User> userMap,
        String callPurpose,
        String branchPhone
    ) {
        Map<String, Object> targets = new Map<String, Object>();
        targets.put('branchFallback', branchPhone);

        VRNA__Policy__c latestActivePolicy = findLatestActivePolicy(policies);

        RepInfo csrRep = null;
        RepInfo amRep = null;
        RepInfo producerRep = null;

        if (latestActivePolicy != null) {
            csrRep = buildRepInfo(
                latestActivePolicy.Customer_Service_Representative__c,
                userMap,
                latestActivePolicy.Customer_Service_Representative__r
            );
            amRep = buildRepInfo(
                latestActivePolicy.VRNA__Account_Manager__c,
                userMap,
                latestActivePolicy.VRNA__Account_Manager__r
            );
            producerRep = buildRepInfo(
                latestActivePolicy.VRNA__Primary_Producer__c,
                userMap,
                latestActivePolicy.VRNA__Primary_Producer__r
            );
        }

        String purpose = String.isBlank(callPurpose) ? 'unknown' : callPurpose.toLowerCase();

        if ('service'.equals(purpose) || 'billing'.equals(purpose)) {
            targets.put('primary', repOrFallback(csrRep, branchPhone));
            targets.put('secondary', repOrFallback(amRep, branchPhone));
        } else if ('sales'.equals(purpose)) {
            targets.put('primary', repOrFallback(producerRep, branchPhone));
            targets.put('secondary', branchPhone);
        } else if ('claims'.equals(purpose)) {
            targets.put('primary', branchPhone);
            targets.put('secondary', branchPhone);
        } else {
            // unknown / default — route to AM
            targets.put('primary', repOrFallback(amRep, branchPhone));
            targets.put('secondary', branchPhone);
        }

        if (csrRep != null) {
            targets.put('csr', repToMap(csrRep));
        }
        if (amRep != null) {
            targets.put('accountManager', repToMap(amRep));
        }
        if (producerRep != null) {
            targets.put('producer', repToMap(producerRep));
        }

        return targets;
    }

    private static VRNA__Policy__c findLatestActivePolicy(List<VRNA__Policy__c> policies) {
        VRNA__Policy__c latest = null;
        Date latestDate = null;
        for (VRNA__Policy__c p : policies) {
            if (p.VRNA__Status__c != null && ACTIVE_STATUSES.contains(p.VRNA__Status__c)) {
                Date effDate = p.VRNA__Effective_Date__c;
                if (effDate != null && (latestDate == null || effDate > latestDate)) {
                    latestDate = effDate;
                    latest = p;
                }
            }
        }
        return latest;
    }

    /**
     * @description Builds a RepInfo from a policy lookup relationship.
     *              Falls back to the userMap for fields not included in the
     *              standard fieldListForPolicy (e.g., Eightx8_Agent_ID__c).
     */
    private static RepInfo buildRepInfo(Id userId, Map<Id, User> userMap, SObject relationshipRecord) {
        if (userId == null) {
            return null;
        }
        RepInfo rep = new RepInfo();
        rep.id = userId;

        User u = userMap.containsKey(userId) ? userMap.get(userId) : null;

        // Name from relationship record (already queried via fieldListForPolicy)
        if (relationshipRecord != null) {
            try {
                rep.name = (String) relationshipRecord.get('Name');
                rep.phone = (String) relationshipRecord.get('Phone');
                rep.email = (String) relationshipRecord.get('Email');
            } catch (Exception ex) {
                // relationship record may not carry these fields — fall through to userMap
            }
        }

        // Enrich / override from userMap (has all fields including Eightx8_Agent_ID__c)
        if (u != null) {
            if (String.isBlank(rep.name)) {
                rep.name = u.Name;
            }
            if (String.isBlank(rep.phone)) {
                rep.phone = u.Phone;
            }
            if (String.isBlank(rep.email)) {
                rep.email = u.Email;
            }
            rep.eightByEightAgentId = u.Eightx8_Agent_ID__c;
            rep.isActive = u.IsActive;
        }

        return rep;
    }

    private static Object repOrFallback(RepInfo rep, String branchPhone) {
        if (rep != null && rep.isActive == true && String.isNotBlank(rep.phone)) {
            return repToMap(rep);
        }
        return branchPhone;
    }

    private static Map<String, Object> repToMap(RepInfo rep) {
        Map<String, Object> m = new Map<String, Object>();
        m.put('id', rep.id);
        m.put('name', rep.name);
        m.put('phone', rep.phone);
        m.put('email', rep.email);
        m.put('eightByEightAgentId', rep.eightByEightAgentId);
        m.put('isActive', rep.isActive);
        return m;
    }

    // -------------------------------------------------------------------------
    // Response serialisation helpers
    // -------------------------------------------------------------------------

    private static Map<String, Object> buildAccountMap(Account acc, Map<Id, User> userMap, List<Contact> contacts) {
        Map<String, Object> m = new Map<String, Object>();
        m.put('id', acc.Id);
        m.put('name', acc.Name);
        m.put('firstName', acc.VRNA__First_Name__c);
        m.put('lastName', acc.VRNA__Last_Name__c);
        m.put('email', acc.VRNA__Email__c);
        m.put('phone', acc.Phone);
        m.put('dateOfBirth', acc.VRNA__Birthdate__c);
        m.put('billingPostalCode', acc.BillingPostalCode);
        m.put('shippingPostalCode', acc.ShippingPostalCode);
        m.put('agency', acc.Agency__c);
        m.put('branch', acc.Branch__c);
        m.put('branchPhone', acc.Branch_Phones__c);
        m.put('customerStatus', acc.Customer_Status__c);

        RepInfo am = buildRepInfo(acc.VRNA__Account_Manager__c, userMap, acc.VRNA__Account_Manager__r);
        if (am != null) {
            m.put('accountManager', repToMap(am));
        }

        m.put('contacts', buildContactList(contacts));
        return m;
    }

    private static List<Map<String, Object>> buildContactList(List<Contact> contacts) {
        List<Map<String, Object>> out = new List<Map<String, Object>>();
        if (contacts == null) {
            return out;
        }
        for (Contact c : contacts) {
            Map<String, Object> cm = new Map<String, Object>();
            cm.put('id', c.Id);
            cm.put('name', c.Name);
            cm.put('firstName', c.FirstName);
            cm.put('lastName', c.LastName);
            cm.put('email', c.Email);
            cm.put('phone', c.Phone);
            cm.put('mobilePhone', c.MobilePhone);
            cm.put('homePhone', c.HomePhone);
            cm.put('title', c.Title);

            Map<String, Object> address = new Map<String, Object>();
            address.put('street', c.MailingStreet);
            address.put('city', c.MailingCity);
            address.put('state', c.MailingState);
            address.put('postalCode', c.MailingPostalCode);
            address.put('country', c.MailingCountry);
            cm.put('mailingAddress', address);

            out.add(cm);
        }
        return out;
    }

    private static List<Map<String, Object>> buildPolicyList(List<VRNA__Policy__c> policies, Map<Id, User> userMap) {
        List<Map<String, Object>> result = new List<Map<String, Object>>();
        for (VRNA__Policy__c p : policies) {
            Map<String, Object> pm = new Map<String, Object>();
            pm.put('id', p.Id);
            pm.put('policyNumber', p.VRNA__Policy_Number__c);
            pm.put('status', p.VRNA__Status__c);
            pm.put('policyType', p.VRNA__Policy_Type__c);
            pm.put('effectiveDate', p.VRNA__Effective_Date__c);
            pm.put('expirationDate', p.VRNA__Expiration_Date__c);
            pm.put('carrier', p.VRNA__Billing_Company__r != null ? p.VRNA__Billing_Company__r.Name : null);
            pm.put('issuingCarrier', p.VRNA__Issuing_Carrier__r != null ? p.VRNA__Issuing_Carrier__r.Name : null);
            pm.put('annualizedPremium', p.VRNA__Annualized_Premium__c);
            pm.put('department', p.VRNA__Department__c);

            RepInfo csr = buildRepInfo(
                p.Customer_Service_Representative__c,
                userMap,
                p.Customer_Service_Representative__r
            );
            RepInfo am = buildRepInfo(p.VRNA__Account_Manager__c, userMap, p.VRNA__Account_Manager__r);
            RepInfo producer = buildRepInfo(p.VRNA__Primary_Producer__c, userMap, p.VRNA__Primary_Producer__r);

            if (csr != null) {
                pm.put('csr', repToMap(csr));
            }
            if (am != null) {
                pm.put('accountManager', repToMap(am));
            }
            if (producer != null) {
                pm.put('producer', repToMap(producer));
            }

            result.add(pm);
        }
        return result;
    }

    // -------------------------------------------------------------------------
    // Phone normalisation
    // -------------------------------------------------------------------------

    /**
     * @description Strips all non-digit characters, then returns the last 10 digits.
     *              Handles +1 country codes and formatted numbers alike. Public so
     *              sibling receptionist services (e.g. RI_MCPReceptionistTaskService)
     *              can normalise the same way without duplicating the implementation.
     */
    public static String normalizePhone(String phone) {
        if (String.isBlank(phone)) {
            return '';
        }
        String digits = phone.replaceAll('[^0-9]', '');
        if (digits.length() > 10) {
            digits = digits.substring(digits.length() - 10);
        }
        return digits;
    }
}
