/**
 * @description Abstract batch class for sharing operations using template method pattern
 * @author Sharing Framework
 * @group Sharing Framework
 */
public abstract class RI_AbstractSharingBatch implements Database.Batchable<SObject> {
    /**
     * @description The agency ID
     */
    protected Id agencyId;

    /**
     * @description The agency type
     */
    protected String agencyType;

    /**
     * @description The agency name
     */
    protected String agencyName;

    /**
     * @description The sharing maps
     */
    protected RI_SharingUtility.AMSharingMapsWrapper sharingMaps;

    /**
     * @description The share builder
     */
    protected RI_IShareBuilder shareBuilder;

    /**
     * @description Constructor
     * @param agencyId The agency ID
     */
    public RI_AbstractSharingBatch(Id agencyId) {
        try {
            Logger.info(this.getClassName() + '() - Initializing batch for Agency ID: ' + agencyId);
            this.agencyId = agencyId;
            this.sharingMaps = RI_SharingUtility.getSharingMaps(RI_SharingUtility.getAgencyMembersOfAgency(agencyId));

            Agency__c agency = [SELECT Name, Agency_Type__c FROM Agency__c WHERE Id = :agencyId LIMIT 1];
            this.agencyType = agency.Agency_Type__c;
            this.agencyName = agency.Name;
            this.shareBuilder = createShareBuilder();

            Logger.info(
                this.getClassName() +
                    '() - Initialized. Agency: ' +
                    this.agencyName +
                    ', Type: ' +
                    this.agencyType +
                    ', Members: ' +
                    this.sharingMaps.agencyMembersOfAgency.size()
            );
        } catch (Exception e) {
            Logger.error(
                this.getClassName() +
                    '() - Failed to initialize. Agency ID: ' +
                    agencyId +
                    '. Error: ' +
                    e.getMessage() +
                    ', Stack Trace: ' +
                    e.getStackTraceString()
            );
            throw e;
        }
    }

    /**
     * @description Template method - subclasses implement to provide query locator
     * @param bc The batchable context
     * @return Database.QueryLocator The query locator
     */
    public Database.QueryLocator start(Database.BatchableContext bc) {
        try {
            Logger.info(
                this.getClassName() +
                    '.start() - Starting batch. Job ID: ' +
                    bc.getJobId() +
                    ', Agency: ' +
                    agencyName +
                    ', Type: ' +
                    agencyType
            );
            return buildQueryLocator();
        } catch (Exception e) {
            Logger.error(
                this.getClassName() +
                    '.start() - Failed to start batch. Error: ' +
                    e.getMessage() +
                    ', Stack Trace: ' +
                    e.getStackTraceString()
            );
            throw e;
        }
    }

    /**
     * @description Template method - subclasses implement to build query locator
     * @return Database.QueryLocator The query locator
     */
    protected abstract Database.QueryLocator buildQueryLocator();

    /**
     * @description Template method - executes batch processing
     * @param bc The batchable context
     * @param scope The list of records to process
     */
    public void execute(Database.BatchableContext bc, List<SObject> scope) {
        try {
            Logger.info(
                this.getClassName() +
                    '.execute() - Processing batch. Job ID: ' +
                    bc.getJobId() +
                    ', Records: ' +
                    scope.size()
            );

            List<SObject> shares = generateShares(scope);

            if (!shares.isEmpty()) {
                Logger.info(this.getClassName() + '.execute() - Generated ' + shares.size() + ' shares');
                RI_ShareRecordInserter.insertShares(shares);
            }

            Logger.saveLog();
        } catch (Exception e) {
            Logger.error(
                this.getClassName() +
                    '.execute() - Failed to execute batch. Error: ' +
                    e.getMessage() +
                    ', Stack Trace: ' +
                    e.getStackTraceString()
            );
            Logger.saveLog();
            throw e;
        }
    }

    /**
     * @description Template method - subclasses implement to generate shares
     * @param scope The list of records
     * @return List<SObject> The list of share records
     */
    protected abstract List<SObject> generateShares(List<SObject> scope);

    /**
     * @description Template method - subclasses implement to create share builder
     * @return RI_IShareBuilder The share builder
     */
    protected abstract RI_IShareBuilder createShareBuilder();

    /**
     * @description Template method - finish method
     * @param bc The batchable context
     */
    public void finish(Database.BatchableContext bc) {
        try {
            Logger.info(
                this.getClassName() +
                    '.finish() - Batch completed. Job ID: ' +
                    bc.getJobId() +
                    ', Agency ID: ' +
                    agencyId
            );
            Logger.saveLog();
        } catch (Exception e) {
            Logger.error(
                this.getClassName() +
                    '.finish() - Error during finish. Error: ' +
                    e.getMessage() +
                    ', Stack Trace: ' +
                    e.getStackTraceString()
            );
            Logger.saveLog();
        }
    }

    /**
     * @description Gets the class name for logging
     * @return String The class name
     */
    protected virtual String getClassName() {
        return String.valueOf(this).split(':')[0];
    }
}
