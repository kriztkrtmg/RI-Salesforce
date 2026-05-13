/**
 * @description CRUD service for the Contact REST mirror.
 *              Pairs with RI_ContactRestApi (POST/GET/DELETE) and reuses
 *              RI_ContactPatchService for PATCH. External callers identify
 *              records by Legacy_ContactId__c — never by Salesforce Id.
 *
 *              Contact has no status/active field, so DELETE issues a
 *              Database.delete which moves the row to the recycle bin
 *              (recoverable for 15 days).
 */
@SuppressWarnings('PMD.ApexCRUDViolation')
public without sharing class RI_ContactService {
    @TestVisible
    private static final Integer DEFAULT_LIMIT = 50;
    @TestVisible
    private static final Integer MAX_LIMIT = 200;

    /**
     * @description Creates a Contact under an Account identified by accountId.
     *              Conflicts on Legacy_ContactId__c return 409.
     */
    public static Contact create(String accountId, RI_CapDTO.ContactDTO dto) {
        if (dto == null) {
            throw new RI_MissingParamException('Request body is required');
        }
        if (String.isBlank(accountId)) {
            throw new RI_MissingParamException('accountId is required');
        }
        if (String.isBlank(dto.firstName) || String.isBlank(dto.lastName)) {
            throw new RI_MissingParamException('contact.firstName and contact.lastName are required');
        }
        Id sfAccountId = resolveAccountId(accountId);
        if (String.isNotBlank(dto.contactId) && existsByLegacyId(dto.contactId)) {
            throw new RI_ConflictException('Contact already exists with contactId=' + dto.contactId);
        }
        Contact c = new Contact();
        c.AccountId = sfAccountId;
        applyFields(c, dto);
        Database.insert(c, true);
        return c;
    }

    /**
     * @description Returns a single Contact keyed by Legacy_ContactId__c.
     */
    public static Contact read(String contactId) {
        if (String.isBlank(contactId)) {
            throw new RI_MissingParamException('contactId is required');
        }
        String trimmed = contactId.trim();
        String whereClause = RI_RestPathUtil.looksLikeInternalId(trimmed)
            ? 'WHERE (Id = :contactId OR Legacy_ContactId__c = :contactId) LIMIT 1'
            : 'WHERE Legacy_ContactId__c = :contactId LIMIT 1';
        List<Contact> found = querySelectContacts(whereClause, new Map<String, Object>{ 'contactId' => trimmed });
        if (found.isEmpty()) {
            throw new RI_ConflictException('No Contact matches contactId=' + contactId);
        }
        return found[0];
    }

    /**
     * @description Returns a paginated Contact list, optionally scoped to an Account.
     */
    public static Map<String, Object> findAll(Integer queryLimit, Integer queryOffset, String accountId, String role) {
        Integer effectiveLimit = clampLimit(queryLimit);
        Integer effectiveOffset = queryOffset == null || queryOffset < 0 ? 0 : queryOffset;

        List<String> wheres = new List<String>();
        Map<String, Object> binds = new Map<String, Object>();
        if (String.isNotBlank(accountId)) {
            String trimmed = accountId.trim();
            if (RI_RestPathUtil.looksLikeInternalId(trimmed)) {
                wheres.add('AccountId = :accountIdSf');
                binds.put('accountIdSf', trimmed);
            } else {
                wheres.add('Legacy_AccountId__c = :accountIdLegacy');
                binds.put('accountIdLegacy', trimmed);
            }
        }
        if (String.isNotBlank(role)) {
            wheres.add('Contact_Role__c = :role');
            binds.put('role', role);
        }
        // Default scope when no narrowing criteria are present: limit the
        // listing to CAP-ingested contacts so it isn't dominated by legacy
        // SF data created outside the API.
        if (wheres.isEmpty()) {
            wheres.add('Legacy_ContactId__c != NULL');
        }
        String whereClause = 'WHERE ' + String.join(wheres, ' AND ');

        binds.put('queryLimit', effectiveLimit);
        binds.put('queryOffset', effectiveOffset);
        List<Contact> items = querySelectContacts(
            whereClause + ' ORDER BY LastModifiedDate DESC LIMIT :queryLimit OFFSET :queryOffset',
            binds
        );
        Integer total = Database.countQueryWithBinds(
            'SELECT COUNT() FROM Contact ' + whereClause,
            binds,
            AccessLevel.SYSTEM_MODE
        );

        Map<String, Object> result = new Map<String, Object>();
        result.put('items', items);
        result.put('totalCount', total);
        result.put('queryLimit', effectiveLimit);
        result.put('queryOffset', effectiveOffset);
        return result;
    }

    /**
     * @description Soft-delete: moves the Contact to the recycle bin (recoverable 15 days).
     */
    public static Contact softDelete(String contactId) {
        Contact c = read(contactId);
        Database.delete(c, true);
        return c;
    }

    @TestVisible
    private static Integer clampLimit(Integer requested) {
        if (requested == null || requested <= 0) {
            return DEFAULT_LIMIT;
        }
        return requested > MAX_LIMIT ? MAX_LIMIT : requested;
    }

    private static Boolean existsByLegacyId(String contactId) {
        return ![SELECT Id FROM Contact WHERE Legacy_ContactId__c = :contactId LIMIT 1].isEmpty();
    }

    private static Id resolveAccountId(String accountId) {
        if (String.isBlank(accountId)) {
            throw new RI_ConflictException('No Account matches accountId=' + accountId);
        }
        String trimmed = accountId.trim();
        List<Account> found = RI_RestPathUtil.looksLikeInternalId(trimmed)
            ? [SELECT Id FROM Account WHERE Id = :trimmed OR Legacy_AccountId__c = :trimmed LIMIT 1]
            : [SELECT Id FROM Account WHERE Legacy_AccountId__c = :trimmed LIMIT 1];
        if (found.isEmpty()) {
            throw new RI_ConflictException('No Account matches accountId=' + accountId);
        }
        return found[0].Id;
    }

    private static void applyFields(Contact c, RI_CapDTO.ContactDTO dto) {
        if (String.isNotBlank(dto.contactId)) {
            c.Legacy_ContactId__c = dto.contactId;
        }
        c.FirstName = dto.firstName;
        c.LastName = dto.lastName;
        c.Email = dto.email;
        c.Phone = dto.phone;
        c.MobilePhone = dto.mobilePhone;
        if (String.isNotBlank(dto.dateOfBirth)) {
            try {
                c.Birthdate = Date.valueOf(dto.dateOfBirth);
            } catch (Exception ignored) {
            }
        }
        if (String.isNotBlank(dto.gender)) {
            c.RI_Gender__c = dto.gender;
        }
        if (String.isNotBlank(dto.maritalStatus)) {
            c.RI_Marital_Status__c = dto.maritalStatus;
        }
        c.Occupation__c = dto.occupation;
        c.Contact_Role__c = dto.role;
        c.Is_Primary__c = dto.isPrimary == true;
        if (dto.consent != null) {
            c.AllowTexting__c = dto.consent.allowTexting == true;
            c.Allow_Email__c = dto.consent.allowEmail == true;
            c.Allow_Voice__c = dto.consent.allowVoice == true;
        }
    }

    /**
     * @description Bulk-fetch contacts attached to the given SF account ids.
     *              Used by RI_CapSearchService to compose full CAP envelopes
     *              without per-account SOQL.
     */
    public static List<Contact> findByAccountIds(Set<Id> accountIds) {
        if (accountIds == null || accountIds.isEmpty()) {
            return new List<Contact>();
        }
        return querySelectContacts(
            'WHERE AccountId IN :accountIds',
            new Map<String, Object>{ 'accountIds' => accountIds }
        );
    }

    private static List<Contact> querySelectContacts(String tail, Map<String, Object> binds) {
        String soql =
            'SELECT Id, Legacy_ContactId__c, Legacy_AccountId__c, AccountId, ' +
            'FirstName, LastName, Email, Phone, MobilePhone, Birthdate, ' +
            'RI_Gender__c, RI_Marital_Status__c, Occupation__c, Contact_Role__c, Is_Primary__c, ' +
            'AllowTexting__c, Allow_Email__c, Allow_Voice__c, ' +
            'CreatedDate, LastModifiedDate ' +
            'FROM Contact ' +
            tail;
        return Database.queryWithBinds(soql, binds, AccessLevel.SYSTEM_MODE);
    }
}
