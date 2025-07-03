/**
 * @description Helper class for partner bank query service
 */
public without sharing class RI_PartnerBankQueryServiceHelper {
    /**
     * @description Get the count of claimed partners
     * @param userId User ID
     * @return Integer Count of claimed partners
     */
    @AuraEnabled
    public static Integer getClaimedPartnersCount(String userId) {
        if (!Schema.sObjectType.Partner__c.isAccessible()) {
            return 0;
        }
        try {
            return [
                SELECT COUNT()
                FROM Partner__c
                WHERE
                    OwnerId = :userId
                    AND Claim_Status__c = 'Claimed'
                    AND Partner_Bank__c = TRUE
                    AND Stage__c != 'Dropped'
            ];
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching claimed partners count: ' + e.getMessage());
        }
    }

    /**
     * @description Get the user profile name
     * @return String User profile name
     */
    @AuraEnabled
    public static String getUserProfileName() {
        return [SELECT Name FROM Profile WHERE Id = :UserInfo.getProfileId()].Name;
    }

    /**
     * @description Get partner claimable limit for a user
     * @param userId User ID
     * @return Integer Partner claimable limit
     */
    @AuraEnabled
    public static Integer getPartnerClaimableLimit(String userId) {
        if (!Schema.sObjectType.Account.isAccessible()) {
            return 0;
        }
        try {
            return (Integer) [
                SELECT Partner_Claimable_Limit__c
                FROM Account
                WHERE
                    VRNA__Producers_User_Record__c = :userId
                    AND RecordType.DeveloperName = 'Employee'
                    AND VRNA__Active_Employee__c = TRUE
                LIMIT 1
            ][0]
            .Partner_Claimable_Limit__c;
        } catch (Exception e) {
            return 0;
        }
    }
}
