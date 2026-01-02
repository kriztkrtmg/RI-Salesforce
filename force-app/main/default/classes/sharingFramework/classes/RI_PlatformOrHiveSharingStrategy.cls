/**
 * @description Sharing strategy for Platform and Hive agencies
 * @author Ranjan Koirala
 * @group Sharing Framework
 */
@SuppressWarnings('PMD.ExcessiveParameterList')
public class RI_PlatformOrHiveSharingStrategy implements RI_ISharingStrategy {
    /**
     * @description Generates share records based on the sharing strategy
     * @param context The sharing context
     * @param shareBuilder The share builder
     * @return List<SObject> List of share records
     */
    public List<SObject> generateShares(RI_SharingContext context, RI_IShareBuilder shareBuilder) {
        List<SObject> shares = new List<SObject>();

        for (SObject record : context.records) {
            Id ownerId = context.getOwnerId(record);

            if (!shouldProcessRecord(record, context, ownerId)) {
                continue;
            }

            shares.addAll(processRecordForAgencies(record, ownerId, context, shareBuilder));
        }

        return shares;
    }

    /**
     * @description Checks if the record should be processed for the agencies
     * @param record The record to check
     * @param context The sharing context
     * @param ownerId The owner ID
     * @return Boolean True if the record should be processed for the agencies
     */
    private Boolean shouldProcessRecord(SObject record, RI_SharingContext context, Id ownerId) {
        // Validate branch is Platform
        if (String.isNotBlank(context.branchFieldName)) {
            String recordBranch = (String) record.get(context.branchFieldName);
            if (recordBranch != RI_SharingConfig.BRANCH_VALUE_PLATFORM) {
                return false;
            }
        }

        return context.agencyMemberAgencyMap.containsKey(ownerId);
    }

    /**
     * @description Processes the record for the agencies
     * @param record The record to process
     * @param ownerId The owner ID
     * @param context The sharing context
     * @param shareBuilder The share builder
     * @return List<SObject> List of share records
     */
    private List<SObject> processRecordForAgencies(
        SObject record,
        Id ownerId,
        RI_SharingContext context,
        RI_IShareBuilder shareBuilder
    ) {
        List<SObject> shares = new List<SObject>();

        for (Id agencyId : context.agencyMemberAgencyMap.get(ownerId)) {
            Agency__c agency = context.agencyInfoMap.get(agencyId);
            if (agency == null || !isPlatformOrHiveAgency(agency)) {
                if (agency == null) {
                    Logger.error(
                        'RI_PlatformOrHiveSharingStrategy.processRecordForAgencies() - Agency not found: ' + agencyId
                    );
                }
                continue;
            }

            RI_SharingUtility.AMSharingMapsWrapper wrapper = context.agencyWiseWrapper.get(agencyId);
            if (wrapper == null) {
                Logger.error(
                    'RI_PlatformOrHiveSharingStrategy.processRecordForAgencies() - Wrapper not found for agency: ' +
                    agencyId
                );
                continue;
            }

            shares.addAll(generatePlatformOrHiveShares(record, ownerId, wrapper, shareBuilder));
        }

        return shares;
    }

    /**
     * @description Generates the shares for the platform and hive agencies
     * @param record The record to process
     * @param ownerId The owner ID
     * @param wrapper The sharing maps wrapper
     * @param shareBuilder The share builder
     * @return List<SObject> List of share records
     */
    private List<SObject> generatePlatformOrHiveShares(
        SObject record,
        Id ownerId,
        RI_SharingUtility.AMSharingMapsWrapper wrapper,
        RI_IShareBuilder shareBuilder
    ) {
        List<SObject> shares = new List<SObject>();
        Set<Id> sharingCreatedForIds = new Set<Id>();

        // Share with agency managers
        for (Id agencyManagerId : wrapper.agencyMembersWithManagersRoles) {
            if (ownerId != agencyManagerId && wrapper.isAgencyMemberActiveUser.get(agencyManagerId) == true) {
                shares.add(shareBuilder.buildShare(record.Id, agencyManagerId, RI_SharingConfig.ACCESS_LEVEL_EDIT));
                sharingCreatedForIds.add(agencyManagerId);
            }
        }

        // Share with producer if owner is a sub-producer
        Id producerId = wrapper.subProducerProducerIdMap.get(ownerId);
        if (
            producerId != null &&
            !sharingCreatedForIds.contains(producerId) &&
            wrapper.isAgencyMemberActiveUser.get(producerId) == true
        ) {
            shares.add(shareBuilder.buildShare(record.Id, producerId, RI_SharingConfig.ACCESS_LEVEL_EDIT));
        }

        return shares;
    }

    /**
     * @description Checks if the agency is a platform or hive agency
     * @param agency The agency to check
     * @return Boolean True if the agency is a platform or hive agency
     */
    private Boolean isPlatformOrHiveAgency(Agency__c agency) {
        return agency.Agency_Type__c == RI_Agency_Member.AGENCY_MEMBER_TYPE_HIVE ||
            agency.Agency_Type__c == RI_Agency_Member.AGENCY_MEMBER_TYPE_PLATFORM;
    }
}
