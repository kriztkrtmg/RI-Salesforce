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
        Map<String, Object> result = new Map<String, Object>();
        
        try {
            validateInput(leadId);
            Id currentUserId = UserInfo.getUserId();
            Lead_Bank__c leadBankRecord = retrieveLeadBankRecord(leadId);
            validateLeadAssignment(leadBankRecord, currentUserId);
            validateLeadBankPermissions();
            
            updatePolicyOwnerIfExists(leadBankRecord, currentUserId);
            updateLeadBankRecord(leadBankRecord, currentUserId);

            result.put('success', true);
            result.put('message', 'Lead claimed successfully');
            result.put('leadId', leadBankRecord.Id);

            return result;
        } catch (AuraHandledException e) {
            throw e;
        } catch (Exception e) {
            throw new AuraHandledException('Error claiming lead: ' + e.getMessage());
        }
    }

    /**
     * @description Validates that leadId is not null
     * @param leadId The Lead_Bank__c record ID to validate
     */
    private static void validateInput(Id leadId) {
        if (leadId == null) {
            throw new AuraHandledException('Lead ID is required.');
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
            throw new AuraHandledException('You do not have permission to access Lead Bank records.');
        }

        List<Lead_Bank__c> leadBankRecords = [
            SELECT Id, Name, OwnerId, Lead_Assigned_To__c, Lead_Status__c,
                Policy__c, Policy__r.Name, Policy__r.OwnerId, Policy__r.VRNA__Policy_Type__c,
                Policy__r.VRNA__Policy_Issuing_State_picklist__c,
                Policy_Type__c, Target_Premium__c, Risk_State__c
            FROM Lead_Bank__c
            WHERE Id = :leadId
            LIMIT 1
        ];

        if (leadBankRecords.isEmpty()) {
            throw new AuraHandledException('Lead Bank record not found with ID: ' + leadId);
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
            throw new AuraHandledException('You don\'t have permission to claim this lead');
        }
    }

    /**
     * @description Validates field-level security permissions for Lead_Bank__c fields
     */
    private static void validateLeadBankPermissions() {
        // CRUD check before DML operation
        if (!Schema.sObjectType.Lead_Bank__c.isUpdateable()) {
            throw new AuraHandledException('You do not have permission to update Lead Bank records.');
        }

        if (!Schema.sObjectType.Lead_Bank__c.fields.Lead_Assigned_To__c.isUpdateable()) {
            throw new AuraHandledException('You do not have permission to update Lead Assigned To field.');
        }

        if (!Schema.sObjectType.Lead_Bank__c.fields.OwnerId.isUpdateable()) {
            throw new AuraHandledException('You do not have permission to update Owner field.');
        }

        if (!Schema.sObjectType.Lead_Bank__c.fields.Lead_Status__c.isUpdateable()) {
            throw new AuraHandledException('You do not have permission to update Lead Status field.');
        }
    }

    /**
     * @description Updates the Policy Owner if a Policy exists
     * @param leadBankRecord The Lead_Bank__c record
     * @param currentUserId The current user ID
     */
    private static void updatePolicyOwnerIfExists(Lead_Bank__c leadBankRecord, Id currentUserId) {
        if (leadBankRecord.Policy__c == null) {
            return;
        }

        if (!Schema.sObjectType.VRNA__Policy__c.isUpdateable()) {
            throw new AuraHandledException('You do not have permission to update Policy records.');
        }

        if (!Schema.sObjectType.VRNA__Policy__c.fields.OwnerId.isUpdateable()) {
            throw new AuraHandledException('You do not have permission to update Policy Owner field.');
        }

        VRNA__Policy__c policy = new VRNA__Policy__c(
            Id = leadBankRecord.Policy__c,
            OwnerId = currentUserId
        );
        update policy;
    }

    /**
     * @description Updates the Lead_Bank__c record with claim information
     * @param leadBankRecord The Lead_Bank__c record to update
     * @param currentUserId The current user ID
     */
    private static void updateLeadBankRecord(Lead_Bank__c leadBankRecord, Id currentUserId) {
        leadBankRecord.Lead_Assigned_To__c = currentUserId;
        leadBankRecord.OwnerId = currentUserId;
        leadBankRecord.Lead_Status__c = 'Claimed';
        update leadBankRecord;
    }
}