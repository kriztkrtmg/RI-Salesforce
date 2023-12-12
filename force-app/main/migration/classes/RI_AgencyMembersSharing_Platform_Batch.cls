@SuppressWarnings( 'PMD.CognitiveComplexity,PMD.EmptyStatementBlock' )
/**
 * @author : Sudin Joshi
 * @date : 2023/12/11
 */
public with sharing class RI_AgencyMembersSharing_Platform_Batch implements Database.Batchable<SObject> {
    
    private static final String AGENCY_TYPE_PLATFORM = 'Platform';
    private static final String AGENCY_STATUS_ACTIVE = 'Active';
    private static final String AGENCY_MEMBER_ROLE_SUBPRODUCER = 'Subproducer';
    
    private static final String ACCESS_LEVEL_EDIT = 'Edit';

    /**
     * Query pointer that extracts Id and Agency_Members__r (who are Subproducer) column from Agency_Type__c
     * This prepares the batch class which data needs to be batched.
     * */
    public Database.QueryLocator start(Database.BatchableContext bc){
            String query = 'SELECT Id, (SELECT Id, Agency_Member_Role__c, Employee_Record_Account__c, Primary_Producer__c, User__c FROM Agency_Members__r WHERE Agency_Member_Role__c =: AGENCY_MEMBER_ROLE_SUBPRODUCER ) FROM Agency__c WHERE Agency_Type__c =: AGENCY_TYPE_PLATFORM AND Agency_Status__c =: AGENCY_STATUS_ACTIVE';
        return Database.getQueryLocator(query);
  	}
    
    public void execute(Database.BatchableContext bc, List<Agency__c> agencyList){
        
        Map<Id, Id> subProducerProducerId = new Map<Id, Id>();
        
        for(Agency__c agency : agencyList){
            for(Agency_Member__c agencyMember : agency.Agency_Members__r){
                subProducerProducerId.put(agencyMember.User__c, agencyMember.Primary_Producer__c);
            }
        }
        
        //list of account, inboundLeadForm, and policy of all the sub producers.
        List<Account> accountList = [SELECT Id, OwnerId FROM Account WHERE OwnerId IN : subProducerProducerId.keySet()];
        List<Inbound_Lead_Form__c> inboundLeadFormList = [SELECT Id, OwnerId FROM Inbound_Lead_Form__c WHERE OwnerId IN : subProducerProducerId.keySet()];
        List<VRNA__Policy__c> policyList = [SELECT Id, Ownerid FROM VRNA__Policy__c WHERE OwnerId IN : subProducerProducerId.keySet()];
        
        List<AccountShare> accountShareList = new List<AccountShare>();
        List<Inbound_Lead_Form__Share> inboundLeadFormShareList = new List<Inbound_Lead_Form__Share>();
        List<VRNA__Policy__Share> policyShareList = new List<VRNA__Policy__Share>();
        
        //giving edit level access on all the sub producer's account records to it's Primary Producer.
        for(Account account : accountList){
            Id accountOwnerId = account.OwnerId;
            Id producerId = subProducerProducerId.get(accountOwnerId);
            if(producerId != null){
                accountShareList.add(new AccountShare(
                	AccountId = account.Id,
                   	UserOrGroupId = producerId,
                    AccountAccessLevel = ACCESS_LEVEL_EDIT,
                    OpportunityAccessLevel = ACCESS_LEVEL_EDIT,
                    RowCause = 'Manual'
                ));
            }
        }
        
        //similarly, giving edit level access on all the sub producer's Inbound lead form records to it's Primary Producer.
        for(Inbound_Lead_Form__c iblf : inboundLeadFormList){
            Id iblfOwnerId = iblf.OwnerId;
            Id producerId = subProducerProducerId.get(iblfOwnerId);
            if(producerId != null){
                inboundLeadFormShareList.add(new Inbound_Lead_Form__Share(
                	parentId = iblf.Id,
                   	UserOrGroupId = producerId,
                    AccessLevel = ACCESS_LEVEL_EDIT,
                    RowCause = 'Manual'
                ));
            }
        }
        
        //likewise, giving edit level access on all the sub producer's policy records to it's Primary Producer.
        for(VRNA__Policy__c policy : policyList){
            Id policyOwnerId = policy.OwnerId;
            Id producerId = subProducerProducerId.get(policyOwnerId);
            if(producerId != null){
                policyShareList.add(new VRNA__Policy__Share(
                	parentId = policy.Id,
                   	UserOrGroupId = producerId,
                    AccessLevel = ACCESS_LEVEL_EDIT,
                    RowCause = 'Manual'
                ));
            }
        }

        //insert the respective Share objects in the db.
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