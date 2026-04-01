/**
 * @description       : Controller for Product Offerings
 * @author            : Arijeet
 * @last modified on  : 09-10-2024
 **/
@SuppressWarnings('PMD.ApexCRUDViolation')
public with sharing class RI_ProductOfferingsController {
    /**
     * @description Retrieves Product Offerings for a given Account or Policy record
     * @param recordId The Account or Policy record ID
     * @return List of Product_Offering__c records
     */
    @AuraEnabled(cacheable=true)
    public static List<Product_Offering__c> getProductOfferings(String recordId) {
        return [
            SELECT
                Id,
                Name,
                Policy_Type__c,
                Interested__c,
                CreatedDate,
                Is_it_currently_Insured__c,
                Current_Expiration__c,
                Current_Premium__c,
                Current_Carrier__c,
                Opportunity_Source__c,
                Remarks__c,
                Follow_Up_Date__c,
                Master_Policy__c,
                Info_unavailable_needs_instant_quote__c,
                Cross_Sell_Policy__c,
                Master_Policy__r.Name,
                Cross_Sell_Policy__r.Name
            FROM Product_Offering__c
            WHERE Master_Account__c = :recordId OR Master_Policy__c = :recordId
            ORDER BY Interested__c, CreatedDate DESC
        ];
    }

    /**
     * @description Creates or updates a Product Offering record
     * @param offering The Product_Offering__c record to upsert
     * @return The upserted Product_Offering__c record
     * @throws AuraHandledException if the upsert operation fails
     */
    @AuraEnabled
    public static Product_Offering__c upsertProductOffering(Product_Offering__c offering) {
        try {
            upsert offering;
            return offering;
        } catch (Exception e) {
            throw new AuraHandledException('Error creating Product Offering: ' + e.getMessage());
        }
    }

    /**
     * @description Deletes a Product Offering record
     * @param offeringId The ID of the Product_Offering__c record to delete
     * @throws AuraHandledException if the delete operation fails
     */
    @AuraEnabled
    public static void deleteProductOffering(Id offeringId) {
        try {
            delete new Product_Offering__c(Id = offeringId);
        } catch (Exception e) {
            throw new AuraHandledException('Error deleting Product Offering: ' + e.getMessage());
        }
    }

    /**
     * @description Retrieves Policies for a given Account or Policy record
     * @param recordId The Account or Policy record ID
     * @return List of VRNA__Policy__c records with Department and RecordType information
     */
    @AuraEnabled(cacheable=true)
    public static List<VRNA__Policy__c> getPoliciesForAccount(Id recordId) {
        return [
            SELECT Id, Name, VRNA__Account__c, VRNA__Department__c, RecordType.Name
            FROM VRNA__Policy__c
            WHERE VRNA__Account__c = :recordId OR ID = :recordId
            ORDER BY Name
        ];
    }
}
