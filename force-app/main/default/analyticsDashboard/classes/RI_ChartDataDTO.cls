/**
 * Data Transfer Object for Chart Data
 * Used to transfer aggregated data from Apex to LWC components
 */
public class RI_ChartDataDTO {
    @AuraEnabled
    public String branch { get; set; }

    @AuraEnabled
    public String category { get; set; }

    @AuraEnabled
    public String department { get; set; }

    @AuraEnabled
    public Decimal value { get; set; }

    @AuraEnabled
    public Decimal percentage { get; set; }

    // Constructor for basic data
    public RI_ChartDataDTO(String branch, String category, Decimal value) {
        this.branch = branch;
        this.category = category;
        this.value = value;
    }

    // Constructor for department data
    public RI_ChartDataDTO(String branch, String category, String department, Decimal value) {
        this.branch = branch;
        this.category = category;
        this.department = department;
        this.value = value;
    }

    // Constructor for percentage data
    public RI_ChartDataDTO(String branch, String category, Decimal value, Decimal percentage) {
        this.branch = branch;
        this.category = category;
        this.value = value;
        this.percentage = percentage;
    }
}
