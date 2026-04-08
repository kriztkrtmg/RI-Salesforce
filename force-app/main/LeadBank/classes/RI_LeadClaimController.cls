/**
 * @description       : Controller for claiming Lead records
 * @author            : Prakash
 * @group             : Lead Management
 */
public without sharing class RI_LeadClaimController {
    /**
     * @description
     *   Claims a Lead_Bank__c record by updating the Lead_Assigned_To__c, OwnerId, and Lead_Status__c to the current user.
     *   Also updates the related Policy's OwnerId to the current user.
     *   Notification and email are handled by flow.
     * @param leadId The Lead_Bank__c record ID to claim.
     * @return Map<String, Object> with success flag and message.
     */
    @AuraEnabled
    public static Map<String, Object> claimLead(Id leadId) {
        try {
            return claimLeadInternal(leadId);
        } catch (RI_ServiceException e) {
            AuraHandledException ahe = new AuraHandledException(e.getMessage());
            ahe.setMessage(e.getMessage());
            throw ahe;
        } catch (Exception e) {
            AuraHandledException ahe = new AuraHandledException('Error claiming lead: ' + e.getMessage());
            ahe.setMessage('Error claiming lead: ' + e.getMessage());
            throw ahe;
        }
    }

    /**
     * @description REST-safe internal method for claiming a Lead_Bank__c record
     */
    public static Map<String, Object> claimLeadInternal(Id leadId) {
        validateInput(leadId);
        Id currentUserId = UserInfo.getUserId();
        Lead_Bank__c leadBankRecord = retrieveLeadBankRecord(leadId);
        validateLeadAssignment(leadBankRecord, currentUserId);
        validateLeadBankPermissions();

        updateLeadBankRecord(leadBankRecord, currentUserId);

        return new Map<String, Object>{
            'success' => true,
            'message' => 'Lead claimed successfully',
            'leadId' => leadBankRecord.Id
        };
    }

    /**
     * @description Helper method to throw RI_ServiceException (REST-safe)
     * @param message The error message
     */
    private static void throwError(String message) {
        throw new RI_ServiceException(message);
    }

    /**
     * @description Validates that leadId is not null
     * @param leadId The Lead_Bank__c record ID to validate
     */
    private static void validateInput(Id leadId) {
        if (leadId == null) {
            throwError('Lead ID is required.');
        }
    }

    /**
     * @description Retrieves the Lead_Bank__c record with related Policy information
     * @param leadId The Lead_Bank__c record ID
     * @return Lead_Bank__c record
     */
    private static Lead_Bank__c retrieveLeadBankRecord(Id leadId) {
        // CRUD check before SOQL query
        if (!Schema.sObjectType.Lead_Bank__c.isAccessible()) {
            throwError('You do not have permission to access Lead Bank records.');
        }

        List<Lead_Bank__c> leadBankRecords = [
            SELECT Id, Lead_Assigned_To__c, Policy__c
            FROM Lead_Bank__c
            WHERE Id = :leadId
        ];

        if (leadBankRecords == null || leadBankRecords.isEmpty()) {
            throwError('Lead Bank record not found with ID: ' + leadId);
        }

        return leadBankRecords[0];
    }

    /**
     * @description Validates that the lead is assigned to the current user
     * @param leadBankRecord The Lead_Bank__c record
     * @param currentUserId The current user ID
     */
    private static void validateLeadAssignment(Lead_Bank__c leadBankRecord, Id currentUserId) {
        if (leadBankRecord.Lead_Assigned_To__c != currentUserId) {
            throwError('You don\'t have permission to claim this lead');
        }
    }

    /**
     * @description Validates field-level security permissions for Lead_Bank__c fields
     */
    private static void validateLeadBankPermissions() {
        // CRUD check before DML operation
        if (!Schema.sObjectType.Lead_Bank__c.isUpdateable()) {
            throwError('You do not have permission to update Lead Bank records.');
        }

        // Check FLS for all required fields
        if (
            !Schema.sObjectType.Lead_Bank__c.fields.Lead_Assigned_To__c.isUpdateable() ||
            !Schema.sObjectType.Lead_Bank__c.fields.OwnerId.isUpdateable() ||
            !Schema.sObjectType.Lead_Bank__c.fields.Lead_Status__c.isUpdateable()
        ) {
            throwError('You do not have field-level permissions to update this record.');
        }
    }

    /**
     * @description Updates the Lead_Bank__c record with claim information
     *  Also updates the related Policy's ownership and related fields from the user's Employee Account if Policy exists
     * @param leadBankRecord The Lead_Bank__c record to update
     * @param currentUserId The current user ID
     */
    private static void updateLeadBankRecord(Lead_Bank__c leadBankRecord, Id currentUserId) {
        leadBankRecord.Lead_Assigned_To__c = currentUserId;
        leadBankRecord.OwnerId = currentUserId;
        leadBankRecord.Lead_Status__c = 'Claimed';
        update leadBankRecord;
        // Update Policy's ownership and related fields from the user's Employee Account if Policy exists
        if (leadBankRecord.Policy__c != null) {
            RI_LeadBankPolicyOwnershipService.updatePolicyOwnershipFromEmployeeAccount(
                leadBankRecord.Policy__c,
                currentUserId
            );
        }
    }
}
