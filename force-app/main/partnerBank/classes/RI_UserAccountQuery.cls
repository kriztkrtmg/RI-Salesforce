/**
 * @description       : Service class for user account query operations
 * @author            : Sushant Babu Luitel
 * @group             :
 * @last modified on  : 06-30-2025
 * @last modified by  : Sushant Babu Luitel
 **/
public with sharing class RI_UserAccountQuery {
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
