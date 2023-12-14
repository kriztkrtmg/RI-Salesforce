@SuppressWarnings('PMD.EmptyStatementBlock')
public class RI_IBLF_AgencyMembersSharing_PF_Batch implements Database.Batchable<SObject>{

    public Database.QueryLocator start(Database.BatchableContext bc){
        String query = 'SELECT Id, OwnerId FROM Inbound_Lead_Form__c';
        return Database.getQueryLocator(query);
  	}
    
    public void execute(Database.BatchableContext bc, List<Inbound_Lead_Form__c> scope){
        Map<Id, Id> subProducerProducerId = new Map<Id, Id>();
        
        List<Agency__c> agencyList = [SELECT Id, 
                                      (SELECT Id, 
                                       Agency_Member_Role__c,
                                       Employee_Record_Account__c,
                                       Primary_Producer__c,
                                       User__c,
                                       User__r.IsActive
                                       FROM Agency_Members__r 
                                       WHERE Agency_Member_Role__c =: 'Subproducer' ) 
                                      FROM Agency__c WHERE Agency_Type__c =: 'Platform' AND Agency_Status__c =: 'Active'];
        
        for(Agency__c agency : agencyList){
            for(Agency_Member__c agencyMember : agency.Agency_Members__r){
                if(agencyMember.User__r.IsActive){
                    subProducerProducerId.put(agencyMember.User__c, agencyMember.Primary_Producer__c);
                }               
            }
        }
        
        List<Inbound_Lead_Form__Share> iblfShareList = new List<Inbound_Lead_Form__Share>();
        
        for(Inbound_Lead_Form__c iblf : scope){
            Id iblfOwnerId = iblf.OwnerId;
            Id producerId = subProducerProducerId.get(iblfOwnerId);
            if(producerId != null){
                iblfShareList.add(new Inbound_Lead_Form__Share(
                	ParentId = iblf.Id,
                   	UserOrGroupId = producerId,
                    AccessLevel = 'Edit',
                    RowCause = 'Manual'
                ));
            }
        }
        
        if(iblfShareList.size() > 0){
            insert iblfShareList;
        }
    }
    
    public void finish(Database.BatchableContext bc){
        
  	}
}