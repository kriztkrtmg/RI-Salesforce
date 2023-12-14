@SuppressWarnings('PMD.CognitiveComplexity')
/**
 * Handler class for Account object
 */ 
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
            shareAccountWithAgencyMembers();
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
    
    /**
     * Method to share Account records with Agency Members
     * when the Account record is inserted
     */
    private void shareAccountWithAgencyMembers(){
        
        Map<Id, Id> accountOwnerAccountIdMap = new Map<Id, Id>();
        Map<Id, Id> retailAgencyMemberAgencyMap = new Map<Id, Id>();
        Map<Id, Id> producerSubProducerMap = new Map<Id, Id>();
        
        List<AccountShare> accountShareList = new List<AccountShare>();
        
        for(Account account : newList){
            accountOwnerAccountIdMap.put(account.OwnerId, account.Id);
        }
        
        List<Agency_Member__c> agencyMemberList = [SELECT Id, 
                                                   User__c,
                                                   Agency__c,
                                                   Agency__r.Agency_Status__c,
                                                   Agency__r.Agency_Type__c,
                                                   Primary_Producer__c,
                                                   Agency_Member_Role__c
                                                   FROM Agency_Member__c WHERE User__c IN : accountOwnerAccountIdMap.keySet()];
        
        if(agencyMemberList.size() > 0){
            for(Agency_Member__c agencyMember : agencyMemberList){
                if(agencyMember.Agency__r.Agency_Status__c == RI_Agency_Member.AGENCY_MEMBER_STATUS_ACTIVE 
                   && agencyMember.Agency__r.Agency_Type__c == RI_Agency_Member.AGENCY_MEMBER_TYPE_RETAIL){
                       //Assuming that a same user cannot belong to two different Agencies
                       retailAgencyMemberAgencyMap.put(agencyMember.User__c, agencyMember.Agency__c);
                }
                else if(agencyMember.Agency__r.Agency_Status__c == RI_Agency_Member.AGENCY_MEMBER_STATUS_ACTIVE 
                   && agencyMember.Agency__r.Agency_Type__c == RI_Agency_Member.AGENCY_MEMBER_TYPE_PLATFORM
                       && agencyMember.Agency_Member_Role__c == RI_Agency_Member.AGENCY_MEMBER_ROLE_SUB_PRODUCER){
                       //Assuming a sub producer cannot have multiple primary producers
                       producerSubProducerMap.put(agencyMember.User__c, agencyMember.Primary_Producer__c);
                }
            }
            
            if(retailAgencyMemberAgencyMap.size() > 0){
                accountShareList.addAll(getRetailAccountShareList(newList, retailAgencyMemberAgencyMap));
            }
            
            if(producerSubProducerMap.size() > 0){
                accountShareList.addAll(getPlatformAccountShareList(newList, producerSubProducerMap));
            }
            
            if(accountShareList.size() > 0){
                new RI_WO_Account().insertAccountShareObjects(accountShareList);
            }
        }
    }
    
    /**
     * Method to return Account Share Object
     * for Retail Agency
     */
    private List<AccountShare> getRetailAccountShareList(List<Account> accountList, Map<Id, Id> retailAgencyMemberAgencyMap){
        List<AccountShare> accountShareList = new List<AccountShare>();
        
        Map<Id, Agency__c> agencyMap = new Map<Id, Agency__c>([
            SELECT Id, (
                SELECT Id, User__c FROM Agency_Members__r
            )
            FROM Agency__c
            WHERE Id IN : retailAgencyMemberAgencyMap.values()
        ]);
        
        for(Account account : newList){
            Id accountId = account.Id;
            Id agencyId = retailAgencyMemberAgencyMap.get(account.OwnerId);
            
            if(agencyMap.containsKey(agencyId)){
                List<Agency_Member__c> siblingAgencyMembers = agencyMap.get(agencyId).Agency_Members__r;
                for(Agency_Member__c agencyMember : siblingAgencyMembers){
                    if(account.OwnerId != agencyMember.User__c){
                        accountShareList.add(new AccountShare(
                            AccountId = account.Id,
                            AccountAccessLevel = 'Edit',
                            OpportunityAccessLevel = 'Edit',
                            RowCause = 'Manual',
                            UserOrGroupId = agencyMember.User__c
                        ));
                    }
                }
            }
        }
        return accountShareList;
    }
    
    /**
     * Method to return Account Share Object
     * for Platform Agency
     */
    private List<AccountShare> getPlatformAccountShareList(List<Account> accountList, Map<Id, Id> producerSubProducerMap){
        List<AccountShare> accountShareList = new List<AccountShare>();
        
        for(Account account : accountList){
            if(producerSubProducerMap.containsKey(account.OwnerId)){
                accountShareList.add(new AccountShare(
                    AccountId = account.Id,
                    AccountAccessLevel = 'Edit',
                    OpportunityAccessLevel = 'Edit',
                    RowCause = 'Manual',
                    UserOrGroupId = producerSubProducerMap.get(account.OwnerId)
                ));
            }
        }
        
        return accountShareList;
    }
    
    /**
     * Without Sharing is used because we are trying to give access
     * of records to the User who doesn't have the access
     */
    private without sharing class RI_WO_Account{
        private void insertAccountShareObjects(List<AccountShare> accountShareList){
            List<Database.SaveResult> result = Database.insert(accountShareList, false);
        }
    }
}