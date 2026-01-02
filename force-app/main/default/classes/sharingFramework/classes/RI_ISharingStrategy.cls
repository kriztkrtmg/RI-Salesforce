/**
 * @description Interface for sharing strategies (Retail, Platform/Hive)
 * @author Sharing Framework
 * @group Sharing Framework
 */
public interface RI_ISharingStrategy {
    /**
     * @description Generates share records based on the sharing strategy
     * @param context The sharing context containing records and agency information
     * @param shareBuilder The share builder to use
     * @return List<SObject> List of share records to create
     */
    List<SObject> generateShares(RI_SharingContext context, RI_IShareBuilder shareBuilder);
}
