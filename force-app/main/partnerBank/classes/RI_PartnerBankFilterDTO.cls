/**
 * @description       : Data Transfer Object for partner bank filter parameters
 * @author            : Sushant Babu Luitel
 * @group             :
 * @last modified on  : 06-24-2025
 * @last modified by  : Sushant Babu Luitel
 **/
public class RI_PartnerBankFilterDTO {
    @AuraEnabled
    public String searchTerm { get; set; }
    @AuraEnabled
    public Integer limitSize { get; set; }
    @AuraEnabled
    public Integer offsetSize { get; set; }
    @AuraEnabled
    public String[] partnerTypeFilter { get; set; }
    @AuraEnabled
    public String[] leadPotentialFilter { get; set; }
    @AuraEnabled
    public String stateFilter { get; set; }
    @AuraEnabled
    public String cityFilter { get; set; }
    @AuraEnabled
    public String zipCodeFilter { get; set; }
}
