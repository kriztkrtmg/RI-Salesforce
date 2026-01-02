/**
 * @description Batch class to share Partner records with Agency Members
 * @author Ranjan Koirala
 * @group Sharing Framework
 */
public with sharing class RI_PartnerSharingBatch extends RI_AbstractSharingBatch {
    /**
     * @description Constructor
     * @param agencyId The agency ID
     */
    public RI_PartnerSharingBatch(Id agencyId) {
        super(agencyId);
    }

    /**
     * @description Builds the query locator for the partners to share
     * @return Database.QueryLocator The query locator for the partners to share
     */
    protected override Database.QueryLocator buildQueryLocator() {
        return Database.getQueryLocator(
            [
                SELECT Id, OwnerId
                FROM Partner__c
                WHERE OwnerId IN :sharingMaps.agencyMembersOfAgency
                WITH SYSTEM_MODE
            ]
        );
    }

    /**
     * @description Generates the shares for the partners
     * @param scope The list of partners to share
     * @return List<SObject> The list of shares
     */
    protected override List<SObject> generateShares(List<SObject> scope) {
        List<Partner__c> partners = (List<Partner__c>) scope;
        RI_ISharingStrategy strategy = RI_SharingFactory.createSharingStrategy(agencyType, agencyName, null);

        RI_SharingContext context = new RI_SharingContext();
        context.records = partners;
        context.objectType = RI_SharingConfig.OBJECT_TYPE_PARTNER;
        context.branchFieldName = null; // Partner doesn't have branch field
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
     * @description Creates the share builder for the partners
     * @return RI_IShareBuilder The share builder for the partners
     */
    protected override RI_IShareBuilder createShareBuilder() {
        return new RI_PartnerShareBuilder();
    }
}
