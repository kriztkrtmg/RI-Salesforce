@SuppressWarnings('PMD.EmptyStatementBlock, PMD.CognitiveComplexity')
public with sharing class RI_PolicyAM_Sharing_Batch implements Database.Batchable<SObject>{
    public static final String AGENCY_MEMBER_ROLE_SUB_PRODUCER = 'Subproducer';
    public Database.QueryLocator start(Database.BatchableContext bc){
        String query = 'SELECT Id, OwnerId FROM VRNA__Policy__c';
        return Database.getQueryLocator(query);
    }
    
    public void execute(Database.BatchableContext bc, List<VRNA__Policy__c> scope){
        
        Map<Id, Agency__c> agencyMap = new Map<Id, Agency__c>([
            SELECT Id,
            (SELECT Id, Agency_Member_Role__c, Employee_Record_Account__c, Primary_Producer__c, User__c, User__r.IsActive FROM Agency_Members__r WHERE User__c != null)
            FROM Agency__c
            WHERE Agency_Type__c = 'Retail'
            AND Agency_Status__c = 'Active'
        ]);
        
		Map<Id, Map<Id, String>> agencyMemberAgencyRoleMap = new Map<Id, Map<Id, String>>();
        Map<Id, Set<Id>> agencyAgencyMemberUserIdsMap = new Map<Id, Set<Id>>();
        
        for(Agency__c agency : agencyMap.values()){
            for(Agency_Member__c agencyMember : agency.Agency_Members__r){
                if (agencyMemberAgencyRoleMap.containsKey(agencyMember.User__c)) {
                    Map<Id, String> agencyRoleMap = agencyMemberAgencyRoleMap.get(agencyMember.User__c);
                    agencyRoleMap.put(agency.Id, agencyMember.Agency_Member_Role__c);
                    agencyMemberAgencyRoleMap.put(agencyMember.User__c, agencyRoleMap);
                } else {
                    Map<Id, String> agencyRoleMap = new Map<Id, String>();
                    agencyRoleMap.put(agency.Id, agencyMember.Agency_Member_Role__c);
                    agencyMemberAgencyRoleMap.put(agencyMember.User__c, agencyRoleMap);
                }				
                if (agencyAgencyMemberUserIdsMap.containsKey(agency.Id)) {
                    agencyAgencyMemberUserIdsMap.get(agency.Id).add(agencyMember.User__c);
                } else {
                    agencyAgencyMemberUserIdsMap.put(agency.Id, new Set<Id>{ agencyMember.User__c });
                }
            }
        }
        
        List<VRNA__Policy__Share> policyShareList = new List<VRNA__Policy__Share>();
        
        for(VRNA__Policy__c policy : scope){
            Id policyOwnerId = policy.OwnerId;
            System.debug('The agencyMemberAgencyMap is : ' + JSON.serialize(agencyMemberAgencyMap));
            System.debug('The agencyAgencyMemberUserIdsMap is : ' + JSON.serialize(agencyAgencyMemberUserIdsMap));
            Map<Id, String> policyOwnerAgencyIdsMap = agencyMemberAgencyRoleMap.get(policyOwnerId);
            if(policyOwnerAgencyIdsMap != null){
                Set<Id> policyOwnerAgencyIds = policyOwnerAgencyIdsMap.keySet();
                for (Id policyOwnerAgencyId : policyOwnerAgencyIds){
                    Set<Id> siblingUserIds = agencyAgencyMemberUserIdsMap.get(policyOwnerAgencyId);
                    for(Id siblingUserId : siblingUserIds){
                        if(siblingUserId != policy.OwnerId){
                            if (agencyMemberAgencyRoleMap.containsKey(siblingUserId) && agencyMemberAgencyRoleMap.get(siblingUserId).get(policyOwnerAgencyId) != AGENCY_MEMBER_ROLE_SUB_PRODUCER) {
                                policyShareList.add(new VRNA__Policy__Share(
                                UserOrGroupId = siblingUserId,
                                AccessLevel = 'Edit',
                                RowCause = 'Manual',
                                ParentId = policy.Id
                            ));
                            }                       
                        }
                }
                }               
            }
        }
        
        if(policyShareList.size() > 0){
            insert policyShareList;
        }
    }
    
    public void finish(Database.BatchableContext bc){
        
    }
}