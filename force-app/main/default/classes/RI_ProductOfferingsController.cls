/**
 * @description       : Controller for Product Offerings
 * @author            : Arijeet
 * @last modified on  : 09-10-2024
**/
public with sharing class RI_ProductOfferingsController {
    
    @AuraEnabled(cacheable=true)
    public static List<Product_Offering__c> getProductOfferings(String recordId) {
        return [SELECT Id, Name, Policy_Type__c, Interested__c, CreatedDate, Is_it_currently_Insured__c, Current_Expiration__c, Current_Premium__c, Current_Carrier__c, Opportunity_Source__c, Remarks__c, Follow_Up_Date__c, Master_Policy__c, Info_unavailable_needs_instant_quote__c, Cross_Sell_Policy__c,
				Master_Policy__r.Name,Cross_Sell_Policy__r.Name
                FROM Product_Offering__c 
                WHERE Master_Account__c = :recordId 
				OR Master_Policy__c = :recordId  
                ORDER BY Interested__c, CreatedDate DESC];
    }
    
    @AuraEnabled
    public static Product_Offering__c upsertProductOffering(Product_Offering__c offering) {
        try {
            upsert offering;
            return offering;
        } catch (Exception e ) {
            throw new AuraHandledException('Error creating Product Offering: ' + e.getMessage());
        }
    }
    
    @AuraEnabled
    public static void deleteProductOffering(Id offeringId) {
        try {
            delete new Product_Offering__c(Id = offeringId);
        } catch (Exception e) {
            throw new AuraHandledException('Error deleting Product Offering: ' + e.getMessage());
        }
    }

	@AuraEnabled(cacheable=true)
    public static List<VRNA__Policy__c> getPoliciesForAccount(Id recordId) {
        return [SELECT Id, Name , VRNA__Account__c
                FROM VRNA__Policy__c 
                WHERE VRNA__Account__c = :recordId
                OR ID = :recordId
                ORDER BY Name];
    }
}