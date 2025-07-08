/**
 * @description Helper class to claim partners with System Administrator privileges
 */
public without sharing class RI_PartnerClaimHelper {
    /**
     * @description Claim partners with System Administrator privileges
     * @param partnerIds List of partner IDs
     * @param userId Actual user ID (not admin) to assign as owner
     */
    public static void claimPartnersAsAdmin(List<String> partnerIds, String userId) {
        if (!Schema.sObjectType.Partner__c.isUpdateable()) {
            return;
        }

        try {
            // This query runs with elevated privileges, bypassing sharing rules
            List<Partner__c> partnersToUpdate = [
                SELECT Id, Claim_Status__c, OwnerId, Last_Claimed_Date__c
                FROM Partner__c
                WHERE Id IN :partnerIds
            ];

            for (Partner__c partner : partnersToUpdate) {
                partner.Claim_Status__c = 'Claimed';
                partner.OwnerId = userId; // Use actual user ID, not admin ID
                partner.Last_Claimed_Date__c = System.today();
            }

            // This update runs with elevated privileges
            update partnersToUpdate;
        } catch (Exception e) {
            throw new AuraHandledException('Error claiming partners: ' + e.getMessage());
        }
    }
}
