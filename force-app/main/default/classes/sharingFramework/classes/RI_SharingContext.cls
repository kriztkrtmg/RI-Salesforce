/**
 * @description Context class that holds all data needed for sharing operations
 * @author Sharing Framework
 * @group Sharing Framework
 */
public class RI_SharingContext {
    /**
     * @description The list of records to share
     */
    public List<SObject> records { get; set; }

    /**
     * @description The map of agency member IDs to agency IDs
     */
    public Map<Id, Set<Id>> agencyMemberAgencyMap { get; set; }

    /**
     * @description The map of agency IDs to agency information
     */
    public Map<Id, Agency__c> agencyInfoMap { get; set; }

    /**
     * @description The map of agency IDs to sharing maps wrapper
     */
    public Map<Id, RI_SharingUtility.AMSharingMapsWrapper> agencyWiseWrapper { get; set; }

    /**
     * @description The set of owner IDs
     */
    public Set<Id> ownerIds { get; set; }

    /**
     * @description The object type
     */
    public String objectType { get; set; }

    /**
     * @description The branch field name
     */
    public String branchFieldName { get; set; }

    /**
     * @description The branch value
     */
    public String branchValue { get; set; }

    /**
     * @description Constructor
     */
    public RI_SharingContext() {
        this.records = new List<SObject>();
        this.agencyMemberAgencyMap = new Map<Id, Set<Id>>();
        this.agencyInfoMap = new Map<Id, Agency__c>();
        this.agencyWiseWrapper = new Map<Id, RI_SharingUtility.AMSharingMapsWrapper>();
        this.ownerIds = new Set<Id>();
    }

    /**
     * @description Gets the owner ID field name for the object type
     * @return String The owner ID field name
     */
    public String getOwnerFieldName() {
        return 'OwnerId';
    }

    /**
     * @description Gets the owner ID for a record
     * @param record The record
     * @return Id The owner ID
     */
    public Id getOwnerId(SObject record) {
        return (Id) record.get(getOwnerFieldName());
    }

    /**
     * @description Creates a copy of the context
     * @return RI_SharingContext A new context instance
     */
    public RI_SharingContext copy() {
        RI_SharingContext copy = new RI_SharingContext();
        copy.records = this.records;
        copy.agencyMemberAgencyMap = this.agencyMemberAgencyMap;
        copy.agencyInfoMap = this.agencyInfoMap;
        copy.agencyWiseWrapper = this.agencyWiseWrapper;
        copy.ownerIds = this.ownerIds;
        copy.objectType = this.objectType;
        copy.branchFieldName = this.branchFieldName;
        copy.branchValue = this.branchValue;
        return copy;
    }
}
