@SuppressWarnings('PMD.CognitiveComplexity')
/**
 * Handler class for Account object
 */ 
public with sharing class RI_Account {

    List<Account> newAccountList;
    Map<Id, Account> oldAccountMap;
    
    public static Boolean addressVerified = false;
    
    public RI_Account(List<Account> newAccountList, Map<Id, Account> oldAccountMap){
        this.newAccountList = newAccountList;
        this.oldAccountMap = oldAccountMap;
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
        for(Account account : newAccountList){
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
        for(Account account : newAccountList){
            if(account.ShippingStreet != oldAccountMap.get(account.Id).ShippingStreet &&
              account.ShippingCity != oldAccountMap.get(account.Id).ShippingCity &&
              account.ShippingStateCode != oldAccountMap.get(account.Id).ShippingStateCode &&
              account.ShippingPostalCode != oldAccountMap.get(account.Id).ShippingPostalCode){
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
        Map<Id, Set<Id>> retailAgencyMemberAgencyMap = new Map<Id, Set<Id>>();
        Map<Id, Id> hiveAgencyMemberAgencyMap = new Map<Id, Id>();
        Map<Id, Id> subProducerToProducerUserMap = new Map<Id, Id>();
        Map<Id, Id> platformAgencyMemberAgencyMap = new Map<Id, Id>();
        
        List<AccountShare> accountShareList = new List<AccountShare>();
        
        for(Account account : newAccountList){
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
                       //Assuming that a same user can belong to two different Agencies
                       if (retailAgencyMemberAgencyMap.containsKey(agencyMember.User__c)){
                        retailAgencyMemberAgencyMap.get(agencyMember.User__c).add(agencyMember.Agency__c);
                       } else {
                        retailAgencyMemberAgencyMap.put(agencyMember.User__c, new Set<Id>{agencyMember.Agency__c});
                       }
                }
                else if(agencyMember.Agency__r.Agency_Status__c == RI_Agency_Member.AGENCY_MEMBER_STATUS_ACTIVE 
                   && agencyMember.Agency__r.Agency_Type__c == RI_Agency_Member.AGENCY_MEMBER_TYPE_PLATFORM){
                       if( agencyMember.Agency_Member_Role__c == RI_Agency_Member.AGENCY_MEMBER_ROLE_SUB_PRODUCER){
                       //Assuming a sub producer cannot have multiple primary producers
                       subProducerToProducerUserMap.put(agencyMember.User__c, agencyMember.Primary_Producer__c);
                        }
                        platformAgencyMemberAgencyMap.put(agencyMember.User__c, agencyMember.Agency__c);
                    }
                else if(agencyMember.Agency__r.Agency_Status__c == RI_Agency_Member.AGENCY_MEMBER_STATUS_ACTIVE 
                && agencyMember.Agency__r.Agency_Type__c == RI_Agency_Member.AGENCY_MEMBER_TYPE_HIVE){
                    if( agencyMember.Agency_Member_Role__c == RI_Agency_Member.AGENCY_MEMBER_ROLE_SUB_PRODUCER){
                     subProducerToProducerUserMap.put(agencyMember.User__c, agencyMember.Primary_Producer__c);
                    } 
                    //create map of agencyMember and agency
                    hiveAgencyMemberAgencyMap.put(agencyMember.User__c, agencyMember.Agency__c);
             }
            }
            
            if(retailAgencyMemberAgencyMap.size() > 0){
                accountShareList.addAll(getRetailAccountShareList(newAccountList, retailAgencyMemberAgencyMap));
            }

            if(hiveAgencyMemberAgencyMap.size() > 0){
                accountShareList.addAll(getHiveManagerAccountShareList(newAccountList, hiveAgencyMemberAgencyMap));
            }
            
            if(subProducerToProducerUserMap.size() > 0){
                accountShareList.addAll(getProducerSubProducerShareList(newAccountList, subProducerToProducerUserMap));
            }

            if(platformAgencyMemberAgencyMap.size() > 0){
                accountShareList.addAll(getPlatformAccountShareList(newAccountList, platformAgencyMemberAgencyMap));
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
    private List<AccountShare> getRetailAccountShareList(List<Account> accountList, Map<Id, Set<Id>> retailAgencyMemberAgencyMap){
        List<AccountShare> accountShareList = new List<AccountShare>();
        Set<Id> allAgenciesSet = new Set<Id>();

        for (Set<Id> agency: retailAgencyMemberAgencyMap.values()) {
            allAgenciesSet.addAll(agency);
        }
        
        Map<Id, Agency__c> agencyMap = new Map<Id, Agency__c>([
            SELECT Id, (
                SELECT Id, User__c, Agency_Member_Role__c FROM Agency_Members__r
            )
            FROM Agency__c
            WHERE Id IN : allAgenciesSet
        ]);
        
        for(Account account : accountList){
            Id accountId = account.Id;
            Set<Id> agencyIds = retailAgencyMemberAgencyMap.get(account.OwnerId);
            
            for (Id agencyId : agencyIds){
                if(agencyMap.containsKey(agencyId)){
                    List<Agency_Member__c> siblingAgencyMembers = agencyMap.get(agencyId).Agency_Members__r;
                    for(Agency_Member__c agencyMember : siblingAgencyMembers){
                        if(account.OwnerId != agencyMember.User__c){
                            if(agencyMember.Agency_Member_Role__c != RI_Agency_Member.AGENCY_MEMBER_ROLE_SUB_PRODUCER){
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
            }                           
        }
        return accountShareList;
    }
    
    /**
     * Method to return Account Share Object
     * based on Producer SubProducer hierarchy
     */
    private List<AccountShare> getProducerSubProducerShareList(List<Account> accountList, Map<Id, Id> subProducerToProducerUserMap){
        List<AccountShare> accountShareList = new List<AccountShare>();
        
        for(Account account : accountList){
            if(subProducerToProducerUserMap.containsKey(account.OwnerId)){
                accountShareList.add(new AccountShare(
                    AccountId = account.Id,
                    AccountAccessLevel = 'Edit',
                    OpportunityAccessLevel = 'Edit',
                    RowCause = 'Manual',
                    UserOrGroupId = subProducerToProducerUserMap.get(account.OwnerId)
                ));
            }
        }
        
        return accountShareList;
    }

    /**
     * Method to return Account Share Object
     * for Hive Agency
     */
    private List<AccountShare> getHiveManagerAccountShareList(List<Account> accountList, Map<Id, Id> hiveAgencyMemberAgencyMap){
        List<AccountShare> accountShareList = new List<AccountShare>();
        
        Map<Id, Agency__c> agencyMap = new Map<Id, Agency__c>([
            SELECT Id, (
                SELECT Id, User__c FROM Agency_Members__r where Agency_Member_Role__c IN : RI_Agency_Member.MANAGER_ROLES
            )
            FROM Agency__c
            WHERE Id IN : hiveAgencyMemberAgencyMap.values()
        ]);
        
        for(Account account : accountList){
            Id accountId = account.Id;
            Id agencyId = hiveAgencyMemberAgencyMap.get(account.OwnerId);
            
            if(agencyMap.containsKey(agencyId)){
                List<Agency_Member__c> hiverManagers = agencyMap.get(agencyId).Agency_Members__r;
                for(Agency_Member__c agencyMember : hiverManagers){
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
    private List<AccountShare> getPlatformAccountShareList(List<Account> accountList, Map<Id, Id> platformAgencyMemberAgencyMap){
        List<AccountShare> accountShareList = new List<AccountShare>();
        
        Map<Id, Agency__c> agencyMap = new Map<Id, Agency__c>([
            SELECT Id, (
                SELECT Id, User__c FROM Agency_Members__r where Agency_Member_Role__c IN : RI_Agency_Member.MANAGER_ROLES
            )
            FROM Agency__c
            WHERE Id IN : platformAgencyMemberAgencyMap.values()
        ]);
        
        for(Account account : accountList){
            Id accountId = account.Id;
            Id agencyId = platformAgencyMemberAgencyMap.get(account.OwnerId);
            
            if(agencyMap.containsKey(agencyId)){
                List<Agency_Member__c> platformManagers = agencyMap.get(agencyId).Agency_Members__r;
                for(Agency_Member__c agencyMember : platformManagers){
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
     * Without Sharing is used because we are trying to give access
     * of records to the User who doesn't have the access
     */
    private without sharing class RI_WO_Account{
        private void insertAccountShareObjects(List<AccountShare> accountShareList){
            List<Database.SaveResult> result = Database.insert(accountShareList, false);
        }
    }
}