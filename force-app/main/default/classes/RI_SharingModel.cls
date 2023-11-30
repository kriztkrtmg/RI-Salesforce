/**
 * Usage: Databse.insert(RI_SharingModel.buildAgencyShares(records, Lead.OwnerId, new RI_sSharingModel.LeadShareBuilder()));
 */
@SuppressWarnings( 'PMD.CognitiveComplexity' )
public without sharing class RI_SharingModel {
    static final String ROW_CAUSE_MANUAL = 'Manual';
    static final String EDIT_ACCESS = 'Edit';
    static final String RETAIL_AGENCY_TYPE = 'Retail';
    static final String ACTIVE_STATUS = 'Active';
    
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
    static Map<Id, Agency_Member__c> cachedMembers = new Map<Id, Agency_Member__c>();

    public static List<SObject> buildAgencyShares(List<SObject> records, SObjectField ownerField, ShareBuilder builder){
        Set<Id> ownerIds = new Set<Id>();
        for(SObject record : records){
            ownerIds.add((Id)record.get(ownerField));
        }
        List<Agency_Member__c> fullMemberList = new RI_AgencyMemberSelector()
                                                    .getMembersByUserIds(new List<Id>(ownerIds))
                                                    .queryData();
        for(Agency_Member__c am : fullMemberList){
            cachedMembers.put(am.User__c, am);
        }
        //gather the Agency ids from the member record
        Map<Id, Id> retailOwnerIdToAgencyId = new Map<Id, Id>();
        Map<Id, Id> hiveOwnerIdToAgencyId = new Map<Id, Id>();
        for(Id userId : ownerIds){
            Agency_member__c memberRecord = cachedMembers.get(userId);
            if(memberRecord.Agency_Status__c == ACTIVE_STATUS && String.isNotBlank(memberRecord.Agency__c)){
                if(memberRecord.Agency__r.Agency_Type__c == RETAIL_AGENCY_TYPE){
                    retailOwnerIdToAgencyId.put(memberRecord.User__c, memberRecord.Agency__c);
                }else{
                    hiveOwnerIdToAgencyId.put(memberRecord.User__c, memberRecord.Agency__c);
                }
            }
        }
        List<SObject> shares = new List<SObject>();
        if(!retailOwnerIdToAgencyId.isEmpty()){
            shares.addAll(createRetailSharesForOwners(retailOwnerIdToAgencyId, records, ownerField, builder));
        }
        if(!hiveOwnerIdToAgencyId.isEmpty()){
            shares.addAll(createHivePlatformSharesForOwners(hiveOwnerIdToAgencyId, records, ownerField, builder));
        }
        return shares;
    }

    static List<SObject> createRetailSharesForOwners(Map<Id, Id> ownerIdToAgencyId, List<SObject> records, SObjectField ownerField, ShareBuilder builder){
        List<SObject> retailShares = new List<SObject>();
        if(!ownerIdToAgencyId.isEmpty()){
            //grab sibling members based on agency and cache them
            List<Agency_Member__c> siblingMembers = new RI_AgencyMemberSelector()
                                                        .getMembersByAgencyIds(ownerIdToAgencyId.values())
                                                        .queryData();
            for(Agency_Member__c am : siblingMembers){
                cachedMembers.put(am.User__c, am);
            }
            //Loop over the siblings and organize them by agency
            Map<Id, List<Id>> agencyIdToSiblings = new Map<Id, List<Id>>();
            for(Agency_Member__c memberRecord : siblingMembers){
                //Owners will already have access no need to make shares for them
                if(!ownerIdToAgencyId.containsKey(memberRecord.User__c)){
                    //Pass over the users to gather their agency location
                    if(agencyIdToSiblings.containsKey(memberRecord.Agency__c)){
                        agencyIdToSiblings.get(memberRecord.Agency__c).add(memberRecord.User__c);
                    }else{
                        agencyIdToSiblings.put(memberRecord.Agency__c, new List<Id>{memberRecord.User__c});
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
                        retailShares.add(builder.buildShare(record.Id, siblingUserId, EDIT_ACCESS));
                    }
                }
            }
        }
        return retailShares;
    }
    public static List<SObject> createHivePlatformSharesForOwners(Map<Id, Id> ownerIdToAgencyId, List<SObject> records, SObjectField ownerField, ShareBuilder builder){
        List<SObject> shares =  new List<SObject>();
        if(!ownerIdToAgencyId.isEmpty()){

        }
        return shares;
    }

    public static List<SObject> buildSharesForUser(String uId, List<SObject> records, ShareBuilder builder){
        List<SObject> shares = new List<SObject>();
        for(SObject obj : records){
            shares.add(builder.buildShare(obj.Id, uId, EDIT_ACCESS));
        }
        return shares;
    }
}