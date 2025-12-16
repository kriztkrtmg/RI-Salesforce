/**
 * @description       : Trigger handler for Document_Item__c that updates Policy compliance fields
 *                      when documents are requested, uploaded, or e-sign completed/requested.
 *                      Sets fields to "Requested" when status is Requested or E-Sign Requested.
 *                      Sets fields to "Yes" when status is Uploaded or E-Sign Completed.
 * @author            : Auto
 * @last modified on  : 2025-01-16
 */
public with sharing class RI_DocumentItemTriggerHandler {
    /**
     * @description Maps VDocs GenCode to Policy field API names
     *              Based on compliance checklist mapping in new business flow
     */
    private static final Map<String, String> GENCODE_TO_POLICY_FIELD = new Map<String, String>{
        'SIGNAPP' => 'Signed_Application_provided__c',
        'AUTOPOP' => 'Proof_of_Prior__c',
        'AUTODREXL' => 'Any_excluded_drivers__c',
        'AUTOUMUIM' => 'UM_UIM_is_rejected_lower_limit_than_BI__c',
        'AUTODEFDRV' => 'Defensive_Driving_Discount_applied__c',
        'AUTOGOODS' => 'Good_Student_Discount_applied__c',
        'PLAUTOPOH' => 'Proof_of_Homeownership_Discount_applied__c',
        'AUTOPIPREJ' => 'PIP_rejected__c',
        'HOMECCENTAL' => 'Central_Alarm_discount_applied__c',
        'HOMEWM' => 'Wind_Mitigation_discount__c',
        'HOME4POINT' => 'Have_4_point_inspections_done__c',
        'WAIVER' => 'Flood_policy_rejection_acceptance_form__c',
        'HOMEPONP' => 'Proof_of_Prior_New_Purchase_provided__c',
        'APP' => 'Signed_Application_provided__c',
        'PHOTO' => 'Carrier_requested_photos__c',
        'UNDPOLICY' => 'Different_carriers_for_base_policies__c',
        'LIFEBENAPP' => 'Beneficiary_forms_submitted__c',
        'LOSSRUN' => 'Loss_Runs_provided_with_the_quote__c',
        'SIGNTRIA' => 'Terrorism_Form_signed_if_rejected__c',
        'CLQPROP' => 'Quote_Proposal_signed__c',
        'CLSIGNSAPP' => 'Supplemental_Applications_submitted__c',
        'SIGNSLDD' => 'Diligent_effort_forms_submitted__c',
        'TRUCKQPROP' => 'Quote_Proposal_submitted__c',
        'BIND' => 'Policy_Binder_submitted__c',
        'MVR' => 'MVRs_provided_with_Quote_if_applicable__c',
        'TRUCKUMUIM' => 'UM_UIM_is_rejected__c',
        'TRUCKIFTA' => 'IFTA_reports_provided_with_the_quote__c',
        'TRUCKMCDOT' => 'FEIN_MC_DOT_numbers_provided__c'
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
            // 2. Status is 'Requested', 'E-Sign Requested', 'Uploaded', or 'E-Sign Completed'
            // 3. For updates: status changed to one of these values
            if (
                item.Parent_Object_Type__c == 'Policy' &&
                (item.Status__c == 'Requested' ||
                item.Status__c == 'E-Sign Requested' ||
                item.Status__c == 'Uploaded' ||
                item.Status__c == 'E-Sign Completed')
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
     * @return Field value ('Requested' or 'Yes') or null if status doesn't match
     */
    private static String getFieldValueForStatus(String status) {
        if (status == 'Requested' || status == 'E-Sign Requested') {
            return 'Requested';
        }
        if (status == 'Uploaded' || status == 'E-Sign Completed') {
            return 'Yes';
        }
        return null;
    }
}
