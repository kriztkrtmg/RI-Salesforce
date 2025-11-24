/**
 * @description       : Controller for claiming Lead records
 * @author            : Auto-generated
 * @group             : Lead Management
 */
@SuppressWarnings('PMD.ApexCRUDViolation')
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
            // Validate input
            if (leadId == null) {
                throw new AuraHandledException('Lead ID is required.');
            }

            Id currentUserId = UserInfo.getUserId();

            // Get Lead_Bank__c record with related Policy information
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

            Lead_Bank__c leadBankRecord = leadBankRecords[0];

            // Verify the lead is assigned to the current user
            if (leadBankRecord.Lead_Assigned_To__c != currentUserId) {
                throw new AuraHandledException('You don\'t have permission to claim this lead');
            }

            // Field-level security checks (object-level CRUD is bypassed by without sharing)
            if (!Schema.sObjectType.Lead_Bank__c.fields.Lead_Assigned_To__c.isUpdateable()) {
                throw new AuraHandledException('You do not have permission to update Lead Assigned To field.');
            }

            if (!Schema.sObjectType.Lead_Bank__c.fields.OwnerId.isUpdateable()) {
                throw new AuraHandledException('You do not have permission to update Owner field.');
            }

            if (!Schema.sObjectType.Lead_Bank__c.fields.Lead_Status__c.isUpdateable()) {
                throw new AuraHandledException('You do not have permission to update Lead Status field.');
            }

            // Check if Policy exists and update Policy Owner
            if (leadBankRecord.Policy__c != null) {
                // CRUD check for Policy
                if (!Schema.sObjectType.VRNA__Policy__c.isUpdateable()) {
                    throw new AuraHandledException('You do not have permission to update Policy records.');
                }

                // Field-level security check for Policy OwnerId
                if (!Schema.sObjectType.VRNA__Policy__c.fields.OwnerId.isUpdateable()) {
                    throw new AuraHandledException('You do not have permission to update Policy Owner field.');
                }

                // Update Policy Owner
                VRNA__Policy__c policy = new VRNA__Policy__c(
                    Id = leadBankRecord.Policy__c,
                    OwnerId = currentUserId
                );
                update policy;
            }

            // Claim the lead by updating Lead_Assigned_To__c, OwnerId, and Lead_Status__c
            leadBankRecord.Lead_Assigned_To__c = currentUserId;
            leadBankRecord.OwnerId = currentUserId;
            leadBankRecord.Lead_Status__c = 'Claimed';
            
            update leadBankRecord;

            // Notification and email are handled by flow
            result.put('success', true);
            result.put('message', 'Lead claimed successfully');
            result.put('leadId', leadBankRecord.Id);

            return result;
        } catch (AuraHandledException e) {
            // Re-throw AuraHandledException as-is
            throw e;
        } catch (Exception e) {
            throw new AuraHandledException('Error claiming lead: ' + e.getMessage());
        }
    }
}
