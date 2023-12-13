/**
 * Handler class for Policy object
 */
public with sharing class RI_Policy {

    List<VRNA__Policy__c> newList;
    Map<Id, VRNA__Policy__c> oldMap;
    
    public RI_Policy(List<VRNA__Policy__c> newList, Map<Id, VRNA__Policy__c> oldMap){
        this.newList = newList;
        this.oldMap = oldMap;
    }
    
    public void execute(){
        if(Trigger.isAfter){
            if(Trigger.isInsert){
                sharePolicyWithAgencyMembers();
            }
        }
    }
    
    /**
     * Method to share Policy records with Agency Members
     * when the Policy record is inserted
     */
    private void sharePolicyWithAgencyMembers(){
        
        Map<Id, Id> policyOwnerIblfIdMap = new Map<Id, Id>();
        Map<Id, Id> agencyMemberAgencyMap = new Map<Id, Id>();
        
        List<VRNA__Policy__Share> policyShareList = new List<VRNA__Policy__Share>();
        
        for(VRNA__Policy__c policy : newList){
            policyOwnerIblfIdMap.put(policy.OwnerId, policy.Id);
        }
        
        List<Agency_Member__c> agencyMemberList = [SELECT Id, 
                                                   User__c,
                                                   Agency__c,
                                                   Agency__r.Agency_Status__c,
                                                   Agency__r.Agency_Type__c
                                                   FROM Agency_Member__c WHERE User__c IN : policyOwnerIblfIdMap.keySet()];
        
        if(agencyMemberList.size() > 0){
            for(Agency_Member__c agencyMember : agencyMemberList){
                if(agencyMember.Agency__r.Agency_Status__c == RI_Agency_Member.AGENCY_MEMBER_STATUS_ACTIVE 
                   && agencyMember.Agency__r.Agency_Type__c == RI_Agency_Member.AGENCY_MEMBER_TYPE_RETAIL){
                       //Assuming that a same user cannot belong to two different Agencies
                       agencyMemberAgencyMap.put(agencyMember.User__c, agencyMember.Agency__c);
                }
            }
            
            Map<Id, Agency__c> agencyMap = new Map<Id, Agency__c>([
                SELECT Id, (
                    SELECT Id, User__c FROM Agency_Members__r
                )
                FROM Agency__c
                WHERE Id IN : agencyMemberAgencyMap.values()
            ]);
            
            for(VRNA__Policy__c policy : newList){
                Id policyId = policy.Id;
                Id agencyId = agencyMemberAgencyMap.get(policy.OwnerId);
                
                if(agencyMap.containsKey(agencyId)){
                    List<Agency_Member__c> siblingAgencyMembers = agencyMap.get(agencyId).Agency_Members__r;
                    for(Agency_Member__c agencyMember : siblingAgencyMembers){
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
            
            if(policyShareList.size() > 0){
                new RI_WO_Policy().insertPolicyShareObjects(policyShareList);
            }
        }
    }
    
    private without sharing class RI_WO_Policy{
        private void insertPolicyShareObjects(List<VRNA__Policy__Share> policyShareList){
            List<Database.SaveResult> result = Database.insert(policyShareList, false);
        }
    }
}