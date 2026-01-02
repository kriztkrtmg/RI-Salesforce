/**
 * @description Sharing strategy for Retail and Franchise agencies
 * @author Ranjan Koirala
 * @group Sharing Framework
 */
@SuppressWarnings('PMD.ExcessiveParameterList')
public class RI_RetailOrFranchiseSharingStrategy implements RI_ISharingStrategy {
    /**
     * @description The name of the agency
     */
    private String agencyName;

    /**
     * @description The value of the branch
     */
    private String branchValue;

    /**
     * @description Constructor
     * @param agencyName The name of the agency
     * @param branchValue The value of the branch
     */
    public RI_RetailOrFranchiseSharingStrategy(String agencyName, String branchValue) {
        this.agencyName = agencyName;
        this.branchValue = branchValue;
    }

    /**
     * @description Generates the shares for the retail and franchise agencies
     * @param context The sharing context
     * @param shareBuilder The share builder
     * @return List<SObject> List of share records
     */
    public List<SObject> generateShares(RI_SharingContext context, RI_IShareBuilder shareBuilder) {
        List<SObject> shares = new List<SObject>();

        for (SObject record : context.records) {
            Id ownerId = context.getOwnerId(record);

            if (!shouldProcessRecord(record, context)) {
                continue;
            }

            if (!context.agencyMemberAgencyMap.containsKey(ownerId)) {
                continue;
            }

            shares.addAll(processAgenciesForRecord(record, ownerId, context, shareBuilder));
        }

        return shares;
    }

    /**
     * @description Validates if a record should be processed based on branch matching
     * @param record The record to validate
     * @param context The sharing context
     * @return Boolean True if the record should be processed
     */
    private Boolean shouldProcessRecord(SObject record, RI_SharingContext context) {
        if (String.isBlank(branchValue) || String.isBlank(agencyName)) {
            return true;
        }

        String recordBranch = (String) record.get(context.branchFieldName);
        return recordBranch == agencyName;
    }

    /**
     * @description Processes all agencies for a given record and generates shares
     * @param record The record to process
     * @param ownerId The owner ID of the record
     * @param context The sharing context
     * @param shareBuilder The share builder
     * @return List<SObject> List of share records
     */
    private List<SObject> processAgenciesForRecord(
        SObject record,
        Id ownerId,
        RI_SharingContext context,
        RI_IShareBuilder shareBuilder
    ) {
        List<SObject> shares = new List<SObject>();

        for (Id agencyId : context.agencyMemberAgencyMap.get(ownerId)) {
            Agency__c agency = context.agencyInfoMap.get(agencyId);
            if (agency == null) {
                Logger.error('RI_RetailOrFranchiseSharingStrategy.generateShares() - Agency not found: ' + agencyId);
                continue;
            }

            RI_SharingUtility.AMSharingMapsWrapper wrapper = context.agencyWiseWrapper.get(agencyId);
            if (wrapper == null) {
                Logger.error(
                    'RI_RetailOrFranchiseSharingStrategy.generateShares() - Wrapper not found for agency: ' + agencyId
                );
                continue;
            }

            if (isRetailOrFranchiseAgency(agency)) {
                shares.addAll(generateRetailOrFranchiseShares(record, ownerId, wrapper, shareBuilder));
            }
        }

        return shares;
    }

    /**
     * @description Generates the shares for the retail agencies
     * @param record The record to process
     * @param ownerId The owner ID
     * @param wrapper The sharing maps wrapper
     * @param shareBuilder The share builder
     * @return List<SObject> List of share records
     */
    private List<SObject> generateRetailOrFranchiseShares(
        SObject record,
        Id ownerId,
        RI_SharingUtility.AMSharingMapsWrapper wrapper,
        RI_IShareBuilder shareBuilder
    ) {
        List<SObject> shares = new List<SObject>();

        for (Id siblingUserId : wrapper.agencyMembersOfAgency) {
            if (
                siblingUserId != ownerId &&
                wrapper.agencyMemberRoleMap.get(siblingUserId) != RI_Agency_Member.AGENCY_MEMBER_ROLE_SUB_PRODUCER &&
                wrapper.isAgencyMemberActiveUser.get(siblingUserId) == true
            ) {
                shares.add(shareBuilder.buildShare(record.Id, siblingUserId, RI_SharingConfig.ACCESS_LEVEL_EDIT));
            }
        }

        return shares;
    }

    /**
     * @description Checks if the agency is a retail or franchise agency
     * @param agency The agency to check
     * @return Boolean True if the agency is a retail or franchise agency
     */
    private Boolean isRetailOrFranchiseAgency(Agency__c agency) {
        return agency.Agency_Type__c == RI_Agency_Member.AGENCY_MEMBER_TYPE_RETAIL ||
            agency.Agency_Type__c == RI_Agency_Member.AGENCY_MEMBER_TYPE_FRANCHISE;
    }
}
