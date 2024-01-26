@SuppressWarnings( 'PMD.CognitiveComplexity,PMD.EmptyStatementBlock' )
/**
 * @author : Suman Maharjan
 * @date : 2024/01/26
 */
public with sharing class RI_AgencyMembersSharingForAgency_Batch implements Database.Batchable<SObject>{
    
    private static final String AGENCY_TYPE_RETAIL = 'Retail';
    private static final String AGENCY_STATUS_ACTIVE = 'Active';
    
    private static final String ACCESS_LEVEL_EDIT = 'Edit';
    private String agencyId;
    
    public RI_AgencyMembersSharingForAgency_Batch(String agencyId) {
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
        
        List<Account> accountList = [SELECT Id, OwnerId FROM Account WHERE OwnerId IN : agencyMemberAgencyMap.keySet()];
        List<Inbound_Lead_Form__c> inboundLeadFormList = [SELECT Id, OwnerId FROM Inbound_Lead_Form__c WHERE OwnerId IN : agencyMemberAgencyMap.keySet()];
        List<VRNA__Policy__c> policyList = [SELECT Id, Ownerid FROM VRNA__Policy__c WHERE OwnerId IN : agencyMemberAgencyMap.keySet()];
        
        List<AccountShare> accountShareList = new List<AccountShare>();
        List<Inbound_Lead_Form__Share> inboundLeadFormShareList = new List<Inbound_Lead_Form__Share>();
        List<VRNA__Policy__Share> policyShareList = new List<VRNA__Policy__Share>();
        
        for(Account account : accountList){
            Id accountOwnerId = account.OwnerId;
            Id accountOwnerAgencyId = agencyMemberAgencyMap.get(accountOwnerId);
            Set<Id> siblingUserIds = agencyAgencyMemberUserIdsMap.get(accountOwnerAgencyId);
            for(Id siblingUserId : siblingUserIds){
                if(siblingUserId != account.OwnerId){
                    accountShareList.add(new AccountShare(
                    	UserOrGroupId = siblingUserId,
                        AccountAccessLevel = ACCESS_LEVEL_EDIT,
                        OpportunityAccessLevel = ACCESS_LEVEL_EDIT,
                        RowCause = 'Manual',
                        AccountId = account.Id
                    ));
                }
            }
        }
        
        for(Inbound_Lead_Form__c inboundLeadForm : inboundLeadFormList){
            Id inboundLeadFormOwnerId = inboundLeadForm.OwnerId;
            Id inboundLeadFormOwnerAgencyId = agencyMemberAgencyMap.get(inboundLeadFormOwnerId);
            Set<Id> siblingUserIds = agencyAgencyMemberUserIdsMap.get(inboundLeadFormOwnerAgencyId);
            for(Id siblingUserId : siblingUserIds){
                if(siblingUserId != inboundLeadForm.OwnerId){
                    inboundLeadFormShareList.add(new Inbound_Lead_Form__Share(
                    	UserOrGroupId = siblingUserId,
                        AccessLevel = ACCESS_LEVEL_EDIT,
                        RowCause = 'Manual',
                        ParentId = inboundLeadForm.Id
                    ));
                }
            }
        }
        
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
        
        if(accountShareList.size() > 0){
            insert accountShareList;
        }
        
        if(inboundLeadFormShareList.size() > 0){
            insert inboundLeadFormShareList;
        }
        
        if(policyShareList.size() > 0){
            insert policyShareList;
        }
    }
    
    public void finish(Database.BatchableContext bc){
        
    }
}