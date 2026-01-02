/**
 * @description Result class for sharing operations
 * @author Sharing Framework
 * @group Sharing Framework
 */
public class RI_SharingResult {
    /**
     * @description Internal storage for hasErrors flag
     */
    private Boolean hasErrorsFlag = false;

    /**
     * @description The number of successful shares
     */
    public Integer successCount { get; set; }

    /**
     * @description The number of failed shares
     */
    public Integer failureCount { get; set; }

    /**
     * @description The total number of shares
     */
    public Integer totalCount { get; set; }

    /**
     * @description The error message
     */
    public String errorMessage { get; set; }

    /**
     * @description Whether the result has errors
     * @return Boolean True if the result has errors
     */
    public Boolean hasErrors {
        get {
            return hasErrorsFlag;
        }
    }

    /**
     * @description Marks the result as having errors
     */
    public void markAsHavingErrors() {
        this.hasErrorsFlag = true;
    }

    /**
     * @description Clears the error flag
     */
    public void clearErrors() {
        this.hasErrorsFlag = false;
    }

    /**
     * @description Constructor
     */
    public RI_SharingResult() {
        this.successCount = 0;
        this.failureCount = 0;
        this.totalCount = 0;
        this.hasErrorsFlag = false;
        this.errorMessage = null;
    }

    /**
     * @description Checks if the result is successful
     * @return Boolean True if the result is successful
     */
    public Boolean isSuccess() {
        return !hasErrors && failureCount == 0;
    }
}
