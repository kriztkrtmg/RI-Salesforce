@SuppressWarnings( 'PMD.CognitiveComplexity,PMD.EmptyStatementBlock' )
/**
 * @author : Suman Maharjan
 * @date : 2024/01/26
 */
public with sharing class RI_PolicySharingForAgency_Batch implements Database.Batchable<SObject>{
    
    private static final String AGENCY_TYPE_RETAIL = 'Retail';
    private static final String AGENCY_STATUS_ACTIVE = 'Active';
    
    private static final String ACCESS_LEVEL_EDIT = 'Edit';
    private String agencyId;
    
    public RI_PolicySharingForAgency_Batch(String agencyId) {
        this.agencyId = agencyId;
    }
    
    public Database.QueryLocator start(Database.BatchableContext bc){
        String query = 'SELECT Id, (SELECT Id, Agency_Member_Role__c, Employee_Record_Account__c, Primary_Producer__c, User__c FROM Agency_Members__r) FROM Agency__c WHERE Id =: agencyId';
        return Database.getQueryLocator(query);
    }
    
    public void execute(Database.BatchableContext bc, List<Agency__c> scope){
        
        Map<Id, Id> agencyMemberAgencyMap = new Map<Id, Id>();
        Map<Id, Set<Id>> agencyAgencyMemberUserIdsMap = new Map<Id, Set<Id>>();
        
        for(Agency__c agency : scope){
            for(Agency_Member__c agencyMember : agency.Agency_Members__r){
                agencyMemberAgencyMap.put(agencyMember.User__c, agency.Id);
                if(agencyAgencyMemberUserIdsMap.containsKey(agency.Id)){
                    agencyAgencyMemberUserIdsMap.get(agency.Id).add(agencyMember.User__c);
                }
                else{
                    agencyAgencyMemberUserIdsMap.put(agency.Id, new Set<Id> { agencyMember.User__c });
                }
            }
        }
        
        List<VRNA__Policy__c> policyList = [SELECT Id, Ownerid FROM VRNA__Policy__c WHERE OwnerId IN : agencyMemberAgencyMap.keySet()];
        
        List<VRNA__Policy__Share> policyShareList = new List<VRNA__Policy__Share>();
        
        for(VRNA__Policy__c policy : policyList){
            Id policyOwnerId = policy.OwnerId;
            Id policyOwnerAgencyId = agencyMemberAgencyMap.get(policyOwnerId);
            Set<Id> siblingUserIds = agencyAgencyMemberUserIdsMap.get(policyOwnerAgencyId);
            for(Id siblingUserId : siblingUserIds){
                if(siblingUserId != policy.OwnerId){
                    policyShareList.add(new VRNA__Policy__Share(
                    	UserOrGroupId = siblingUserId,
                        AccessLevel = ACCESS_LEVEL_EDIT,
                        RowCause = 'Manual',
                        ParentId = policy.Id
                    ));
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