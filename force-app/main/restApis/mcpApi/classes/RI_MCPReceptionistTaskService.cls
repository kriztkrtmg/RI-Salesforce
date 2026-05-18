/**
 * @description Service class for creating follow-up Tasks raised by the AI Receptionist
 *              (ElevenLabs / Vapi) when a forwarded call goes unanswered. The redirected
 *              party — Contact, Account Manager, CSR, Producer, or any User-like role —
 *              is supplied by VAPI and resolved here into the appropriate Task fields:
 *              OwnerId for User-like assignees, WhoId for Contact assignees with an
 *              Account-Manager OwnerId fallback so the work still routes to a human.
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
     *              insert, and return the created Task record.
     * @param request Populated TaskRequest; subject and activityDate are mandatory.
     *                assigneeId may be resolved from forwardedToPhone, and accountId
     *                may be resolved from callerPhone.
     * @return        The inserted Task record (with Id populated).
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

        Task t = new Task();

        if (String.isNotBlank(request.whatId)) {
            t.WhatId = parseId(request.whatId, 'whatId');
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
