/**
 * @description Main service class for sharing operations
 * @author Sharing Framework
 * @group Sharing Framework
 */
@SuppressWarnings('PMD.ExcessiveParameterList')
public with sharing class RI_SharingService {
    /**
     * @description Shares records with agency members
     * @param records The list of records to share
     * @return RI_SharingResult The result of the sharing operation
     */
    public static RI_SharingResult shareRecordsWithAgencyMembers(List<SObject> records) {
        if (records == null || records.isEmpty()) {
            Logger.info('RI_SharingService.shareRecordsWithAgencyMembers() - No records to process');
            return new RI_SharingResult();
        }

        try {
            String objectType = RI_SharingFactory.getObjectType(records[0]);
            Logger.info(
                'RI_SharingService.shareRecordsWithAgencyMembers() - Processing ' +
                    records.size() +
                    ' ' +
                    objectType +
                    ' records'
            );

            RI_SharingContext context = buildSharingContext(records, objectType);
            if (context.ownerIds.isEmpty()) {
                Logger.info('RI_SharingService.shareRecordsWithAgencyMembers() - No owner IDs found');
                return new RI_SharingResult();
            }

            RI_IShareBuilder shareBuilder = RI_SharingFactory.createShareBuilder(objectType);
            List<SObject> allShares = generateSharesForRecords(records, context, shareBuilder);

            if (!allShares.isEmpty()) {
                return RI_ShareRecordInserter.insertShares(allShares);
            }

            return new RI_SharingResult();
        } catch (Exception e) {
            Logger.error(
                'RI_SharingService.shareRecordsWithAgencyMembers() - Error: ' +
                    e.getMessage() +
                    ', Stack Trace: ' +
                    e.getStackTraceString()
            );
            throw e;
        }
    }

    /**
     * @description Generates shares for all records
     * @param records The list of records to process
     * @param context The sharing context
     * @param shareBuilder The share builder
     * @return List<SObject> The list of all shares
     */
    private static List<SObject> generateSharesForRecords(
        List<SObject> records,
        RI_SharingContext context,
        RI_IShareBuilder shareBuilder
    ) {
        List<SObject> allShares = new List<SObject>();

        for (SObject record : records) {
            Id ownerId = (Id) record.get('OwnerId');
            if (ownerId == null || !context.agencyMemberAgencyMap.containsKey(ownerId)) {
                continue;
            }

            List<SObject> recordShares = generateSharesForRecord(record, ownerId, context, shareBuilder);
            allShares.addAll(recordShares);
        }

        return allShares;
    }

    /**
     * @description Generates shares for a single record
     * @param record The record to process
     * @param ownerId The owner ID of the record
     * @param context The sharing context
     * @param shareBuilder The share builder
     * @return List<SObject> The list of shares for this record
     */
    private static List<SObject> generateSharesForRecord(
        SObject record,
        Id ownerId,
        RI_SharingContext context,
        RI_IShareBuilder shareBuilder
    ) {
        List<SObject> recordShares = new List<SObject>();
        Set<Id> agencyIds = context.agencyMemberAgencyMap.get(ownerId);

        for (Id agencyId : agencyIds) {
            List<SObject> agencyShares = generateSharesForAgency(record, ownerId, agencyId, context, shareBuilder);
            recordShares.addAll(agencyShares);
        }

        return recordShares;
    }

    /**
     * @description Generates shares for a record and agency combination
     * @param record The record to process
     * @param ownerId The owner ID of the record
     * @param agencyId The agency ID
     * @param context The sharing context
     * @param shareBuilder The share builder
     * @return List<SObject> The list of shares for this record and agency
     */
    private static List<SObject> generateSharesForAgency(
        SObject record,
        Id ownerId,
        Id agencyId,
        RI_SharingContext context,
        RI_IShareBuilder shareBuilder
    ) {
        Agency__c agency = context.agencyInfoMap.get(agencyId);
        if (agency == null) {
            return new List<SObject>();
        }

        RI_SharingUtility.AMSharingMapsWrapper wrapper = context.agencyWiseWrapper.get(agencyId);
        if (wrapper == null) {
            return new List<SObject>();
        }

        String branchValue = getBranchValue(record, context.branchFieldName);
        RI_ISharingStrategy strategy = RI_SharingFactory.createSharingStrategy(
            agency.Agency_Type__c,
            agency.Name,
            branchValue
        );

        RI_SharingContext recordContext = createRecordContext(record, ownerId, agencyId, agency, wrapper, context);

        return strategy.generateShares(recordContext, shareBuilder);
    }

    /**
     * @description Creates a record context for a single record and agency
     * @param record The record
     * @param ownerId The owner ID
     * @param agencyId The agency ID
     * @param agency The agency information
     * @param wrapper The sharing maps wrapper
     * @param context The base sharing context
     * @return RI_SharingContext The record context
     */
    private static RI_SharingContext createRecordContext(
        SObject record,
        Id ownerId,
        Id agencyId,
        Agency__c agency,
        RI_SharingUtility.AMSharingMapsWrapper wrapper,
        RI_SharingContext context
    ) {
        String branchValue = getBranchValue(record, context.branchFieldName);
        RI_SharingContext recordContext = new RI_SharingContext();
        recordContext.records = new List<SObject>{ record };
        recordContext.agencyMemberAgencyMap = new Map<Id, Set<Id>>{ ownerId => new Set<Id>{ agencyId } };
        recordContext.agencyInfoMap = new Map<Id, Agency__c>{ agencyId => agency };
        recordContext.agencyWiseWrapper = new Map<Id, RI_SharingUtility.AMSharingMapsWrapper>{ agencyId => wrapper };
        recordContext.ownerIds = new Set<Id>{ ownerId };
        recordContext.objectType = context.objectType;
        recordContext.branchFieldName = context.branchFieldName;
        recordContext.branchValue = branchValue;
        return recordContext;
    }

    /**
     * @description Builds the sharing context
     * @param records The list of records to share
     * @param objectType The object type of the records
     * @return RI_SharingContext The sharing context
     */
    private static RI_SharingContext buildSharingContext(List<SObject> records, String objectType) {
        RI_SharingContext context = new RI_SharingContext();
        context.records = records;
        context.objectType = objectType;
        context.branchFieldName = RI_SharingConfig.getBranchFieldName(objectType);

        // Collect owner IDs
        for (SObject record : records) {
            Id ownerId = (Id) record.get('OwnerId');
            if (ownerId != null) {
                context.ownerIds.add(ownerId);
            }
        }

        // Get agency member agency map
        context.agencyMemberAgencyMap = RI_SharingUtility.getAgencyMemberAgencyMap(context.ownerIds);

        // Get all agency IDs
        Set<Id> allAgencyIds = RI_SharingUtility.getAllAgencyIds(context.agencyMemberAgencyMap);

        // Get agency info
        context.agencyInfoMap = RI_SharingUtility.getAgencyInfoForAgencies(allAgencyIds);

        // Get agency wise wrapper
        context.agencyWiseWrapper = RI_SharingUtility.getAgencyWiseAMSharingMapsWrapper(allAgencyIds);

        return context;
    }

    /**
     * @description Gets the branch value from the record
     * @param record The record to get the branch value from
     * @param branchFieldName The name of the branch field
     * @return String The branch value
     */
    private static String getBranchValue(SObject record, String branchFieldName) {
        if (String.isBlank(branchFieldName)) {
            return null;
        }
        return (String) record.get(branchFieldName);
    }
}
