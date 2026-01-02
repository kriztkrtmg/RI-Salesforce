/**
 * @description Batch class to share IBLF records with Agency Members
 * @author Ranjan Koirala
 * @group Sharing Framework
 */
public with sharing class RI_IBLFSharingBatch extends RI_AbstractSharingBatch {
    /**
     * @description Constructor
     * @param agencyId The agency ID
     */
    public RI_IBLFSharingBatch(Id agencyId) {
        super(agencyId);
    }

    /**
     * @description Builds the query locator for the inbound lead forms to share
     * @return Database.QueryLocator The query locator for the inbound lead forms to share
     */
    protected override Database.QueryLocator buildQueryLocator() {
        return Database.getQueryLocator(
            [
                SELECT Id, OwnerId
                FROM Inbound_Lead_Form__c
                WHERE OwnerId IN :sharingMaps.agencyMembersOfAgency
                WITH SYSTEM_MODE
            ]
        );
    }

    /**
     * @description Generates the shares for the inbound lead forms
     * @param scope The list of inbound lead forms to share
     * @return List<SObject> The list of shares
     */
    protected override List<SObject> generateShares(List<SObject> scope) {
        List<Inbound_Lead_Form__c> iblfs = (List<Inbound_Lead_Form__c>) scope;
        RI_ISharingStrategy strategy = RI_SharingFactory.createSharingStrategy(agencyType, agencyName, null);

        RI_SharingContext context = new RI_SharingContext();
        context.records = iblfs;
        context.objectType = RI_SharingConfig.OBJECT_TYPE_IBLF;
        context.branchFieldName = null; // IBLF doesn't have branch field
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
     * @description Creates the share builder for the inbound lead forms
     * @return RI_IShareBuilder The share builder for the inbound lead forms
     */
    protected override RI_IShareBuilder createShareBuilder() {
        return new RI_IBLFShareBuilder();
    }
}
