/**
 * @description Read-only service for Policy-related child records exposed
 *              via the Submission API. Pairs with RI_PolicyRestApi sub-routes:
 *                GET /api/v2/policies/{policyId}/quotes     (Proposed_Carrier__c)
 *                GET /api/v2/policies/{policyId}/documents  (Document_Item__c)
 *                GET /api/v2/policies/{policyId}/changes    (VRNA__Change_Request_Endorsement__c)
 *
 *              The Submission API ingests new policies; these endpoints surface
 *              downstream artifacts so integrators can round-trip without going
 *              to the MCP API. Write paths for these objects remain on MCP.
 */
@SuppressWarnings('PMD.ApexCRUDViolation')
public without sharing class RI_PolicyRelatedService {
    /**
     * @description Returns Proposed_Carrier__c rows attached to the policy.
     *              Read-only — the legacy `policy.quotedCarriers[]` inbound
     *              write path was retired from CAP. Other code paths
     *              (downstream quoting workflow) still populate
     *              Proposed_Carrier__c; this endpoint surfaces those rows.
     */
    public static List<RI_PolicyRelatedDTO.QuoteRef> readQuotes(String policyId) {
        Id sfId = resolvePolicyId(policyId);
        List<RI_PolicyRelatedDTO.QuoteRef> out = new List<RI_PolicyRelatedDTO.QuoteRef>();
        if (!Schema.sObjectType.Proposed_Carrier__c.isAccessible()) {
            return out;
        }
        // Carrier_Name__c is an Account lookup (issuing carrier). Traverse to surface
        // the carrier code (Carrier_Short_Name__c) and display name.
        for (Proposed_Carrier__c q : [
            SELECT
                Id,
                Carrier_Name__c,
                Carrier_Name__r.Name,
                Carrier_Name__r.Carrier_Short_Name__c,
                Quoting_Carrier_Code__c,
                Premium__c,
                Status__c,
                Policy_Term__c,
                Comments__c,
                Source__c,
                Competitive_Quote_Flag__c,
                CreatedDate,
                LastModifiedDate
            FROM Proposed_Carrier__c
            WHERE Policy__c = :sfId
            ORDER BY CreatedDate DESC
            LIMIT 200
        ]) {
            RI_PolicyRelatedDTO.QuoteRef dto = new RI_PolicyRelatedDTO.QuoteRef();
            Account carrier = q.Carrier_Name__r;
            dto.name = carrier == null ? null : carrier.Name;
            // Prefer the carrier's short-name code; fall back to the quote's local
            // picklist code if the lookup is empty.
            dto.code = carrier == null ? q.Quoting_Carrier_Code__c : carrier.Carrier_Short_Name__c;
            if (String.isBlank(dto.code)) {
                dto.code = q.Quoting_Carrier_Code__c;
            }
            dto.premium = q.Premium__c;
            dto.status = q.Status__c;
            dto.term = q.Policy_Term__c;
            dto.comments = q.Comments__c;
            dto.source = q.Source__c;
            dto.competitive = q.Competitive_Quote_Flag__c;
            dto.createdAt = q.CreatedDate;
            dto.updatedAt = q.LastModifiedDate;
            out.add(dto);
        }
        return out;
    }

    /**
     * @description Returns Document_Item__c rows whose Parent_Record_Id__c
     *              matches the policy. Read-only; document creation/upload
     *              remains on MCP.
     */
    public static List<RI_PolicyRelatedDTO.DocumentRef> readDocuments(String policyId) {
        Id sfId = resolvePolicyId(policyId);
        List<RI_PolicyRelatedDTO.DocumentRef> out = new List<RI_PolicyRelatedDTO.DocumentRef>();
        if (!Schema.sObjectType.Document_Item__c.isAccessible()) {
            return out;
        }
        String sfIdStr = String.valueOf(sfId);
        for (Document_Item__c d : [
            SELECT
                Id,
                Document_Type__c,
                Customer_Document_Label__c,
                Agent_Document_Label__c,
                Status__c,
                Is_Required__c,
                Is_Internal__c,
                Needs_ESign__c,
                Request_Date__c,
                Upload_Date__c,
                Completed_Date__c,
                Notes__c,
                Source__c,
                Parent_Object_Type__c,
                Parent_Record_Id__c,
                CreatedDate,
                LastModifiedDate
            FROM Document_Item__c
            WHERE Parent_Record_Id__c = :sfIdStr
            ORDER BY CreatedDate DESC
            LIMIT 200
        ]) {
            RI_PolicyRelatedDTO.DocumentRef dto = new RI_PolicyRelatedDTO.DocumentRef();
            dto.documentType = d.Document_Type__c;
            dto.customerLabel = d.Customer_Document_Label__c;
            dto.agentLabel = d.Agent_Document_Label__c;
            dto.status = d.Status__c;
            dto.isRequired = d.Is_Required__c;
            dto.isInternal = d.Is_Internal__c;
            dto.needsESign = d.Needs_ESign__c;
            dto.requestDate = d.Request_Date__c == null ? null : String.valueOf(d.Request_Date__c);
            dto.uploadDate = d.Upload_Date__c == null ? null : String.valueOf(d.Upload_Date__c);
            dto.completedDate = d.Completed_Date__c == null ? null : String.valueOf(d.Completed_Date__c);
            dto.notes = d.Notes__c;
            dto.source = d.Source__c;
            dto.parentObjectType = d.Parent_Object_Type__c;
            dto.createdAt = d.CreatedDate;
            dto.updatedAt = d.LastModifiedDate;
            out.add(dto);
        }
        return out;
    }

    /**
     * @description Returns VRNA__Change_Request_Endorsement__c rows linked to
     *              the policy. Read-only; change requests are created/updated
     *              on MCP.
     */
    public static List<RI_PolicyRelatedDTO.ChangeRef> readChanges(String policyId) {
        Id sfId = resolvePolicyId(policyId);
        List<RI_PolicyRelatedDTO.ChangeRef> out = new List<RI_PolicyRelatedDTO.ChangeRef>();
        if (!Schema.sObjectType.VRNA__Change_Request_Endorsement__c.isAccessible()) {
            return out;
        }
        for (VRNA__Change_Request_Endorsement__c c : [
            SELECT
                Id,
                Name,
                VRNA__Type__c,
                VRNA__Cancellation_Method__c,
                VRNA__Cancellation_Reason__c,
                VRNA__Endorsement_Effective_Date__c,
                CreatedDate,
                LastModifiedDate
            FROM VRNA__Change_Request_Endorsement__c
            WHERE VRNA__Policy__c = :sfId
            ORDER BY VRNA__Endorsement_Effective_Date__c DESC
            LIMIT 200
        ]) {
            RI_PolicyRelatedDTO.ChangeRef dto = new RI_PolicyRelatedDTO.ChangeRef();
            dto.name = c.Name;
            dto.type = c.VRNA__Type__c;
            dto.cancellationMethod = c.VRNA__Cancellation_Method__c;
            dto.cancellationReason = c.VRNA__Cancellation_Reason__c;
            dto.endorsementEffectiveDate = c.VRNA__Endorsement_Effective_Date__c == null
                ? null
                : String.valueOf(c.VRNA__Endorsement_Effective_Date__c);
            dto.createdAt = c.CreatedDate;
            dto.updatedAt = c.LastModifiedDate;
            out.add(dto);
        }
        return out;
    }

    /**
     * @description Resolves a caller-supplied policy id to an internal id.
     *              Accepts either the external id (preferred) or the platform
     *              internal id (15/18-char alphanumeric). Throws
     *              RI_ConflictException (mapped to 404 by callers) when the
     *              policy can't be found.
     */
    private static Id resolvePolicyId(String policyId) {
        if (String.isBlank(policyId)) {
            throw new RI_MissingParamException('policyId is required');
        }
        String trimmed = policyId.trim();
        Boolean internalForm = RI_RestPathUtil.looksLikeInternalId(trimmed);
        List<VRNA__Policy__c> found;
        if (internalForm) {
            found = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE Id = :trimmed OR Legacy_PolicyId__c = :trimmed
                LIMIT 1
            ];
        } else {
            found = [
                SELECT Id
                FROM VRNA__Policy__c
                WHERE Legacy_PolicyId__c = :trimmed
                LIMIT 1
            ];
        }
        if (found.isEmpty()) {
            throw new RI_ConflictException('No Policy matches policyId=' + policyId);
        }
        return found[0].Id;
    }
}
