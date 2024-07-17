@SuppressWarnings('PMD.CognitiveComplexity')
/**
 * Handler class for Policy object
 */
public with sharing class RI_Policy {

    List<VRNA__Policy__c> newPolicyList;
    Map<Id, VRNA__Policy__c> oldPolicyMap;
    
    public RI_Policy(List<VRNA__Policy__c> newPolicyList, Map<Id, VRNA__Policy__c> oldPolicyMap){
        this.newPolicyList = newPolicyList;
        this.oldPolicyMap = oldPolicyMap;
    }
    
    public void execute(){
        if(Trigger.isAfter){
            if(Trigger.isInsert){
                sharePolicyWithAgencyMembers();
                sharePolicyRecordWithAccountOwner();
            }
        }
        if(Trigger.isBefore) {
            if(Trigger.isUpdate){
                updatePolicyStatus();
                RI_Policy_CCV.handleCCVPolicy(newPolicyList, oldPolicyMap);
            }
            if(Trigger.isUpdate || Trigger.isInsert){
                RI_Policy_UpdateDuplicateIdentifier.handleDuplicateIdentifier(newPolicyList);
            }
        }
    }
    
    /**
     * Method to share Policy records with Agency Members
     * when the Policy record is inserted
     */
    private void sharePolicyWithAgencyMembers(){
        
        Map<Id, Id> policyOwnerAndPolicyIdMap = new Map<Id, Id>();
        Map<Id, Set<Id>> retailAgencyMemberAgencyMap = new Map<Id, Set<Id>>();
        Map<Id, Id> hiveAgencyMemberAgencyMap = new Map<Id, Id>();
        Map<Id, Id> subProducerToProducerUserMap = new Map<Id, Id>();
        Map<Id, Id> platformAgencyMemberAgencyMap = new Map<Id, Id>();

        List<VRNA__Policy__Share> policyShareList = new List<VRNA__Policy__Share>();
        
        for(VRNA__Policy__c policy : newPolicyList){
            policyOwnerAndPolicyIdMap.put(policy.OwnerId, policy.Id);
        }
        
        List<Agency_Member__c> agencyMemberList = [SELECT Id, 
                                                   User__c,
                                                   Agency__c,
                                                   Agency__r.Agency_Status__c,
                                                   Agency__r.Agency_Type__c,
                                                   Primary_Producer__c,
                                                   Agency_Member_Role__c
                                                   FROM Agency_Member__c WHERE User__c IN : policyOwnerAndPolicyIdMap.keySet()];
        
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
                policyShareList.addAll(getRetailPolicyShareList(newPolicyList, retailAgencyMemberAgencyMap));
            }
            
            if(hiveAgencyMemberAgencyMap.size() > 0){
                policyShareList.addAll(getHiveManagerPolicyShareList(newPolicyList, hiveAgencyMemberAgencyMap));
            }
            
            if(subProducerToProducerUserMap.size() > 0){
                policyShareList.addAll(getProducerSubProducerPolicyShareList(newPolicyList, subProducerToProducerUserMap));
            }

            if(platformAgencyMemberAgencyMap.size() > 0){
                policyShareList.addAll(getPlatformPolicyShareList(newPolicyList, platformAgencyMemberAgencyMap));
            }
            
            if(policyShareList.size() > 0){
                new RI_WO_Policy().insertPolicyShareObjects(policyShareList);
            }
        }
    }
    
    /**
     * Method to share the Policy record that
     * was inserted with Account Owner if the
     * Account Owner is different that Policy Owner
     */
    private void sharePolicyRecordWithAccountOwner(){
        
        Set<Id> accountIds = new Set<Id>();
        for(VRNA__Policy__c policy : newPolicyList){
            accountIds.add(policy.VRNA__Account__c);
        }
        
        if(accountIds.size() > 0){
            Map<Id, Account> accountMap = new Map<Id, Account>([
                SELECT Id, OwnerId FROM Account
                WHERE Id IN : accountIds
            ]);
            
            List<VRNA__Policy__Share> policyShareList = new List<VRNA__Policy__Share>();
            
            for(VRNA__Policy__c policy : newPolicyList){
                Account account = accountMap.get(policy.VRNA__Account__c);
                if(account != null && account.OwnerId != policy.OwnerId){
                    policyShareList.add(new VRNA__Policy__Share(
                    	ParentId = policy.Id,
                        UserOrGroupId = account.OwnerId,
                        RowCause = 'Manual',
                        AccessLevel = 'Edit'
                    ));
                }
            }
            
            if(policyShareList.size() > 0){
                new RI_WO_Policy().insertPolicyShareObjects(policyShareList);
            }
        }
    }
    
    /**
     * Method to return Policy Share Object
     * for Retail Agency
     */
    private List<VRNA__Policy__Share> getRetailPolicyShareList(List<VRNA__Policy__c> policyList, Map<Id, Set<Id>> retailAgencyMemberAgencyMap){
        List<VRNA__Policy__Share> policyShareList = new List<VRNA__Policy__Share>();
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
        
        for(VRNA__Policy__c policy : policyList){
            Id policyId = policy.Id;
            Set<Id> agencyIds = retailAgencyMemberAgencyMap.get(policy.OwnerId);
            
            for (Id agencyId : agencyIds){
                if(agencyMap.containsKey(agencyId)){
                    List<Agency_Member__c> siblingAgencyMembers = agencyMap.get(agencyId).Agency_Members__r;
                    for(Agency_Member__c agencyMember : siblingAgencyMembers){
                        if(policy.OwnerId != agencyMember.User__c){
                            if(agencyMember.Agency_Member_Role__c != RI_Agency_Member.AGENCY_MEMBER_ROLE_SUB_PRODUCER){
                                policyShareList.add(new VRNA__Policy__Share(
                                    ParentId = policy.Id,
                                    AccessLevel = 'Edit',
                                    RowCause = 'Manual',
                                    UserOrGroupId = agencyMember.User__c
                                ));
                            }                     
                        }
                    }
                }
            }
            
        }
        return policyShareList;
    }
    
    /**
     * Method to return Policy Share Object
     * based on Producer SubProducer heirarchy
     */
    private List<VRNA__Policy__Share> getProducerSubProducerPolicyShareList(List<VRNA__Policy__c> policyList, Map<Id, Id> subProducerToProducerUserMap){
        List<VRNA__Policy__Share> policyShareList = new List<VRNA__Policy__Share>();
        
        for(VRNA__Policy__c policy : policyList){
            if(subProducerToProducerUserMap.containsKey(policy.OwnerId)){
                policyShareList.add(new VRNA__Policy__Share(
                    ParentId = policy.Id,
                    AccessLevel = 'Edit',
                    RowCause = 'Manual',
                    UserOrGroupId = subProducerToProducerUserMap.get(policy.OwnerId)
                ));
            }
        }
        
        return policyShareList;
    }

    /**
     * Method to return Policy Share Object
     * for Hive Agency
     */
    private List<VRNA__Policy__Share> getHiveManagerPolicyShareList(List<VRNA__Policy__c> policyList, Map<Id, Id> hiveAgencyMemberAgencyMap){
        List<VRNA__Policy__Share> policyShareList = new List<VRNA__Policy__Share>();
        
        Map<Id, Agency__c> agencyMap = new Map<Id, Agency__c>([
            SELECT Id, (
                SELECT Id, User__c FROM Agency_Members__r where Agency_Member_Role__c IN : RI_Agency_Member.MANAGER_ROLES
            )
            FROM Agency__c
            WHERE Id IN : hiveAgencyMemberAgencyMap.values()
        ]);
        
        for(VRNA__Policy__c policy : policyList){
            Id policyId = policy.Id;
            Id agencyId = hiveAgencyMemberAgencyMap.get(policy.OwnerId);
            
            if(agencyMap.containsKey(agencyId)){
                List<Agency_Member__c> hiverManagers = agencyMap.get(agencyId).Agency_Members__r;
                for(Agency_Member__c agencyMember : hiverManagers){
                    if(policy.OwnerId != agencyMember.User__c){
                        policyShareList.add(new VRNA__Policy__Share(
                            ParentId = policy.Id,
                            AccessLevel = 'Edit',
                            RowCause = 'Manual',
                            UserOrGroupId = agencyMember.User__c
                        ));
                    }
                }
            }
        }
        return policyShareList;
    }

    /**
     * Method to return Account Share Object
     * for Platform Agency
     */
    private List<VRNA__Policy__Share> getPlatformPolicyShareList(List<VRNA__Policy__c> policyList, Map<Id, Id> platformAgencyMemberAgencyMap){
        List<VRNA__Policy__Share> policyShareList = new List<VRNA__Policy__Share>();
        
        Map<Id, Agency__c> agencyMap = new Map<Id, Agency__c>([
            SELECT Id, (
                SELECT Id, User__c FROM Agency_Members__r where Agency_Member_Role__c IN : RI_Agency_Member.MANAGER_ROLES
            )
            FROM Agency__c
            WHERE Id IN : platformAgencyMemberAgencyMap.values()
        ]);
        
        for(VRNA__Policy__c policy : policyList){
            Id policyId = policy.Id;
            Id agencyId = platformAgencyMemberAgencyMap.get(policy.OwnerId);
            
            if(agencyMap.containsKey(agencyId)){
                List<Agency_Member__c> platformManagers = agencyMap.get(agencyId).Agency_Members__r;
                for(Agency_Member__c agencyMember : platformManagers){
                    if(policy.OwnerId != agencyMember.User__c){
                        policyShareList.add(new VRNA__Policy__Share(
                            ParentId = policy.Id,
                            AccessLevel = 'Edit',
                            RowCause = 'Manual',
                            UserOrGroupId = agencyMember.User__c
                        ));
                    }
                }
            }
        }
        return policyShareList;
    }

    /**
     * Method to update the Policy status comparing the effective date and expiration date
     */
    private void updatePolicyStatus(){
        for(VRNA__Policy__c policy: newPolicyList) {
            VRNA__Policy__c oldPolicy = oldPolicyMap.get(policy.Id);
            
            if((policy.VRNA__Cancellation_Date__c != oldPolicy.VRNA__Cancellation_Date__c
                || policy.VRNA__Effective_Date__c != oldPolicy.VRNA__Effective_Date__c)
                && policy.VRNA__Cancellation_Date__c != null
                && policy.VRNA__Effective_Date__c != null
                && policy.VRNA__Cancellation_Date__c <= policy.VRNA__Effective_Date__c) {
                    policy.VRNA__Status__c = 'Flat Cancelled';
                }
        }
    }

     /**
     * Without Sharing is used because we are trying to give access
     * of records to the User who doesn't have the access
     */
    private without sharing class RI_WO_Policy{
        private void insertPolicyShareObjects(List<VRNA__Policy__Share> policyShareList){
            List<Database.SaveResult> result = Database.insert(policyShareList, false);
        }
    }
}