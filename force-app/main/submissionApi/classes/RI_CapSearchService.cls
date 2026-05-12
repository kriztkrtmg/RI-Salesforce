/**
 * @description List + search service for the CAP API surface.
 *
 *              `list(limit, offset)` returns paged accounts (the most
 *              recently active first) projected through the CAP detail
 *              shape — same as a single GET /api/v2/cap/{accountId}.
 *
 *              `search(criteria)` accepts any subset of:
 *                  - accountId      (exact match on external id)
 *                  - phone          (exact match on Account.Phone)
 *                  - email          (exact match on VRNA__Email__c)
 *                  - firstName      (LIKE)
 *                  - lastName       (LIKE)
 *                  - name           (free-text — matches Account.Name LIKE)
 *                  - dateOfBirth    (exact match)
 *                  - businessName   (LIKE against Name or D_B_A)
 *                  - fein           (exact match on Federal_TaxID)
 *                  - branch         (exact)
 *                  - agency         (exact)
 *                  - dotNumber, mcNumber (exact, trucking accounts)
 *              All criteria are ANDed. Empty criteria returns the first page
 *              of accounts (same as list).
 */
@SuppressWarnings('PMD.ApexCRUDViolation, PMD.CognitiveComplexity, PMD.CyclomaticComplexity')
public without sharing class RI_CapSearchService {
    private static final Integer DEFAULT_LIMIT = 25;
    private static final Integer MAX_LIMIT = 100;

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
            'SELECT Id, Legacy_AccountId__c, Name, LastModifiedDate ' +
            'FROM Account ' +
            whereClause +
            ' ORDER BY LastModifiedDate DESC ' +
            'LIMIT :queryLimit OFFSET :queryOffset';
        binds.put('queryLimit', effectiveLimit);
        binds.put('queryOffset', effectiveOffset);

        List<Account> hits = Database.queryWithBinds(soql, binds, AccessLevel.SYSTEM_MODE);
        Integer total = Database.countQueryWithBinds(
            'SELECT COUNT() FROM Account ' + whereClause,
            binds,
            AccessLevel.SYSTEM_MODE
        );

        // Bulk-load the latest submission snapshot for every hit in a single
        // SOQL — avoids the per-row fanout that blew through the 101-query
        // governor limit when each hit triggered a full envelope merge.
        Set<Id> accountIds = new Set<Id>();
        for (Account a : hits) {
            accountIds.add(a.Id);
        }
        Map<Id, Submission__c> latestByAccount = loadLatestSubmissionPerAccount(accountIds);
        // Bulk-count children for the summary envelope.
        Map<Id, Integer> policyCountByAccount = countPoliciesByAccount(accountIds);
        Map<Id, Integer> contactCountByAccount = countContactsByAccount(accountIds);

        List<Object> envelopes = new List<Object>();
        for (Account hit : hits) {
            envelopes.add(
                buildSummaryEnvelope(
                    hit,
                    latestByAccount.get(hit.Id),
                    policyCountByAccount.containsKey(hit.Id) ? policyCountByAccount.get(hit.Id) : 0,
                    contactCountByAccount.containsKey(hit.Id) ? contactCountByAccount.get(hit.Id) : 0
                )
            );
        }

        Map<String, Object> result = new Map<String, Object>();
        result.put('items', envelopes);
        result.put('totalCount', total);
        result.put('limit', effectiveLimit);
        result.put('offset', effectiveOffset);
        return result;
    }

    /**
     * @description Lightweight CAP envelope used by list/search: account core
     *              fields + ingest metadata + child counts. Callers needing
     *              the fully-merged envelope (rep info, contacts, full
     *              policies) should call GET /api/v2/cap/{accountId}.
     *              No additional SOQL beyond the bulk loaders above.
     */
    private static Map<String, Object> buildSummaryEnvelope(
        Account acct,
        Submission__c snapshot,
        Integer policyCount,
        Integer contactCount
    ) {
        Map<String, Object> result = new Map<String, Object>();
        Map<String, Object> account = new Map<String, Object>();
        account.put('accountId', acct.Legacy_AccountId__c);
        account.put('name', acct.Name);
        account.put('updatedAt', acct.LastModifiedDate);
        result.put('account', account);
        result.put('policiesCount', policyCount);
        result.put('contactsCount', contactCount);
        if (snapshot != null) {
            result.put('submissionId', snapshot.Submission_External_Id__c);
            result.put('ingestStatus', snapshot.Ingest_Status__c);
            result.put('source', snapshot.Source__c);
            result.put('channel', snapshot.Channel__c);
            result.put('agentCode', snapshot.Agent_Code__c);
            result.put('submittedAt', snapshot.Submitted_At__c);
            result.put('createdAt', snapshot.CreatedDate);
            result.put('updatedAt', snapshot.LastModifiedDate);
        }
        return result;
    }

    private static Map<Id, Submission__c> loadLatestSubmissionPerAccount(Set<Id> accountIds) {
        Map<Id, Submission__c> out = new Map<Id, Submission__c>();
        if (accountIds.isEmpty()) {
            return out;
        }
        // One SOQL ordered by CreatedDate DESC — keep only the first hit per account.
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

    private static Map<Id, Integer> countPoliciesByAccount(Set<Id> accountIds) {
        Map<Id, Integer> out = new Map<Id, Integer>();
        if (accountIds.isEmpty()) {
            return out;
        }
        for (AggregateResult ar : [
            SELECT VRNA__Account__c accountId, COUNT(Id) cnt
            FROM VRNA__Policy__c
            WHERE VRNA__Account__c IN :accountIds
            GROUP BY VRNA__Account__c
        ]) {
            out.put((Id) ar.get('accountId'), (Integer) ar.get('cnt'));
        }
        return out;
    }

    private static Map<Id, Integer> countContactsByAccount(Set<Id> accountIds) {
        Map<Id, Integer> out = new Map<Id, Integer>();
        if (accountIds.isEmpty()) {
            return out;
        }
        for (AggregateResult ar : [
            SELECT AccountId accountId, COUNT(Id) cnt
            FROM Contact
            WHERE AccountId IN :accountIds
            GROUP BY AccountId
        ]) {
            out.put((Id) ar.get('accountId'), (Integer) ar.get('cnt'));
        }
        return out;
    }

    // ---- helpers ----------------------------------------------------------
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
