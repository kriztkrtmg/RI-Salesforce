/**
 * @description       : DTO class for bulk action results
 * @author            : Kishan
 * @group             : Policy Pipeline
 * @last modified on  : 09-24-2025
 * @last modified by  : Kishan
 **/

public class RI_BulkActionResult {
    /**
     * @description Indicates whether the bulk action was successful overall
     */
    @AuraEnabled
    public Boolean success { get; set; }

    /**
     * @description Summary message describing the result of the bulk action
     */
    @AuraEnabled
    public String message { get; set; }

    /**
     * @description Total number of policies selected for the bulk action
     */
    @AuraEnabled
    public Integer totalSelected { get; set; }

    /**
     * @description Number of policies that were successfully processed
     */
    @AuraEnabled
    public Integer successful { get; set; }

    /**
     * @description Number of policies that failed to process
     */
    @AuraEnabled
    public Integer failed { get; set; }

    /**
     * @description List of individual policy results with detailed success/failure information
     */
    @AuraEnabled
    public List<RI_PolicyResult> policyResults { get; set; }

    /**
     * @description List of system-level errors that occurred during processing
     */
    @AuraEnabled
    public List<String> errors { get; set; }

    /**
     * @description Default constructor that initializes all properties with default values
     */
    public RI_BulkActionResult() {
        this.success = false;
        this.message = '';
        this.totalSelected = 0;
        this.successful = 0;
        this.failed = 0;
        this.policyResults = new List<RI_PolicyResult>();
        this.errors = new List<String>();
    }

    /**
     * @description Constructor that initializes the result with success status and message
     * @param success Boolean indicating overall success
     * @param message Summary message for the result
     */
    public RI_BulkActionResult(Boolean success, String message) {
        this();
        this.success = success;
        this.message = message;
    }
}
