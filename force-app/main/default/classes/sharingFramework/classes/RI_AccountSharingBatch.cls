/**
 * @description Batch class to share Account records with Agency Members
 * @author Sharing Framework
 * @group Sharing Framework
 */
public with sharing class RI_AccountSharingBatch extends RI_AbstractSharingBatch {
    /**
     * @description Constructor
     * @param agencyId The agency ID
     */
    public RI_AccountSharingBatch(Id agencyId) {
        super(agencyId);
    }

    /**
     * @description Builds the query locator for the accounts to share
     * @return Database.QueryLocator The query locator for the accounts to share
     */
    protected override Database.QueryLocator buildQueryLocator() {
        if (
            agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_RETAIL ||
            agencyType == RI_Agency_Member.AGENCY_MEMBER_TYPE_FRANCHISE
        ) {
            return Database.getQueryLocator(
                [
                    SELECT Id, OwnerId
                    FROM Account
                    WHERE OwnerId IN :sharingMaps.agencyMembersOfAgency AND Branch__c = :agencyName
                    WITH SYSTEM_MODE
                ]
            );
        } else {
            String platformBranch = RI_SharingConfig.BRANCH_VALUE_PLATFORM;
            return Database.getQueryLocator(
                [
                    SELECT Id, OwnerId
                    FROM Account
                    WHERE OwnerId IN :sharingMaps.agencyMembersOfAgency AND Branch__c = :platformBranch
                    WITH SYSTEM_MODE
                ]
            );
        }
    }

    /**
     * @description Generates the shares for the accounts
     * @param scope The list of accounts to share
     * @return List<SObject> The list of shares
     */
    protected override List<SObject> generateShares(List<SObject> scope) {
        List<Account> accounts = (List<Account>) scope;
        RI_ISharingStrategy strategy = RI_SharingFactory.createSharingStrategy(agencyType, agencyName, null);

        RI_SharingContext context = new RI_SharingContext();
        context.records = accounts;
        context.objectType = RI_SharingConfig.OBJECT_TYPE_ACCOUNT;
        context.branchFieldName = RI_SharingConfig.BRANCH_FIELD_ACCOUNT;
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
     * @description Creates the share builder for the accounts
     * @return RI_IShareBuilder The share builder for the accounts
     */
    protected override RI_IShareBuilder createShareBuilder() {
        return new RI_AccountShareBuilder();
    }
}
