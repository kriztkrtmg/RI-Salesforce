public with sharing class RI_Account {

    List<Account> newList;
    Map<Id, Account> oldMap;
    
    public static Boolean addressVerified = false;
    
    public RI_Account(List<Account> newList, Map<Id, Account> oldMap){
        this.newList = newList;
        this.oldMap = oldMap;
    }
    
    public void execute(){
        if(Trigger.isAfter && Trigger.isInsert){
            populateCountyFieldInAccountOnInsert();
        }
        if(Trigger.isAfter && Trigger.isUpdate){
            populateCountyFieldInAccountOnAddressUpdate();
        } 
    }
    
    /**
     * Populates County field in Account object by
     * making API call to Google
     */
    private void populateCountyFieldInAccountOnInsert(){
        Set<Id> accountIds = new Set<Id>();
        for(Account account : newList){
            if(String.isNotBlank(account.ShippingStreet) &&
              String.isNotBlank(account.ShippingCity) &&
              String.isNotBlank(account.ShippingStateCode) &&
               String.isNotBlank(account.ShippingPostalCode)){
                   accountIds.add(account.Id);
               }
        }
        if(accountIds.size() > 0){
        	RI_AddressVerificationService.processAddressVerifications('Account', accountIds);    
        }
    }
    
    /**
     * Populates County field in Account object by
     * making API call to Google
     */
    private void populateCountyFieldInAccountOnAddressUpdate(){
        if(addressVerified){
            return;
        }
        Set<Id> accountIds = new Set<Id>();
        for(Account account : newList){
            if(account.ShippingStreet != oldMap.get(account.Id).ShippingStreet &&
              account.ShippingCity != oldMap.get(account.Id).ShippingCity &&
              account.ShippingStateCode != oldMap.get(account.Id).ShippingStateCode &&
              account.ShippingPostalCode != oldMap.get(account.Id).ShippingPostalCode){
                   accountIds.add(account.Id);
               }
        }
        if(accountIds.size() > 0){
        	RI_AddressVerificationService.processAddressVerifications('Account', accountIds);    
        }
    }
}