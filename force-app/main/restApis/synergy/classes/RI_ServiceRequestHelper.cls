/**
 * @description       : Helper class for service request
 * @group             : Service Request
 */
public class RI_ServiceRequestHelper {
    /**
     * @description Service request type
     */
    @AuraEnabled
    public String serviceRequestType { get; set; }
    /**
     * @description Sub type
     */
    @AuraEnabled
    public String subType { get; set; }
    /**
     * @description Details
     */
    @AuraEnabled
    public String details { get; set; }
    /**
     * @description Policy id
     */
    @AuraEnabled
    public Id policyId { get; set; }
}
