/**
 * @description Batch class to share Policy records with Agency Members
 * @author Sharing Framework
 * @group Sharing Framework
 */
public with sharing class RI_PolicySharingBatch extends RI_AbstractSharingBatch {
    /**
     * @description Constructor
     * @param agencyId The agency ID
     */
    public RI_PolicySharingBatch(Id agencyId) {
        super(agencyId);
    }

    /**
     * @description Builds the query locator for the policies to share
     * @return Database.QueryLocator The query locator for the policies to share
     */
    protected override Database.QueryLocator buildQueryLocator() {
        if (
            agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_RETAIL ||
            agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_FRANCHISE
        ) {
            return Database.getQueryLocator(
                [
                    SELECT Id, OwnerId
                    FROM VRNA__Policy__c
                    WHERE OwnerId IN :sharingMaps.agencyMembersOfAgency AND VRNA__Branch__c = :agencyName
                    WITH SYSTEM_MODE
                ]
            );
        } else {
            String platformBranch = RI_SharingConfig.BRANCH_VALUE_PLATFORM;
            return Database.getQueryLocator(
                [
                    SELECT Id, OwnerId
                    FROM VRNA__Policy__c
                    WHERE OwnerId IN :sharingMaps.agencyMembersOfAgency AND VRNA__Branch__c = :platformBranch
                    WITH SYSTEM_MODE
                ]
            );
        }
    }

    /**
     * @description Generates the shares for the policies
     * @param scope The list of policies to share
     * @return List<SObject> The list of shares
     */
    protected override List<SObject> generateShares(List<SObject> scope) {
        List<VRNA__Policy__c> policies = (List<VRNA__Policy__c>) scope;
        RI_ISharingStrategy strategy = RI_SharingFactory.createSharingStrategy(agencyType, agencyName, null);

        RI_SharingContext context = new RI_SharingContext();
        context.records = policies;
        context.objectType = RI_SharingConfig.OBJECT_TYPE_POLICY;
        context.branchFieldName = RI_SharingConfig.BRANCH_FIELD_POLICY;
        context.agencyInfoMap = new Map<Id, Agency__c>{
            agencyId => new Agency__c(Id = agencyId, Name = agencyName, Agency_Type__c = agencyType)
        };
        context.agencyWiseWrapper = new Map<Id, RI_SharingUtility.AMSharingMapsWrapper>{ agencyId => sharingMaps };

        // Build agency member map
        context.agencyMemberAgencyMap = new Map<Id, Set<Id>>();
        for (Id userId : sharingMaps.agencyMembersOfAgency) {
            context.agencyMemberAgencyMap.put(userId, new Set<Id>{ agencyId });
        }

        return strategy.generateShares(context, shareBuilder);
    }

    /**
     * @description Creates the share builder for the policies
     * @return RI_IShareBuilder The share builder for the policies
     */
    protected override RI_IShareBuilder createShareBuilder() {
        return new RI_PolicyShareBuilder();
    }
}
