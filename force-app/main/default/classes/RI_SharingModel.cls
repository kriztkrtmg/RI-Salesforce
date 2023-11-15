/**
 * Usage: Databse.insert(RI_SharingModel.buildAgencyShares(records, Lead.OwnerId, new RI_sSharingModel.LeadShareBuilder()));
 */
@SuppressWarnings( 'PMD.CognitiveComplexity' )
 public without sharing class RI_SharingModel {
    static final String ROW_CAUSE_MANUAL = 'Manual';
    static final String EDIT_ACCESS = 'Edit';
    
    public interface ShareBuilder{
        SObject buildShare(Id recordId, Id userId, String access);
    }

    public class AccountShareBuilder implements ShareBuilder{
        public SObject buildShare(Id recordId, Id userId, String access){
            return new AccountShare(AccountAccessLevel = access, OpportunityAccessLevel = access, AccountId = recordId, RowCause = ROW_CAUSE_MANUAL, UserOrGroupId = userId);
        }
    }
    /* Contact is currently controlled by the parent (Account) in the sharing settings so these share records cannot be created.
    public class ContactShareBuilder implements ShareBuilder{
        public SObject buildShare(Id recordId, Id userId, String access){
            return new ContactShare(ContactAccessLevel = access, ContactId = recordId, RowCause = ROW_CAUSE_MANUAL, UserOrGroupId = userId);
        }
    }*/
    public class LeadShareBuilder implements ShareBuilder{
        public SObject buildShare(Id recordId, Id userId, String access){
            return new LeadShare(LeadAccessLevel = access, LeadId = recordId, RowCause = ROW_CAUSE_MANUAL, UserOrGroupId = userId);
        }
    }
    /* Opportunity is not used in the current schema
    public class OpportunityShareBuilder implements ShareBuilder{
        public SObject buildShare(Id recordId, Id userId, String access){
            return new OpportunityShare(OpportunityAccessLevel = access, OpportunityId = recordId, RowCause = ROW_CAUSE_MANUAL, UserOrGroupId = userId);
        }
    }*/
    /* Policy is currently controlled by the parent (Account) in the sharing settings so these share records cannot be created.
    public class PolicyShareBuilder implements ShareBuilder{
        public SObject buildShare(Id recordId, Id userId, String access){
            return new VRNA__Policy__Share(AccessLevel = access, ParentId = recordId, RowCause = ROW_CAUSE_MANUAL, UserOrGroupId = userId);
        }
    }*/

    public class IBLFShareBuilder implements ShareBuilder{
        public SObject buildShare(Id recordId, Id userId, String access){
            return new Inbound_Lead_Form__Share(AccessLevel = access, ParentId = recordId, RowCause = ROW_CAUSE_MANUAL, UserOrGroupId = userId);
        }
    }
    static Map<Id, User> cachedUsers = new Map<Id, User>();

    public static List<SObject> buildAgencyShares(List<SObject> records, SObjectField ownerField, ShareBuilder builder){
        //Using a map to track instead of multiple sets
        Map<Id, Id> ownerIdToAgencyId = new Map<Id, Id>();
        for(SObject record : records){
            ownerIdToAgencyId.put((Id)record.get(ownerField), null);
        }
        Set<Id> tempIdHolder = ownerIdToAgencyId.keySet().clone();
        tempIdHolder.removeAll(cachedUsers.keySet());
        //Cache user records so we can reduce queries
        if(!tempIdHolder.isEmpty()){
            cachedUsers.putAll( RI_UserSelector.getUsersByIds(new List<Id>(tempIdHolder)) );
        }
        //gather the Agency ids from the user record
        for(Id userId : ownerIdToAgencyId.keySet()){
            User userRec = cachedUsers.get(userId);
            if(String.isNotBlank(userRec.Agency_Id__c)){
                ownerIdToAgencyId.put(userRec.Id, userRec.Agency_Id__c);
            }
        }
        List<SObject> shares = new List<SObject>();
        Map<Id, List<Id>> agencyIdToSiblings = new Map<Id, List<Id>>();
        if(!ownerIdToAgencyId.isEmpty()){
            //grab sibling users based on agency and cache them
            List<User> allAgencyUsers = RI_UserSelector.getUsersByAgencies( ownerIdToAgencyId.values() );
            cachedUsers.putAll( allAgencyUsers );
            //Loop over the siblings and organize them by agency
            for(User userRec : allAgencyUsers){
                //Owners will already have access no need to make shares for them
                if(!ownerIdToAgencyId.containsKey(userRec.Id)){
                    //Pass over the users to gather their agency location
                    if(agencyIdToSiblings.containsKey(userRec.Agency_Id__c)){
                        agencyIdToSiblings.get(userRec.Agency_Id__c).add(userRec.Id);
                    }else{
                        agencyIdToSiblings.put(userRec.Agency_Id__c, new List<Id>{userRec.Id});
                    }
                }
            }
            //Loop over all the records and create shares
            for(SObject record : records){
                //Get the owner
                Id ownerId = (Id)record.get(ownerField);
                //Get the owner's agency
                Id agencyId = ownerIdToAgencyId.get(ownerId);
                if(String.isNotBlank(agencyId) && agencyIdToSiblings.containsKey(agencyId)){
                    //Loop over that agency's users and make shares
                    for(Id siblingUserId : agencyIdToSiblings.get(agencyId)){
                        shares.add(builder.buildShare(record.Id, siblingUserId, EDIT_ACCESS));
                    }
                }
            }
        }
        return shares;
    }

    /**
     * Used to find the SObjects that have had to new owner at a new agency assigned
     */
    public static List<SObject> filterByNewAgency(List<SObject> records, Map<Id, SObject> mapOld, SObjectField ownerField){
        Map<Id, String> ownerIdToAgencyId = new Map<Id, String>();
        //Gather owner ids
        for(SObject record : records){
            SObject oldRecord = mapOld.get(record.Id);
            //If the owner hasn't changed we don't care
            if(oldRecord != null && record.get(ownerField) != oldRecord.get(ownerField)){
                //Get the old owner
                ownerIdToAgencyId.put((Id)oldRecord.get(ownerField), null);

                //Get the new owner
                ownerIdToAgencyId.put((Id)record.get(ownerField), null);
            }
        }
        //Query out new and old owners
        cachedUsers.putAll( RI_UserSelector.getUsersByIds(new List<Id>(ownerIdToAgencyId.keySet())) );
        //Gather all agencies
        for(User owner : cachedUsers.values()){
            ownerIdToAgencyId.put(owner.Id, owner.Agency_Id__c);
        }
        List<SObject> agencyChanged = new List<SObject>();
        //Per record check if the owner change changed the agency
        for(SObject record : records){
            SObject oldRecord = mapOld.get(record.Id);
            if(oldRecord != null){
                String newOwnerAgency = ownerIdToAgencyId.get((Id)record.get(ownerField));
                String oldOwnerAgency = ownerIdToAgencyId.get((Id)oldRecord.get(ownerField));
                if(newOwnerAgency != oldOwnerAgency){
                    agencyChanged.add(record);
                }
            }
        }
        return agencyChanged;
    }

    public static List<SObject> buildSharesForUser(String uId, List<SObject> records, ShareBuilder builder){
        List<SObject> shares = new List<SObject>();
        for(SObject obj : records){
            shares.add(builder.buildShare(obj.Id, uId, EDIT_ACCESS));
        }
        return shares;
    }
}