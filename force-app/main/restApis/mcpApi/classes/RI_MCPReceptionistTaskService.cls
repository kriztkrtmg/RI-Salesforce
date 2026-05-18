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
     */
    public class TaskRequest {
        public String assigneeType; // Required — Contact | User | Member | AccountManager | CSR | Producer
        public String assigneeId; // Required — Contact Id (003) or User Id (005) depending on type
        public String accountId; // Optional — drives Account-Manager fallback when assigneeType=Contact
        public String whatId; // Optional — related Policy / Account / etc.
        public String subject; // Required
        public String description; // Optional
        public String activityDate; // Required, YYYY-MM-DD
        public String priority; // Optional — defaults "Normal"
        public String type; // Optional — Call, Follow-up, etc.
        public String status; // Optional — defaults "Not Started"
    }

    /**
     * @description Validate the request, resolve the assignee into Task OwnerId/WhoId,
     *              insert, and return the created Task record.
     * @param request Populated TaskRequest; subject, activityDate, assigneeType, and
     *                assigneeId are mandatory.
     * @return        The inserted Task record (with Id populated).
     * @throws IllegalArgumentException when required fields are missing, the assigneeType
     *         is unrecognised, or any provided Id is not a valid Salesforce Id.
     */
    public static Task createTask(TaskRequest request) {
        if (request == null) {
            throw new IllegalArgumentException('request must not be null');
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
}
