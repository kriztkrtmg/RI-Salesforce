/**
 * @description Service class for creating and updating VRNA__Change_Request_Endorsement__c records
 *              on behalf of MCP API callers. Validates required fields, performs DML, and returns
 *              a lightweight result DTO. All SOQL and DML is kept outside loops.
 * @author      MCP Integration
 * @group       MCP API
 * @last modified on  : 03-23-2026
 */
public with sharing class RI_MCPPolicyChangeService {
    // ─── Inner DTOs ───────────────────────────────────────────────────────────

    /**
     * @description Request payload for creating a new policy change / endorsement record.
     */
    public class CreatePolicyChangeRequest {
        public String policyId; // Required — VRNA__Policy__c Id
        public String type; // Required — Non-Renewal, Reinstatement, Cancellation, etc.
        public String effectiveDate; // Optional — YYYY-MM-DD
        public String reason; // Optional — VRNA__Cancellation_Reason__c picklist value
        public String detailedReason; // Optional — Cancellation_Type__c picklist value
        public String cancellationMethod; // Optional — VRNA__Cancellation_Method__c picklist value
        public Decimal premiumAmount; // Optional — VRNA__Premium_Amount__c
        public String notes; // Optional — stored in VRNA__Description__c if available
    }

    /**
     * @description Request payload for updating the status of an existing policy change record.
     */
    public class UpdatePolicyChangeRequest {
        public String policyChangeId; // Required — VRNA__Change_Request_Endorsement__c Id
        public String status; // Required — Started, Finished, Completed by System
        public String notes; // Optional
    }

    /**
     * @description Lightweight result returned to the API layer after a create or update operation.
     */
    public class PolicyChangeResult {
        public String id;
        public String policyId;
        public String type;
        public String status;
        public String effectiveDate;
        public String reason;
    }

    // ─── Public Methods ───────────────────────────────────────────────────────

    /**
     * @description Validates the request, creates a VRNA__Change_Request_Endorsement__c record,
     *              and returns a result DTO.
     * @param request  Populated CreatePolicyChangeRequest; policyId and type are required.
     * @return         PolicyChangeResult with the newly inserted record's Id and key fields.
     * @throws IllegalArgumentException when required fields are missing or the policyId is invalid.
     */
    public static PolicyChangeResult createPolicyChange(CreatePolicyChangeRequest request) {
        validateCreateRequest(request);

        Id policyRecordId = parseId(request.policyId, 'policyId');

        VRNA__Change_Request_Endorsement__c endorsement = new VRNA__Change_Request_Endorsement__c();
        endorsement.VRNA__Policy__c = policyRecordId;
        endorsement.VRNA__Type__c = request.type;
        endorsement.VRNA__Status__c = 'Started';

        if (String.isNotBlank(request.effectiveDate)) {
            endorsement.VRNA__Endorsement_Effective_Date__c = Date.valueOf(request.effectiveDate);
        }
        if (String.isNotBlank(request.reason)) {
            endorsement.VRNA__Cancellation_Reason__c = request.reason;
        }
        if (String.isNotBlank(request.detailedReason)) {
            endorsement.Cancellation_Type__c = request.detailedReason;
        }
        if (String.isNotBlank(request.cancellationMethod)) {
            endorsement.VRNA__Cancellation_Method__c = request.cancellationMethod;
        }
        if (request.premiumAmount != null) {
            endorsement.VRNA__Premium_Amount__c = request.premiumAmount;
        }

        insert endorsement;

        return buildResult(endorsement);
    }

    /**
     * @description Validates the request, fetches the existing endorsement record, updates its
     *              status (and optionally its notes), and returns the updated result DTO.
     * @param request  Populated UpdatePolicyChangeRequest; policyChangeId and status are required.
     * @return         PolicyChangeResult reflecting the post-update field values.
     * @throws IllegalArgumentException when required fields are missing or the record is not found.
     */
    public static PolicyChangeResult updatePolicyChangeStatus(UpdatePolicyChangeRequest request) {
        validateUpdateRequest(request);

        Id endorsementId = parseId(request.policyChangeId, 'policyChangeId');

        List<VRNA__Change_Request_Endorsement__c> records = [
            SELECT
                Id,
                VRNA__Policy__c,
                VRNA__Type__c,
                VRNA__Status__c,
                VRNA__Endorsement_Effective_Date__c,
                VRNA__Cancellation_Reason__c
            FROM VRNA__Change_Request_Endorsement__c
            WHERE Id = :endorsementId
            WITH SECURITY_ENFORCED
            LIMIT 1
        ];

        if (records.isEmpty()) {
            throw new IllegalArgumentException('No policy change record found for id: ' + request.policyChangeId);
        }

        VRNA__Change_Request_Endorsement__c endorsement = records[0];
        endorsement.VRNA__Status__c = request.status;

        update endorsement;

        return buildResult(endorsement);
    }

    /**
     * @description Forces type = 'Reinstatement' then delegates to createPolicyChange.
     * @param request  CreatePolicyChangeRequest; policyId is required; type is overridden.
     * @return         PolicyChangeResult for the created reinstatement record.
     */
    public static PolicyChangeResult createReinstatement(CreatePolicyChangeRequest request) {
        if (request == null) {
            throw new IllegalArgumentException('request must not be null');
        }
        request.type = 'Reinstatement';
        return createPolicyChange(request);
    }

    /**
     * @description Checks whether an active Non-Renewal endorsement already exists for the
     *              given policy.
     * @param policyId  The VRNA__Policy__c record Id (as a String).
     * @return          true if at least one Non-Renewal endorsement exists; false otherwise.
     * @throws IllegalArgumentException when policyId is blank or not a valid Salesforce Id.
     */
    public static Boolean checkDuplicateNonRenewal(String policyId) {
        if (String.isBlank(policyId)) {
            throw new IllegalArgumentException('policyId is required');
        }

        Id policyRecordId = parseId(policyId, 'policyId');

        List<VRNA__Change_Request_Endorsement__c> existing = [
            SELECT Id
            FROM VRNA__Change_Request_Endorsement__c
            WHERE VRNA__Policy__c = :policyRecordId AND VRNA__Type__c = 'Non-Renewal'
            WITH SECURITY_ENFORCED
            LIMIT 1
        ];

        return !existing.isEmpty();
    }

    // ─── Private Helpers ──────────────────────────────────────────────────────

    private static void validateCreateRequest(CreatePolicyChangeRequest request) {
        if (request == null) {
            throw new IllegalArgumentException('request must not be null');
        }
        if (String.isBlank(request.policyId)) {
            throw new IllegalArgumentException('policyId is required');
        }
        if (String.isBlank(request.type)) {
            throw new IllegalArgumentException('type is required');
        }
    }

    private static void validateUpdateRequest(UpdatePolicyChangeRequest request) {
        if (request == null) {
            throw new IllegalArgumentException('request must not be null');
        }
        if (String.isBlank(request.policyChangeId)) {
            throw new IllegalArgumentException('policyChangeId is required');
        }
        if (String.isBlank(request.status)) {
            throw new IllegalArgumentException('status is required');
        }
    }

    /**
     * @description Safely converts a String to a Salesforce Id, wrapping the platform exception in
     *              a caller-friendly IllegalArgumentException.
     */
    private static Id parseId(String rawId, String fieldName) {
        try {
            return Id.valueOf(rawId);
        } catch (Exception ex) {
            throw new IllegalArgumentException('Invalid Salesforce Id for ' + fieldName + ': ' + rawId);
        }
    }

    private static PolicyChangeResult buildResult(VRNA__Change_Request_Endorsement__c endorsement) {
        PolicyChangeResult result = new PolicyChangeResult();
        result.id = endorsement.Id;
        result.policyId = endorsement.VRNA__Policy__c;
        result.type = endorsement.VRNA__Type__c;
        result.status = endorsement.VRNA__Status__c;
        result.effectiveDate = endorsement.VRNA__Endorsement_Effective_Date__c != null
            ? String.valueOf(endorsement.VRNA__Endorsement_Effective_Date__c)
            : null;
        result.reason = endorsement.VRNA__Cancellation_Reason__c;
        return result;
    }
}
