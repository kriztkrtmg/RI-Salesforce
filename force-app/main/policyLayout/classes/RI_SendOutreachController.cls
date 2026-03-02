/**
 * @description Controller for Send Outreach modal: LOB options by department and prefill data.
 */
public with sharing class RI_SendOutreachController {
    private static final Map<String, List<LobOption>> DEPARTMENT_LOBS = new Map<String, List<LobOption>>{
        'Personal' => new List<LobOption>{
            new LobOption('HOME', 'Home'),
            new LobOption('AUTO', 'Auto'),
            new LobOption('FLOOD', 'Flood'),
            new LobOption('WIND', 'Wind'),
            new LobOption('UMBRELLA', 'Personal Umbrella'),
            new LobOption('MOTORCYCLE', 'Motorcycle'),
            new LobOption('RENTER', 'Renters'),
            new LobOption('PET', 'Pet Insurance'),
            new LobOption('CONDO', 'Condominium'),
            new LobOption('PERSONAL_ARTICLE_FLOATER', 'Personal Article Floater')
        },
        'Commercial' => new List<LobOption>{
            new LobOption('BUSINESS_OWNERS_POLICY', 'Business Owners'),
            new LobOption('GENERAL_LIABILITY', 'General Liability'),
            new LobOption('PROPERTY', 'Commercial Property'),
            new LobOption('ERRORS_AND_OMISSIONS', 'Errors And Omissions'),
            new LobOption('WORKERS_COMPENSATION', 'Worker\'s Compensation'),
            new LobOption('CYBER_LIABILITY', 'Commercial Cyber And Privacy Liability'),
            new LobOption('COMMERCIAL_UMBRELLA', 'Commercial Umbrella'),
            new LobOption('COMMERCIAL_AUTO', 'Business Automobile')
        },
        'Trucking' => new List<LobOption>{ new LobOption('TRUCKING', 'Trucking') }
    };

    /**
     * @description LOB option for dueling picklist (value = product type code, label = display name).
     */
    public class LobOption {
        @AuraEnabled
        public String value;
        @AuraEnabled
        public String label;
        public LobOption(String value, String label) {
            this.value = value;
            this.label = label;
        }
    }

    /**
     * @description Returns available LOB options for the given department (e.g. Personal, Commercial, Trucking).
     * Uses department to align with Policy VRNA__Department__c and Insurance Type on Outreach.
     */
    @AuraEnabled(cacheable=true)
    public static List<LobOption> getAvailableLobsForDepartment(String department) {
        if (String.isBlank(department)) {
            return new List<LobOption>();
        }
        List<LobOption> options = DEPARTMENT_LOBS.get(department);
        return options != null ? options : new List<LobOption>();
    }

    /**
     * @description Maps policy type display name (e.g. Homeowners) to LOB product code (e.g. HOME) for prefill.
     */
    @AuraEnabled(cacheable=true)
    public static String getLobCodeFromPolicyType(String policyType) {
        if (String.isBlank(policyType)) {
            return null;
        }
        return RI_LOBHelper.getProductType(policyType);
    }
}
