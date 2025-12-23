/**
 * @description       : Trigger handler for Document_Item__c that updates Policy compliance fields
 *                      when documents are requested, uploaded, or e-sign completed/requested.
 *                      Sets fields to "Requested" when status is Requested or E-Sign Requested.
 *                      Sets fields to "Yes" when status is Uploaded or E-Sign Completed.
 *                      Sets fields to "No" when status is Deleted or Cancelled.
 * @author            : Auto
 * @last modified on  : 2025-01-16
 */
public with sharing class RI_DocumentItemTriggerHandler {
    /**
     * @description Maps VDocs GenCode to Policy field API names
     *              Based on compliance checklist mapping in new business flow
     */
    private static final Map<String, String> GENCODE_TO_POLICY_FIELD = new Map<String, String>{
        // Signed Applications
        'SIGNAPP' => 'Signed_Application_provided__c',
        'APP' => 'Signed_Application_provided__c',
        'ACORD' => 'Signed_Application_provided__c',
        // Auto - Prior Insurance
        'AUTOPOP' => 'Proof_of_Prior__c',
        'CLAUTOPOP' => 'Proof_of_Prior__c',
        // Auto - Driver Related
        'AUTODREXL' => 'Any_excluded_drivers__c',
        'MVR' => 'MVRs_Provided_with_Quote_if_Applicable__c',
        'DRISCH' => 'MVRs_Provided_with_Quote_if_Applicable__c',
        // Auto - UM/UIM
        'AUTOUMUIM' => 'UM_UIM_is_rejected_lower_limit_than_BI__c',
        'SIGNUMUIM' => 'UM_UIM_is_rejected_lower_limit_than_BI__c',
        'TRUCKUMUIM' => 'UM_UIM_is_Rejected__c',
        // Auto - Discounts
        'AUTODEFDRV' => 'Defensive_Driving_Discount_Applied__c',
        'AUTOGOODS' => 'Good_Student_Discount_Applied__c',
        'PLAUTOPOH' => 'Proof_of_Homeownership_Discount_Applied__c',
        // Auto - PIP
        'AUTOPIPREJ' => 'PIP_Rejected__c',
        // Home - Discounts
        'HOMECCENTAL' => 'Central_Alarm_Discount_Applied__c',
        'HOMEWM' => 'Wind_Mitigation_discount__c',
        'HOME4POINT' => 'Have_4_point_inspections_done__c',
        'HOMEPONP' => 'Proof_of_Prior_New_Purchase_Provided__c',
        // Flood
        'WAIVER' => 'Flood_Policy_Rejection_Acceptance_Form__c',
        'FLELECERT' => 'Flood_Policy_Rejection_Acceptance_Form__c',
        // Photos
        'PHOTO' => 'Carrier_Requested_Photos__c',
        // Underlying Policies
        'UNDPOLICY' => 'Different_carriers_for_base_policies__c',
        // Life Insurance
        'LIFEBENAPP' => 'Beneficiary_Forms_Submitted__c',
        // Loss Runs
        'LOSSRUN' => 'Loss_Runs_Provided_with_the_Quote__c',
        // Terrorism
        'SIGNTRIA' => 'Terrorism_Form_Signed_if_Rejected__c',
        // Quote & Proposal
        'QUOTE' => 'Quote_Proposal_Signed__c',
        'CLQPROP' => 'Quote_Proposal_Signed__c',
        'TRUCKQPROP' => 'Quote_Proposal_Submitted__c',
        // Supplemental Applications
        'CLSIGNSAPP' => 'Supplemental_Applications_Submitted__c',
        // Diligent Effort
        'SIGNSLDD' => 'Diligent_Effort_Forms_Submitted__c',
        // Policy Binder
        'BIND' => 'Policy_Binder_Submitted__c',
        // Trucking - IFTA & Identification
        'TRUCKIFTA' => 'IFTA_reports_provided_with_the_quote__c',
        'TRUCKMCDOT' => 'FEIN_MC_DOT_numbers_provided__c',
        // Trucking - Garaging Address
        'TRUCKGADD' => 'Address_Discrepancies__c',
        'PLAUTOGADD' => 'Address_Discrepancies__c',
        // Vehicle Schedule
        'VEHSCH' => 'MVRs_Provided_with_Quote_if_Applicable__c'
    };

    /**
     * @description Maps Document_Type__c values to Policy field API names for special cases
     *              where GenCode might not be set (e.g., 'Policy Document' for NFIP)
     */
    private static final Map<String, String> DOCUMENT_TYPE_TO_POLICY_FIELD = new Map<String, String>{
        'Policy Document' => 'NFIP_policy_submitted__c'
    };

    /**
     * @description Handles after insert and after update events
     * @param newList List of new/updated Document_Item__c records
     * @param oldMap Map of old Document_Item__c records by ID (null for insert)
     */
    public static void handleAfterInsertUpdate(List<Document_Item__c> newList, Map<Id, Document_Item__c> oldMap) {
        List<Document_Item__c> itemsToProcess = new List<Document_Item__c>();

        for (Document_Item__c item : newList) {
            // Only process if:
            // 1. Parent is a Policy
            // 2. Status is 'Requested', 'E-Sign Requested', 'Waiver Requested', 'Uploaded', 'Received',
            //    'E-Sign Completed', 'Waiver Completed', 'E-Sign In Progress', 'Waiver In Progress',
            //    'Deleted', or 'Cancelled'
            // 3. For updates: status changed to one of these values
            if (
                item.Parent_Object_Type__c == 'Policy' &&
                (item.Status__c == 'Requested' ||
                item.Status__c == 'E-Sign Requested' ||
                item.Status__c == 'Waiver Requested' ||
                item.Status__c == 'Uploaded' ||
                item.Status__c == 'Received' ||
                item.Status__c == 'E-Sign Completed' ||
                item.Status__c == 'Waiver Completed' ||
                item.Status__c == 'E-Sign In Progress' ||
                item.Status__c == 'Waiver In Progress' ||
                item.Status__c == 'Deleted' ||
                item.Status__c == 'Cancelled')
            ) {
                // For updates, check if status changed
                if (oldMap == null || oldMap.get(item.Id).Status__c != item.Status__c) {
                    itemsToProcess.add(item);
                }
            }
        }

        if (!itemsToProcess.isEmpty()) {
            updatePolicyComplianceFields(itemsToProcess);
        }
    }

    /**
     * @description Updates Policy compliance fields based on document GenCode or Document Type
     * @param items List of Document_Item__c records to process
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    private static void updatePolicyComplianceFields(List<Document_Item__c> items) {
        Map<Id, VRNA__Policy__c> policiesToUpdate = new Map<Id, VRNA__Policy__c>();

        for (Document_Item__c item : items) {
            String policyFieldApiName = getPolicyFieldApiName(item);
            if (String.isBlank(policyFieldApiName)) {
                continue;
            }

            String fieldValue = getFieldValueForStatus(item.Status__c);
            if (String.isBlank(fieldValue)) {
                continue;
            }

            Id policyId = Id.valueOf(item.Parent_Record_Id__c);

            // Create or get policy record to update
            if (!policiesToUpdate.containsKey(policyId)) {
                policiesToUpdate.put(policyId, new VRNA__Policy__c(Id = policyId));
            }

            VRNA__Policy__c policy = policiesToUpdate.get(policyId);
            policy.put(policyFieldApiName, fieldValue);
        }

        if (!policiesToUpdate.isEmpty()) {
            try {
                update policiesToUpdate.values();
            } catch (Exception e) {
                // Log error but don't fail the transaction
                System.debug(LoggingLevel.ERROR, 'Error updating Policy compliance fields: ' + e.getMessage());
            }
        }
    }

    /**
     * @description Gets the Policy field API name from GenCode or Document Type
     * @param item Document_Item__c record
     * @return Policy field API name or null if not found
     */
    private static String getPolicyFieldApiName(Document_Item__c item) {
        String genCode = item.VDocs_GenCode__c;
        String documentType = item.Document_Type__c;

        // First, try to get field from GenCode mapping
        if (String.isNotBlank(genCode) && GENCODE_TO_POLICY_FIELD.containsKey(genCode)) {
            return GENCODE_TO_POLICY_FIELD.get(genCode);
        }

        // Fallback: try Document Type mapping (for special cases like 'Policy Document')
        if (String.isNotBlank(documentType) && DOCUMENT_TYPE_TO_POLICY_FIELD.containsKey(documentType)) {
            return DOCUMENT_TYPE_TO_POLICY_FIELD.get(documentType);
        }

        return null;
    }

    /**
     * @description Gets the field value based on document status
     * @param status Document status
     * @return Field value ('Requested', 'Yes', or 'No') or null if status doesn't match
     */
    private static String getFieldValueForStatus(String status) {
        if (status == 'Requested' || status == 'E-Sign Requested' || status == 'Waiver Requested') {
            return 'Requested';
        }
        if (
            status == 'Uploaded' ||
            status == 'Received' ||
            status == 'E-Sign Completed' ||
            status == 'Waiver Completed' ||
            status == 'E-Sign In Progress' ||
            status == 'Waiver In Progress'
        ) {
            return 'Yes';
        }
        if (status == 'Deleted' || status == 'Cancelled') {
            return 'No';
        }
        return null;
    }
}
