/**
 * @description Service class for creating follow-up Tasks raised by the AI Receptionist
 *              (ElevenLabs / Vapi) when a forwarded call goes unanswered. The redirected
 *              party — Contact, Account Manager, CSR, Producer, or any User-like role —
 *              is supplied by VAPI and resolved here into the appropriate Task fields:
 *              OwnerId for User-like assignees, WhoId for Contact assignees with an
 *              Account-Manager OwnerId fallback so the work still routes to a human.
 *
 *              Dedupe: before inserting, the service checks for an existing open Task
 *              with the same WhatId (Account), Type, and CreatedById (integration user).
 *              When found it appends a timestamped comment block to Description and
 *              updates that Task instead of inserting a new one.
 * @group       MCP API
 */
public with sharing class RI_MCPReceptionistTaskService {
    // assigneeType values that resolve to a User OwnerId. Lower-cased for matching.
    private static final Set<String> USER_LIKE_TYPES = new Set<String>{
        'user',
        'member',
        'accountmanager',
        'agentmanager',
        'csr',
        'producer'
    };
    private static final String CONTACT_TYPE = 'contact';

    /**
     * @description Inbound request DTO for the receptionist missed-call follow-up flow.
     *              Either supply assigneeId / accountId directly, OR let the service
     *              resolve them from forwardedToPhone / callerPhone. Explicit Ids always
     *              take precedence over phone-based resolution.
     */
    public class TaskRequest {
        public String assigneeType; // Required when assigneeId is supplied directly; auto-set when resolving via forwardedToPhone
        public String assigneeId; // Optional if forwardedToPhone is supplied — Contact Id (003) or User Id (005)
        public String accountId; // Optional — drives Account-Manager fallback when assigneeType=Contact; resolvable from callerPhone
        public String callerPhone; // Optional — the original caller's number; resolves to accountId when accountId not supplied
        public String forwardedToPhone; // Optional — the number VAPI dialed when forwarding; resolves to assigneeId + assigneeType when not supplied
        public String whatId; // Optional — related Policy / Account / etc.
        public String subject; // Required
        public String description; // Optional
        public String activityDate; // Required, YYYY-MM-DD
        public String priority; // Optional — defaults "Normal"
        public String type; // Optional — Call, Follow-up, etc.
        public String status; // Optional — defaults "Not Started"
    }

    /**
     * @description Result of resolving a forwarded-to phone number against User + Contact.
     */
    private class AssigneeMatch {
        Id recordId;
        String typeLabel; // 'User' or 'Contact'
    }

    /**
     * @description Validate the request, resolve the assignee into Task OwnerId/WhoId,
     *              then dedupe against open Tasks before inserting.
     *
     *              Dedupe is attempted when both accountId is resolved AND request.type
     *              is non-blank. A matching open Task (same WhatId/Account + Type +
     *              CreatedById = integration user, IsClosed = false) is updated with an
     *              appended comment block rather than triggering a new insert.
     *
     *              WhatId fallback: when request.whatId is omitted but accountId is
     *              resolved, the inserted Task's WhatId is set to the account. This
     *              enables consistent dedupe keying on future calls.
     *
     * @param request Populated TaskRequest; subject and activityDate are mandatory.
     *                assigneeId may be resolved from forwardedToPhone, and accountId
     *                may be resolved from callerPhone.
     * @return        The upserted Task record (existing updated, or new insert).
     * @throws IllegalArgumentException when required fields are missing, the assigneeType
     *         is unrecognised, or any provided Id is not a valid Salesforce Id.
     */
    public static Task createTask(TaskRequest request) {
        if (request == null) {
            throw new IllegalArgumentException('request must not be null');
        }

        // Phone-based resolution runs first so the rest of validation sees the
        // populated assigneeId / accountId values. Explicit Ids in the request
        // are never overwritten.
        if (String.isBlank(request.assigneeId) && String.isNotBlank(request.forwardedToPhone)) {
            AssigneeMatch match = resolveAssigneeFromPhone(request.forwardedToPhone);
            if (match != null) {
                request.assigneeId = match.recordId;
                if (String.isBlank(request.assigneeType)) {
                    request.assigneeType = match.typeLabel;
                }
            }
        }
        if (String.isBlank(request.accountId) && String.isNotBlank(request.callerPhone)) {
            Id resolvedAccountId = resolveAccountFromCallerPhone(request.callerPhone);
            if (resolvedAccountId != null) {
                request.accountId = resolvedAccountId;
            }
        }
        if (String.isBlank(request.subject)) {
            throw new IllegalArgumentException('subject is required');
        }
        if (String.isBlank(request.activityDate)) {
            throw new IllegalArgumentException('activityDate is required');
        }
        if (String.isBlank(request.assigneeType)) {
            throw new IllegalArgumentException('assigneeType is required');
        }
        if (String.isBlank(request.assigneeId)) {
            throw new IllegalArgumentException('assigneeId is required');
        }

        String assigneeTypeNorm = request.assigneeType.toLowerCase();
        Id assigneeRecordId = parseId(request.assigneeId, 'assigneeId');

        // ── Dedupe check ──────────────────────────────────────────────────────
        // Only attempt when we have a concrete accountId and a type — these are
        // the two variable key axes. CreatedById is always the calling user.
        Id resolvedAccountId = parseAccountId(request.accountId);
        if (resolvedAccountId != null && String.isNotBlank(request.type)) {
            Task existing = findOpenTask(resolvedAccountId, request.type);
            if (existing != null) {
                String appended = appendCommentBlock(
                    existing.Description,
                    request.callerPhone,
                    request.forwardedToPhone,
                    request.description
                );
                existing.Description = truncateForDedupe(appended);
                update existing;
                // Re-query so the response reflects DB-side state (LastModifiedDate, IsClosed, etc).
                return [
                    SELECT
                        Id,
                        OwnerId,
                        WhoId,
                        WhatId,
                        Subject,
                        Description,
                        Status,
                        Priority,
                        ActivityDate,
                        Type,
                        CreatedById,
                        CreatedDate,
                        LastModifiedDate,
                        IsClosed
                    FROM Task
                    WHERE Id = :existing.Id
                    LIMIT 1
                ];
            }
        }
        // ── End dedupe ────────────────────────────────────────────────────────

        Task t = new Task();

        // WhatId fallback: explicit whatId wins; otherwise fall back to resolved
        // accountId so future dedupe queries can match on WhatId = accountId.
        if (String.isNotBlank(request.whatId)) {
            t.WhatId = parseId(request.whatId, 'whatId');
        } else if (resolvedAccountId != null) {
            t.WhatId = resolvedAccountId;
        }

        t.Subject = request.subject;
        t.Description = request.description;
        try {
            t.ActivityDate = Date.valueOf(request.activityDate);
        } catch (Exception ex) {
            throw new IllegalArgumentException('activityDate must be YYYY-MM-DD; got "' + request.activityDate + '"');
        }
        t.Priority = String.isNotBlank(request.priority) ? request.priority : 'Normal';
        t.Type = request.type;
        t.Status = String.isNotBlank(request.status) ? request.status : 'Not Started';

        if (CONTACT_TYPE.equals(assigneeTypeNorm)) {
            t.WhoId = assigneeRecordId;
            Id amOwnerId = resolveAccountManagerOwner(request.accountId, assigneeRecordId);
            if (amOwnerId != null) {
                t.OwnerId = amOwnerId;
            }
            // No AM → OwnerId omitted; Salesforce defaults it to the running user.
        } else if (USER_LIKE_TYPES.contains(assigneeTypeNorm)) {
            t.OwnerId = assigneeRecordId;
        } else {
            throw new IllegalArgumentException(
                'Unsupported assigneeType: "' +
                    request.assigneeType +
                    '". Valid values: Contact, User, Member, AccountManager, CSR, Producer.'
            );
        }

        insert t;
        return t;
    }

    // ── Dedupe helpers ────────────────────────────────────────────────────────

    /**
     * @description Look for an open Task created by the current user that shares the
     *              same WhatId (Account) and Type. IsClosed = false covers all
     *              non-terminal statuses without enumerating picklist values.
     * @return The first matching open Task (with Description and Id), or null.
     */
    @TestVisible
    private static Task findOpenTask(Id accountId, String taskType) {
        try {
            List<Task> tasks = [
                SELECT Id, Description
                FROM Task
                WHERE
                    WhatId = :accountId
                    AND Type = :taskType
                    AND CreatedById = :UserInfo.getUserId()
                    AND IsClosed = FALSE
                ORDER BY CreatedDate DESC
                LIMIT 1
            ];
            return tasks.isEmpty() ? null : tasks[0];
        } catch (Exception ex) {
            Logger.warn('RI_MCPReceptionistTaskService: dedupe Task query failed — ' + ex.getMessage());
            return null;
        }
    }

    /**
     * @description Cap the deduped-append Description to a safe length.
     *
     *              Task.Description has a 32,000-char platform field cap, but the org
     *              enforces a tighter rule: when an existing Task's Description is
     *              already ~14,950+ chars, any further-growing update is rejected with
     *              "this task has reached the character limit for comments. Please
     *              create a new task to continue." Cap at 14,500 — well below the
     *              threshold — so each deduped append leaves the row update-safe for
     *              the next call. Trim from the front to preserve the newest entry.
     */
    @TestVisible
    private static String truncateForDedupe(String appended) {
        if (appended == null || appended.length() <= 14500) {
            return appended;
        }
        return '[...older entries truncated]\n' + appended.right(14471);
    }

    /**
     * @description Append a timestamped forwarded-call comment block to an existing
     *              Task Description. Separates with a blank line and a horizontal rule.
     */
    @TestVisible
    private static String appendCommentBlock(
        String existingDescription,
        String callerPhone,
        String forwardedToPhone,
        String note
    ) {
        String timestamp = Datetime.now().formatGmt('yyyy-MM-dd\'T\'HH:mm:ss\'Z\'');
        String caller = String.isNotBlank(callerPhone) ? callerPhone : 'unknown';
        String forwarded = String.isNotBlank(forwardedToPhone) ? forwardedToPhone : 'unknown';
        String noteText = String.isNotBlank(note) ? note : '(no additional notes)';

        // Separator block always starts with a newline for visual spacing when
        // appended to an existing description. When the existing description is
        // blank we skip the leading newline so the field starts cleanly.
        String separator = String.isNotBlank(existingDescription) ? '\n' : '';
        String block =
            separator +
            '---\n' +
            '[' +
            timestamp +
            '] Forwarded-call follow-up\n' +
            'Caller: ' +
            caller +
            '\n' +
            'Forwarded to: ' +
            forwarded +
            '\n' +
            'Note: ' +
            noteText;

        return String.isNotBlank(existingDescription) ? existingDescription + block : block;
    }

    /**
     * @description Safely cast the raw accountId string to a Salesforce Id.
     *              Returns null on blank input or an invalid Id — never throws.
     */
    private static Id parseAccountId(String raw) {
        if (String.isBlank(raw)) {
            return null;
        }
        try {
            return (Id) raw;
        } catch (Exception ex) {
            return null;
        }
    }

    /**
     * @description Resolve the Account Manager UserId so a Contact-targeted task is still
     *              owned by a human. Tries the explicit accountId first, then falls back
     *              to the Contact's AccountId.
     */
    private static Id resolveAccountManagerOwner(String accountIdRaw, Id contactId) {
        Id accountId;
        if (String.isNotBlank(accountIdRaw)) {
            try {
                accountId = (Id) accountIdRaw;
            } catch (Exception ex) {
                accountId = null;
            }
        }

        if (accountId == null && contactId != null) {
            try {
                List<Contact> contacts = [
                    SELECT AccountId
                    FROM Contact
                    WHERE Id = :contactId
                    LIMIT 1
                ];
                if (!contacts.isEmpty()) {
                    accountId = contacts[0].AccountId;
                }
            } catch (Exception ex) {
                Logger.warn('RI_MCPReceptionistTaskService: Contact AccountId lookup failed — ' + ex.getMessage());
            }
        }

        if (accountId == null) {
            return null;
        }

        try {
            List<Account> accs = [
                SELECT VRNA__Account_Manager__c
                FROM Account
                WHERE Id = :accountId
                LIMIT 1
            ];
            if (!accs.isEmpty()) {
                return accs[0].VRNA__Account_Manager__c;
            }
        } catch (Exception ex) {
            Logger.warn('RI_MCPReceptionistTaskService: Account Manager lookup failed — ' + ex.getMessage());
        }
        return null;
    }

    private static Id parseId(String raw, String fieldName) {
        try {
            return (Id) raw;
        } catch (Exception ex) {
            throw new IllegalArgumentException(fieldName + ' is not a valid Salesforce Id: "' + raw + '"');
        }
    }

    // -------------------------------------------------------------------------
    // Phone-based resolution helpers
    // -------------------------------------------------------------------------

    /**
     * @description Resolve the forwarded-to phone to either a User (preferred) or a
     *              Contact. User wins when both match — internal agency lines are the
     *              intentional transfer target. Ties broken by most-recently-modified;
     *              Users additionally filtered to IsActive=true.
     * @return AssigneeMatch (recordId + 'User'|'Contact') or null when nothing matches.
     */
    private static AssigneeMatch resolveAssigneeFromPhone(String phone) {
        List<String> variants = phoneVariants(phone);
        if (variants.isEmpty()) {
            return null;
        }

        try {
            List<User> users = [
                SELECT Id, LastModifiedDate
                FROM User
                WHERE IsActive = TRUE AND Phone IN :variants
                ORDER BY LastModifiedDate DESC
                LIMIT 5
            ];
            if (!users.isEmpty()) {
                AssigneeMatch m = new AssigneeMatch();
                m.recordId = users[0].Id;
                m.typeLabel = 'User';
                return m;
            }
        } catch (Exception ex) {
            Logger.warn('RI_MCPReceptionistTaskService: User phone search failed — ' + ex.getMessage());
        }

        try {
            List<Contact> contacts = [
                SELECT Id, AccountId, LastModifiedDate
                FROM Contact
                WHERE Phone IN :variants OR MobilePhone IN :variants OR HomePhone IN :variants
                ORDER BY LastModifiedDate DESC
                LIMIT 5
            ];
            if (!contacts.isEmpty()) {
                AssigneeMatch m = new AssigneeMatch();
                m.recordId = contacts[0].Id;
                m.typeLabel = 'Contact';
                return m;
            }
        } catch (Exception ex) {
            Logger.warn('RI_MCPReceptionistTaskService: Contact phone search failed — ' + ex.getMessage());
        }

        return null;
    }

    /**
     * @description Resolve the caller phone to an Account Id. Mirrors the
     *              progressive search in RI_ReceptionistLookupService.accountIdsFromPhone:
     *              Account-level fields first, then Contact-linked accounts. Picks the
     *              most-recently-modified record on ties.
     */
    private static Id resolveAccountFromCallerPhone(String phone) {
        List<String> variants = phoneVariants(phone);
        if (variants.isEmpty()) {
            return null;
        }
        String normalized = RI_ReceptionistLookupService.normalizePhone(phone);

        try {
            List<Account> accs = [
                SELECT Id, LastModifiedDate
                FROM Account
                WHERE
                    Normalized_Phone__c = :normalized
                    OR Phone IN :variants
                    OR VRNA__Preferred_Phone__c IN :variants
                    OR VRNA__Secondary_Phone__c IN :variants
                    OR Home_Phone_Number__c IN :variants
                ORDER BY LastModifiedDate DESC
                LIMIT 5
            ];
            if (!accs.isEmpty()) {
                return accs[0].Id;
            }
        } catch (Exception ex) {
            Logger.warn('RI_MCPReceptionistTaskService: Account phone search failed — ' + ex.getMessage());
        }

        try {
            List<Contact> contacts = [
                SELECT AccountId, LastModifiedDate
                FROM Contact
                WHERE AccountId != NULL AND (Phone IN :variants OR MobilePhone IN :variants OR HomePhone IN :variants)
                ORDER BY LastModifiedDate DESC
                LIMIT 5
            ];
            if (!contacts.isEmpty()) {
                return contacts[0].AccountId;
            }
        } catch (Exception ex) {
            Logger.warn('RI_MCPReceptionistTaskService: Contact-linked account search failed — ' + ex.getMessage());
        }

        return null;
    }

    /**
     * @description Build common formatted variants of a phone number so SOQL `IN`
     *              comparisons can match values stored in mixed formats. Returns an
     *              empty list when the input is blank or has fewer than 10 digits.
     */
    private static List<String> phoneVariants(String phone) {
        if (String.isBlank(phone)) {
            return new List<String>();
        }
        String digits = phone.replaceAll('[^0-9]', '');
        if (digits.length() < 10) {
            return new List<String>{ phone };
        }
        String last10 = digits.substring(digits.length() - 10);
        String area = last10.substring(0, 3);
        String prefix = last10.substring(3, 6);
        String line = last10.substring(6);

        return new List<String>{
            last10,
            '(' +
            area +
            ') ' +
            prefix +
            '-' +
            line,
            area +
            '-' +
            prefix +
            '-' +
            line,
            area +
            '.' +
            prefix +
            '.' +
            line,
            area +
            ' ' +
            prefix +
            ' ' +
            line,
            '+1' + last10,
            '+1 ' +
            area +
            ' ' +
            prefix +
            ' ' +
            line,
            '+1-' +
            area +
            '-' +
            prefix +
            '-' +
            line,
            '1-' +
            area +
            '-' +
            prefix +
            '-' +
            line,
            phone
        };
    }
}
