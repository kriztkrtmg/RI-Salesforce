/**
 * @description       :
 * @author            : Sankalpa KC
 * @group             :
 * @last modified on  : 09-23-2025
 * @last modified by  : Sankalpa KC
 **/
public with sharing class RI_CarrierLookupController {
    /**
     * @description Look up carrier Account by name using LIKE query
     * @param carrierName The name of the carrier to search for
     * @return The first matching Account ID, or null if not found
     */
    @AuraEnabled
    public static String lookupCarrierAccount(String carrierName) {
        try {
            if (String.isBlank(carrierName) || !Schema.sObjectType.Account.isAccessible()) {
                return null;
            }

            // Use first 10 characters for more flexible matching
            String searchTerm = carrierName.length() > 10 ? carrierName.substring(0, 10) : carrierName;
            // Query for Account with matching name (using LIKE for partial matches)
            List<Account> accounts = [
                SELECT Id, Name
                FROM Account
                WHERE
                    Name LIKE :('%' + searchTerm + '%')
                    AND RecordType.DeveloperName = 'Carrier_Broker_Billing_Company'
                LIMIT 1
            ];

            if (!accounts.isEmpty()) {
                return accounts[0].Id;
            }

            return null;
        } catch (Exception e) {
            Logger.info('Error in lookupCarrierAccount: ' + e.getMessage());
            Logger.saveLog();
            return null;
        }
    }
}
