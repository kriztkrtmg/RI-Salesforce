@SuppressWarnings('PMD.CognitiveComplexity, PMD.EmptyStatementBlock')
public with sharing class RI_IBLFAM_Sharing_Batch implements Database.Batchable<SObject>{
    public static final String AGENCY_MEMBER_ROLE_SUB_PRODUCER = 'Subproducer';
    public Database.QueryLocator start(Database.BatchableContext bc){
        String query = 'SELECT Id, OwnerId FROM Inbound_Lead_Form__c';
        return Database.getQueryLocator(query);
    }
    
    public void execute(Database.BatchableContext bc, List<Inbound_Lead_Form__c> scope){
        
        Map<Id, Agency__c> agencyMap = new Map<Id, Agency__c>([
            SELECT Id,
            (SELECT Id, Agency_Member_Role__c, Employee_Record_Account__c, Primary_Producer__c, User__c FROM Agency_Members__r WHERE User__c != null)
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
        
        List<Inbound_Lead_Form__Share> iblfShareList = new List<Inbound_Lead_Form__Share>();
        
        for(Inbound_Lead_Form__c iblf : scope){
            Id iblfOwnerId = iblf.OwnerId;
            Map<Id, String> iblfOwnerAgencyIdsMap = agencyMemberAgencyRoleMap.get(iblfOwnerId);
            if(iblfOwnerAgencyIdsMap != null){
                Set<Id> iblfOwnerAgencyIds = iblfOwnerAgencyIdsMap.keySet();
                for (Id iblfOwnerAgencyId : iblfOwnerAgencyIds){
                    Set<Id> siblingUserIds = agencyAgencyMemberUserIdsMap.get(iblfOwnerAgencyId);
                    for(Id siblingUserId : siblingUserIds){
                        if(siblingUserId != iblf.OwnerId){
                            if (agencyMemberAgencyRoleMap.containsKey(siblingUserId) && agencyMemberAgencyRoleMap.get(siblingUserId).get(iblfOwnerAgencyId) != AGENCY_MEMBER_ROLE_SUB_PRODUCER) {
                                iblfShareList.add(new Inbound_Lead_Form__Share(
                                    UserOrGroupId = siblingUserId,
                                    AccessLevel = 'Edit',
                                    RowCause = 'Manual',
                                    ParentId = iblf.Id
                                ));
                            } 
                        }
                }
                }              
            }
        }
        
        if(iblfShareList.size() > 0){
            List<Database.SaveResult> result = Database.insert(iblfShareList, false);
			String logInfo = String.format('{0} Inbound_Lead_Form__Share Objects Inserted!!', new List<Object>{ result.size() });
			Logger.info(logInfo);
        }
    }
    
    public void finish(Database.BatchableContext bc){
        
    }
}