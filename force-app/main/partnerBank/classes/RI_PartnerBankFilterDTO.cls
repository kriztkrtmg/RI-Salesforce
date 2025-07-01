/**
 * @description       : Data Transfer Object for partner bank filter parameters
 * @author            : Sushant Babu Luitel
 * @group             :
 * @last modified on  : 06-24-2025
 * @last modified by  : Sushant Babu Luitel
 **/
public class RI_PartnerBankFilterDTO {
    /**
     * @description Search term for partner bank
     */
    @AuraEnabled
    public String searchTerm { get; set; }
    /**
     * @description Limit size for partner bank
     */
    @AuraEnabled
    public Integer limitSize { get; set; }
    /**
     * @description Offset size for partner bank
     */
    @AuraEnabled
    public Integer offsetSize { get; set; }
    /**
     * @description Partner type filter for partner bank
     */
    @AuraEnabled
    public String[] partnerTypeFilter { get; set; }
    /**
     * @description Lead potential filter for partner bank
     */
    @AuraEnabled
    public String[] leadPotentialFilter { get; set; }
    /**
     * @description State filter for partner bank
     */
    @AuraEnabled
    public String stateFilter { get; set; }
    /**
     * @description City filter for partner bank
     */
    @AuraEnabled
    public String cityFilter { get; set; }
    /**
     * @description Zip code filter for partner bank
     */
    @AuraEnabled
    public String zipCodeFilter { get; set; }
}
