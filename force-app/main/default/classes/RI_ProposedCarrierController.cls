public with sharing class RI_ProposedCarrierController {
    
    @AuraEnabled(cacheable=true)
    public static Map<Id, String> getCarrierNames(List<Id> accountIds) {
        Map<Id, String> carrierNames = new Map<Id, String>();
        
        if (!accountIds.isEmpty()) {
            for (Account account : [SELECT Id, Name FROM Account WHERE Id IN :accountIds]) {
                carrierNames.put(account.Id, account.Name);
            }
        }
        return carrierNames;
    }
}