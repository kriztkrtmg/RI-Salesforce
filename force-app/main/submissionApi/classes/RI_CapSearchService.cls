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
    private static final Integer MAX_LIMIT = 50;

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

        List<String> wheres = new List<String>{ 'Legacy_AccountId__c != NULL' };
        Map<String, Object> binds = new Map<String, Object>();

        addEq(criteria, 'accountId', 'Legacy_AccountId__c', wheres, binds, 'accountId');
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
                        agencyMetaByBranch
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
        Map<String, Agency_Meta__c> agencyMetaByBranch
    ) {
        Map<String, Object> result = new Map<String, Object>();

        // account block (full Account read DTO with rep info + nested
        // contacts).
        RI_AccountReadDTO accountDto = RI_AccountReadDTO.fromRecordWithPreloadedContacts(acct, contactsForAccount);
        result.put('account', accountDto);

        // business block — derive from the same Account record if any
        // commercial fields are populated.
        if (accountDto.business != null) {
            result.put('business', accountDto.business);
        }

        // contacts[] — flat list (same as the input replay).
        if (contactsForAccount != null && !contactsForAccount.isEmpty()) {
            result.put('contacts', RI_ContactReadDTO.fromRecords(contactsForAccount));
        } else {
            result.put('contacts', new List<RI_ContactReadDTO>());
        }

        // policies[] — bulk-projected. fromRecords with a pre-loaded
        // agency-meta map issues zero SOQL.
        if (policiesForAccount != null && !policiesForAccount.isEmpty()) {
            result.put('policies', RI_PolicyReadDTO.fromRecords(policiesForAccount, agencyMetaByBranch));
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
            sub.put('submissionId', snapshot.Submission_External_Id__c);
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
                Submission_External_Id__c,
                Ingest_Status__c,
                Account__c,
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

    private static Integer clamp(Integer requested, Integer defaultV, Integer maxV) {
        if (requested == null || requested <= 0) {
            return defaultV;
        }
        return requested > maxV ? maxV : requested;
    }
}
