/**
 * @description List + search service for the CAP API surface.
 *
 *              `listEnvelopes(limit, offset)` returns paged CAP envelopes,
 *              most recently active first. Each item carries the full CAP
 *              envelope shape (account / business / contacts[] / policies[]
 *              / submission) — same as `GET /api/v2/cap/{accountId}`.
 *
 *              `search(criteria)` accepts the same shape with additional
 *              criteria fields (phone, name, email, business name, etc.)
 *              applied to the account list before paging.
 *
 *              Bulkification: child records (contacts, policies),
 *              submissions, and agency metadata are loaded in five SOQLs
 *              total regardless of page size, so a page of 50 accounts
 *              stays well under the 101-SOQL governor.
 *
 *              For accounts that have no Submission__c snapshot (e.g.,
 *              legacy data created outside the CAP ingest path), the
 *              submission block is synthesized from the account's creator
 *              and CreatedDate.
 */
@SuppressWarnings('PMD.ApexCRUDViolation, PMD.CognitiveComplexity, PMD.CyclomaticComplexity, PMD.ExcessivePublicCount')
public without sharing class RI_CapSearchService {
    private static final Integer DEFAULT_LIMIT = 25;
    // Page size cap is 25 once LOB sub-trees are populated — full envelopes
    // with drivers/vehicles/coverages/etc. push response heap toward the
    // 12MB Apex limit on accounts with many policies.
    private static final Integer MAX_LIMIT = 25;

    public static Map<String, Object> listEnvelopes(Integer queryLimit, Integer queryOffset) {
        return search(new Map<String, Object>(), queryLimit, queryOffset);
    }

    public static Map<String, Object> search(Map<String, Object> criteria) {
        Integer queryLimit = parseInt(criteria, 'limit');
        Integer queryOffset = parseInt(criteria, 'offset');
        return search(criteria == null ? new Map<String, Object>() : criteria, queryLimit, queryOffset);
    }

    private static Map<String, Object> search(Map<String, Object> criteria, Integer queryLimit, Integer queryOffset) {
        Integer effectiveLimit = clamp(queryLimit, DEFAULT_LIMIT, MAX_LIMIT);
        Integer effectiveOffset = queryOffset == null || queryOffset < 0 ? 0 : queryOffset;

        List<String> wheres = new List<String>();
        Map<String, Object> binds = new Map<String, Object>();

        // accountId accepts either the SF Account.Id (15/18-char internal
        // form) or the external Legacy_AccountId__c. When neither this nor
        // any other narrowing criteria is present we still want the default
        // listing to favor CAP-ingested accounts — see baseFilter below.
        String accountIdRaw = criteria == null ? null : (String) criteria.get('accountId');
        Boolean accountIdProvided = String.isNotBlank(accountIdRaw);
        if (accountIdProvided) {
            String trimmed = accountIdRaw.trim();
            if (RI_RestPathUtil.looksLikeInternalId(trimmed)) {
                binds.put('accountIdSf', trimmed);
                wheres.add('Id = :accountIdSf');
            } else {
                binds.put('accountIdLegacy', trimmed);
                wheres.add('Legacy_AccountId__c = :accountIdLegacy');
            }
        }
        addEq(criteria, 'phone', 'Phone', wheres, binds, 'phone');
        addEq(criteria, 'email', 'VRNA__Email__c', wheres, binds, 'email');
        addLike(criteria, 'firstName', 'VRNA__First_Name__c', wheres, binds, 'firstName');
        addLike(criteria, 'lastName', 'VRNA__Last_Name__c', wheres, binds, 'lastName');
        addLike(criteria, 'name', 'Name', wheres, binds, 'name');
        addEq(criteria, 'dateOfBirth', 'VRNA__Birthdate__c', wheres, binds, 'dob', true);
        addEq(criteria, 'fein', 'VRNA__Federal_TaxID__c', wheres, binds, 'fein');
        addEq(criteria, 'branch', 'Branch__c', wheres, binds, 'branch');
        addEq(criteria, 'agency', 'Agency__c', wheres, binds, 'agency');
        addEq(criteria, 'dotNumber', 'DOT_Number__c', wheres, binds, 'dotNumber');
        addEq(criteria, 'mcNumber', 'MC_Number__c', wheres, binds, 'mcNumber');

        // businessName matches against Name OR D_B_A
        if (criteria != null && String.isNotBlank((String) criteria.get('businessName'))) {
            binds.put('businessName', '%' + ((String) criteria.get('businessName')).trim() + '%');
            wheres.add('(Name LIKE :businessName OR VRNA__D_B_A__c LIKE :businessName)');
        }

        // isActive — envelope-narrowing semantics: include only accounts that
        // have ≥1 policy matching the predicate. The envelope itself still
        // surfaces ALL of that account's policies so the consumer sees the
        // full account picture; this filter just decides which accounts qualify.
        Boolean isActiveFilter = parseBool(criteria, 'isActive');
        if (isActiveFilter != null) {
            binds.put('isActiveValue', isActiveFilter);
            wheres.add(
                'Id IN (SELECT VRNA__Account__c FROM VRNA__Policy__c ' +
                    'WHERE Active_Policy__c = :isActiveValue ' +
                    'AND (CCV_Policy__c = FALSE OR CCV_Policy__c = NULL))'
            );
        }

        // Default scope: when the caller didn't pass any narrowing criteria
        // the listing favors CAP-ingested accounts so it isn't dominated by
        // legacy data. Any explicit criterion drops this filter so SF-Id
        // lookups and other narrow searches see the full account population.
        if (wheres.isEmpty()) {
            wheres.add('Legacy_AccountId__c != NULL');
        }

        String whereClause = 'WHERE ' + String.join(wheres, ' AND ');
        String soql =
            'SELECT Id FROM Account ' +
            whereClause +
            ' ORDER BY LastModifiedDate DESC ' +
            'LIMIT :queryLimit OFFSET :queryOffset';
        binds.put('queryLimit', effectiveLimit);
        binds.put('queryOffset', effectiveOffset);

        List<Account> hitIds = Database.queryWithBinds(soql, binds, AccessLevel.SYSTEM_MODE);
        Integer total = Database.countQueryWithBinds(
            'SELECT COUNT() FROM Account ' + whereClause,
            binds,
            AccessLevel.SYSTEM_MODE
        );

        Set<Id> accountIds = new Set<Id>();
        for (Account a : hitIds) {
            accountIds.add(a.Id);
        }

        List<Object> envelopes = buildFullEnvelopesForAccounts(accountIds);

        Map<String, Object> result = new Map<String, Object>();
        result.put('items', envelopes);
        result.put('totalCount', total);
        result.put('limit', effectiveLimit);
        result.put('offset', effectiveOffset);
        return result;
    }

    /**
     * @description Bulk-loads everything needed to assemble full CAP
     *              envelopes for the given accounts, then builds the
     *              envelopes in memory. Five SOQLs total regardless of
     *              `accountIds.size()`.
     */
    private static List<Object> buildFullEnvelopesForAccounts(Set<Id> accountIds) {
        List<Object> out = new List<Object>();
        if (accountIds == null || accountIds.isEmpty()) {
            return out;
        }

        // 1. Accounts with full read field set (1 SOQL).
        List<Account> accounts = RI_AccountService.findManyByIds(accountIds);
        Map<Id, Account> accountById = new Map<Id, Account>();
        for (Account a : accounts) {
            accountById.put(a.Id, a);
        }

        // 2. Contacts grouped by account (1 SOQL).
        List<Contact> contacts = RI_ContactService.findByAccountIds(accountIds);
        Map<Id, List<Contact>> contactsByAccount = new Map<Id, List<Contact>>();
        for (Contact c : contacts) {
            if (!contactsByAccount.containsKey(c.AccountId)) {
                contactsByAccount.put(c.AccountId, new List<Contact>());
            }
            contactsByAccount.get(c.AccountId).add(c);
        }

        // 3. Policies grouped by account (1 SOQL).
        List<VRNA__Policy__c> policies = RI_PolicyApiService.findByAccountSfIds(accountIds);
        Map<Id, List<VRNA__Policy__c>> policiesByAccount = new Map<Id, List<VRNA__Policy__c>>();
        Set<String> allBranches = new Set<String>();
        for (VRNA__Policy__c p : policies) {
            if (!policiesByAccount.containsKey(p.VRNA__Account__c)) {
                policiesByAccount.put(p.VRNA__Account__c, new List<VRNA__Policy__c>());
            }
            policiesByAccount.get(p.VRNA__Account__c).add(p);
            if (String.isNotBlank(p.VRNA__Branch__c)) {
                allBranches.add(p.VRNA__Branch__c);
            }
        }
        // Also collect branches from accounts so the agencyMeta cache covers
        // both blocks.
        for (Account a : accounts) {
            if (String.isNotBlank(a.Branch__c)) {
                allBranches.add(a.Branch__c);
            }
        }

        // 4. Latest Submission__c per account (1 SOQL).
        Map<Id, Submission__c> latestByAccount = loadLatestSubmissionPerAccount(accountIds);

        // 5. Agency_Meta__c keyed by branch name (1 SOQL).
        Map<String, Agency_Meta__c> agencyMetaByBranch = loadAgencyMetaByBranch(allBranches);

        // 6–12. LOB child records grouped by Policy__c (7 SOQLs total).
        Set<Id> policyIds = new Set<Id>();
        for (VRNA__Policy__c p : policies) {
            policyIds.add(p.Id);
        }
        Map<Id, RI_PolicyReadDTO.LobChildren> lobByPolicyId = loadLobChildrenByPolicy(policyIds);

        // Prime the read DTOs' agency-meta caches so per-account projection
        // doesn't fan out.
        RI_AccountReadDTO.primeAgencyMetaCache(agencyMetaByBranch);
        try {
            for (Account a : accounts) {
                out.add(
                    buildEnvelope(
                        a,
                        contactsByAccount.containsKey(a.Id) ? contactsByAccount.get(a.Id) : new List<Contact>(),
                        policiesByAccount.containsKey(a.Id) ? policiesByAccount.get(a.Id) : new List<VRNA__Policy__c>(),
                        latestByAccount.get(a.Id),
                        agencyMetaByBranch,
                        lobByPolicyId
                    )
                );
            }
        } finally {
            RI_AccountReadDTO.clearAgencyMetaCache();
        }
        return out;
    }

    /**
     * @description Builds one CAP envelope from pre-loaded data. No SOQL
     *              issued from this method — relies entirely on the maps
     *              passed in by buildFullEnvelopesForAccounts.
     */
    private static Map<String, Object> buildEnvelope(
        Account acct,
        List<Contact> contactsForAccount,
        List<VRNA__Policy__c> policiesForAccount,
        Submission__c snapshot,
        Map<String, Agency_Meta__c> agencyMetaByBranch,
        Map<Id, RI_PolicyReadDTO.LobChildren> lobByPolicyId
    ) {
        Map<String, Object> result = new Map<String, Object>();

        // account block (full Account read DTO with rep info + nested
        // contacts). The `business` block lives at the envelope root —
        // mirrors the POST request shape (where `business` is a top-level
        // sibling of `account`).
        RI_AccountReadDTO accountDto = RI_AccountReadDTO.fromRecordWithPreloadedContacts(acct, contactsForAccount);
        result.put('account', accountDto);

        RI_AccountReadDTO.BusinessProjection biz = RI_AccountReadDTO.projectBusiness(acct);
        if (biz != null) {
            result.put('business', biz);
        }

        // contacts[] — flat list (same as the input replay).
        if (contactsForAccount != null && !contactsForAccount.isEmpty()) {
            result.put('contacts', RI_ContactReadDTO.fromRecords(contactsForAccount));
        } else {
            result.put('contacts', new List<RI_ContactReadDTO>());
        }

        // policies[] — bulk-projected. fromRecords with pre-loaded
        // agency-meta + LOB child maps issues zero per-row SOQL.
        if (policiesForAccount != null && !policiesForAccount.isEmpty()) {
            result.put('policies', RI_PolicyReadDTO.fromRecords(policiesForAccount, agencyMetaByBranch, lobByPolicyId));
        } else {
            result.put('policies', new List<RI_PolicyReadDTO>());
        }

        // submission block — from the snapshot when present, otherwise
        // synthesized from the account.
        result.put('submission', buildSubmissionBlock(snapshot, acct));

        return result;
    }

    /**
     * @description Builds the `submission` block: real values from the
     *              latest Submission__c snapshot when available; otherwise
     *              synthesizes a CAP-shaped meta block from the account's
     *              creator + CreatedDate so legacy accounts (no ingest
     *              record) still surface a meaningful envelope.
     */
    private static Map<String, Object> buildSubmissionBlock(Submission__c snapshot, Account acct) {
        Map<String, Object> sub = new Map<String, Object>();
        if (snapshot != null) {
            // schema v2: submissionId IS the Salesforce Id.
            sub.put('submissionId', snapshot.Id);
            sub.put('source', snapshot.Source__c);
            sub.put('channel', snapshot.Channel__c);
            sub.put('agentCode', snapshot.Agent_Code__c);
            sub.put('submittedAt', snapshot.Submitted_At__c);
            sub.put('remarks', snapshot.Remarks__c);
            return sub;
        }
        // Synthesize for legacy accounts.
        User creator = null;
        try {
            creator = (User) acct.getSObject('CreatedBy');
        } catch (Exception ignored) {
            // CreatedBy isn't always selected/queryable; leave creator null.
        }
        sub.put('agentCode', creator == null ? null : creator.Username);
        sub.put('channel', 'default');
        sub.put('remarks', '');
        sub.put('source', 'salesforce');
        sub.put('submittedAt', acct.CreatedDate);
        return sub;
    }

    private static Map<Id, Submission__c> loadLatestSubmissionPerAccount(Set<Id> accountIds) {
        Map<Id, Submission__c> out = new Map<Id, Submission__c>();
        if (accountIds.isEmpty()) {
            return out;
        }
        for (Submission__c s : [
            SELECT
                Id,
                Natural_Key_Hash__c,
                Status__c,
                Account__c,
                Underwriting__c,
                Source__c,
                Channel__c,
                Agent_Code__c,
                Submitted_At__c,
                Remarks__c,
                CreatedDate,
                LastModifiedDate
            FROM Submission__c
            WHERE Account__c IN :accountIds
            ORDER BY CreatedDate DESC
        ]) {
            if (!out.containsKey(s.Account__c)) {
                out.put(s.Account__c, s);
            }
        }
        return out;
    }

    /**
     * @description Bulk-loads all CAP-relevant child records for the given
     *              policies in seven SOQLs (Driver / Vehicle / Coverage /
     *              Property / Location / Beneficiary / QuotedCarrier), then
     *              groups them by Policy SF Id so the policy DTO projection
     *              can pick up its slice without per-row SOQL. Errors per
     *              child table are absorbed individually — if the org
     *              doesn't expose one of these objects, the others still
     *              populate.
     */
    public static Map<Id, RI_PolicyReadDTO.LobChildren> loadLobChildrenByPolicy(Set<Id> policyIds) {
        Map<Id, RI_PolicyReadDTO.LobChildren> out = new Map<Id, RI_PolicyReadDTO.LobChildren>();
        if (policyIds == null || policyIds.isEmpty()) {
            return out;
        }
        for (Id pid : policyIds) {
            out.put(pid, new RI_PolicyReadDTO.LobChildren());
        }
        // Drivers
        try {
            for (Driver__c d : [
                SELECT
                    Id,
                    Policy__c,
                    Account__c,
                    Legacy_DriverId__c,
                    First_Name__c,
                    Middle_Name__c,
                    Last_Name__c,
                    Date_of_Birth__c,
                    Driver_License__c,
                    State__c,
                    Primary_Driver__c,
                    Relationship_To__c,
                    Gender__c,
                    Marital_Status__c,
                    License_Class__c,
                    License_Status__c,
                    Date_First_Licensed__c,
                    Years_Experience__c,
                    Occupation__c
                FROM Driver__c
                WHERE Policy__c IN :policyIds
            ]) {
                RI_PolicyReadDTO.LobChildren bucket = out.get(d.Policy__c);
                if (bucket.drivers == null) {
                    bucket.drivers = new List<Driver__c>();
                }
                bucket.drivers.add(d);
            }
        } catch (Exception ignored) {
        }
        // Vehicles
        try {
            for (Vehicle__c v : [
                SELECT
                    Id,
                    Policy__c,
                    Account__c,
                    Legacy_VehicleId__c,
                    VIN__c,
                    Year__c,
                    Make__c,
                    Model__c,
                    Ownership_Type__c,
                    Annual_Mileage__c,
                    New_Cost_Amount__c,
                    Market_Value__c,
                    Registered_State__c,
                    Primary_Driver__c,
                    Anti_Lock_Brakes__c,
                    Anti_Theft_Device__c,
                    GVWR__c,
                    Vehicle_Class__c
                FROM Vehicle__c
                WHERE Policy__c IN :policyIds
            ]) {
                RI_PolicyReadDTO.LobChildren bucket = out.get(v.Policy__c);
                if (bucket.vehicles == null) {
                    bucket.vehicles = new List<Vehicle__c>();
                }
                bucket.vehicles.add(v);
            }
        } catch (Exception ignored) {
        }
        // Coverages
        try {
            for (RI_Coverage__c c : [
                SELECT
                    Id,
                    Policy__c,
                    Coverage_Type__c,
                    Coverage_Code__c,
                    Per_Person_Limit__c,
                    Per_Occurrence_Limit__c,
                    Aggregate_Limit__c,
                    Limit__c,
                    Deductible__c,
                    Deductible_Type__c,
                    Face_Amount__c,
                    Daily_Limit__c,
                    Per_Disablement_Limit__c,
                    Max_Days__c,
                    Applies_To__c,
                    Waiting_Period_Days__c,
                    Percent_Of_A__c
                FROM RI_Coverage__c
                WHERE Policy__c IN :policyIds
            ]) {
                RI_PolicyReadDTO.LobChildren bucket = out.get(c.Policy__c);
                if (bucket.coverages == null) {
                    bucket.coverages = new List<RI_Coverage__c>();
                }
                bucket.coverages.add(c);
            }
        } catch (Exception ignored) {
        }
        // Property (one per policy)
        try {
            for (Property__c prop : [
                SELECT
                    Id,
                    Policy__c,
                    Dwelling_Type__c,
                    Occupancy__c,
                    Year_Built__c,
                    Square_Footage__c,
                    Construction_Type__c,
                    Construction_Style__c,
                    Building_Quality__c,
                    Building_Condition__c,
                    Number_of_Bed_Rooms__c,
                    Number_of_Full_Baths__c,
                    Number_of_Half_Baths__c,
                    Roof_Material_Type__c,
                    Property_Street__c,
                    Property_City__c,
                    Property_State__c,
                    Property_Postal_Code__c,
                    Dwelling_Replacement_Cost__c,
                    Assessed_Market_Value__c,
                    Basement__c,
                    Basement_Type__c,
                    Air_Conditioning_Type__c,
                    Burglar_Protection_Device__c,
                    Distance_To_Fire_Hydrant__c,
                    Distance_To_Fire_Station__c,
                    Business_On_Premises__c
                FROM Property__c
                WHERE Policy__c IN :policyIds
            ]) {
                RI_PolicyReadDTO.LobChildren bucket = out.get(prop.Policy__c);
                bucket.property = prop;
            }
        } catch (Exception ignored) {
        }
        // Locations
        try {
            for (RI_Location__c l : [
                SELECT
                    Id,
                    Policy__c,
                    Is_Primary__c,
                    Street__c,
                    City__c,
                    State__c,
                    Postal_Code__c,
                    Country__c,
                    Building_Ownership__c,
                    Year_Built__c,
                    Square_Feet__c,
                    Construction_Type__c,
                    Occupancy_Type__c,
                    Building_Limit__c,
                    BPP_Limit__c,
                    Roof_Year__c,
                    Sprinkler_System__c,
                    Alarm_System__c
                FROM RI_Location__c
                WHERE Policy__c IN :policyIds
            ]) {
                RI_PolicyReadDTO.LobChildren bucket = out.get(l.Policy__c);
                if (bucket.locations == null) {
                    bucket.locations = new List<RI_Location__c>();
                }
                bucket.locations.add(l);
            }
        } catch (Exception ignored) {
        }
        // Beneficiaries
        try {
            for (RI_Beneficiary__c b : [
                SELECT
                    Id,
                    Policy__c,
                    First_Name__c,
                    Middle_Name__c,
                    Last_Name__c,
                    Date_of_Birth__c,
                    Relationship__c,
                    Percentage__c,
                    Type__c
                FROM RI_Beneficiary__c
                WHERE Policy__c IN :policyIds
            ]) {
                RI_PolicyReadDTO.LobChildren bucket = out.get(b.Policy__c);
                if (bucket.beneficiaries == null) {
                    bucket.beneficiaries = new List<RI_Beneficiary__c>();
                }
                bucket.beneficiaries.add(b);
            }
        } catch (Exception ignored) {
        }
        // Quoted Carriers — read-only on CAP. CAP intake does not write
        // `Proposed_Carrier__c`; downstream quoting workflows do. Surfaced on
        // GET so consumers can see what carriers have been proposed against
        // each policy without a follow-up call.
        try {
            for (Proposed_Carrier__c q : [
                SELECT
                    Id,
                    Policy__c,
                    Carrier_Name__c,
                    Quoting_Carrier_Code__c,
                    Premium__c,
                    Status__c,
                    Policy_Term__c,
                    Comments__c
                FROM Proposed_Carrier__c
                WHERE Policy__c IN :policyIds
            ]) {
                RI_PolicyReadDTO.LobChildren bucket = out.get(q.Policy__c);
                if (bucket.quotedCarriers == null) {
                    bucket.quotedCarriers = new List<Proposed_Carrier__c>();
                }
                bucket.quotedCarriers.add(q);
            }
        } catch (Exception ignored) {
        }
        // Additional Insureds (GL co-insureds)
        try {
            for (RI_Additional_Insured__c ai : [
                SELECT Id, Policy__c, Insured_Name__c, Street__c, City__c, State__c, Postal_Code__c
                FROM RI_Additional_Insured__c
                WHERE Policy__c IN :policyIds
            ]) {
                RI_PolicyReadDTO.LobChildren bucket = out.get(ai.Policy__c);
                if (bucket.additionalInsureds == null) {
                    bucket.additionalInsureds = new List<RI_Additional_Insured__c>();
                }
                bucket.additionalInsureds.add(ai);
            }
        } catch (Exception ignored) {
        }
        // Classification Codes (WC NCCI codes)
        try {
            for (RI_Classification_Code__c cc : [
                SELECT Id, Policy__c, Code__c, Description__c, Payroll__c, Rate__c
                FROM RI_Classification_Code__c
                WHERE Policy__c IN :policyIds
            ]) {
                RI_PolicyReadDTO.LobChildren bucket = out.get(cc.Policy__c);
                if (bucket.classificationCodes == null) {
                    bucket.classificationCodes = new List<RI_Classification_Code__c>();
                }
                bucket.classificationCodes.add(cc);
            }
        } catch (Exception ignored) {
        }
        return out;
    }

    private static Map<String, Agency_Meta__c> loadAgencyMetaByBranch(Set<String> branches) {
        Map<String, Agency_Meta__c> out = new Map<String, Agency_Meta__c>();
        if (branches == null || branches.isEmpty()) {
            return out;
        }
        try {
            for (Agency_Meta__c m : [
                SELECT Agency_Name__c, Phone__c, Timing__c, Assignment_Type__c, Insured_Communication__c, OB_Queue_Id__c
                FROM Agency_Meta__c
                WHERE Agency_Name__c IN :branches
            ]) {
                out.put(m.Agency_Name__c, m);
            }
        } catch (Exception ignored) {
            // Profile may not see Agency_Meta__c; envelope still renders
            // without the agencyMeta block.
        }
        return out;
    }

    // ---- criteria helpers -------------------------------------------------
    private static void addEq(
        Map<String, Object> criteria,
        String field,
        String column,
        List<String> wheres,
        Map<String, Object> binds,
        String bindKey
    ) {
        addEq(criteria, field, column, wheres, binds, bindKey, false);
    }

    private static void addEq(
        Map<String, Object> criteria,
        String field,
        String column,
        List<String> wheres,
        Map<String, Object> binds,
        String bindKey,
        Boolean asDate
    ) {
        if (criteria == null || criteria.get(field) == null) {
            return;
        }
        Object raw = criteria.get(field);
        if (raw instanceof String && String.isBlank((String) raw)) {
            return;
        }
        if (asDate) {
            try {
                binds.put(bindKey, Date.valueOf((String) raw));
            } catch (Exception e) {
                return;
            }
        } else {
            binds.put(bindKey, String.valueOf(raw).trim());
        }
        wheres.add(column + ' = :' + bindKey);
    }

    private static void addLike(
        Map<String, Object> criteria,
        String field,
        String column,
        List<String> wheres,
        Map<String, Object> binds,
        String bindKey
    ) {
        if (criteria == null || criteria.get(field) == null) {
            return;
        }
        String v = String.valueOf(criteria.get(field));
        if (String.isBlank(v)) {
            return;
        }
        binds.put(bindKey, '%' + v.trim() + '%');
        wheres.add(column + ' LIKE :' + bindKey);
    }

    private static Integer parseInt(Map<String, Object> m, String key) {
        if (m == null || m.get(key) == null) {
            return null;
        }
        try {
            return Integer.valueOf(String.valueOf(m.get(key)));
        } catch (Exception e) {
            return null;
        }
    }

    /**
     * @description Tri-state boolean parser for criteria-map values:
     *              - missing/null/blank → null (no filter)
     *              - Boolean true/false → as-is
     *              - String "true"/"1" → true; "false"/"0" → false
     *              - anything else → null
     *
     *              CAP search criteria arrive both as query params (always
     *              strings) and as POST body JSON (typed booleans), so the
     *              helper accepts either form.
     */
    private static Boolean parseBool(Map<String, Object> m, String key) {
        if (m == null) {
            return null;
        }
        Object raw = m.get(key);
        if (raw == null) {
            return null;
        }
        if (raw instanceof Boolean) {
            return (Boolean) raw;
        }
        String v = String.valueOf(raw).trim().toLowerCase();
        if (String.isBlank(v)) {
            return null;
        }
        if (v == 'true' || v == '1') {
            return true;
        }
        if (v == 'false' || v == '0') {
            return false;
        }
        return null;
    }

    private static Integer clamp(Integer requested, Integer defaultV, Integer maxV) {
        if (requested == null || requested <= 0) {
            return defaultV;
        }
        return requested > maxV ? maxV : requested;
    }
}
