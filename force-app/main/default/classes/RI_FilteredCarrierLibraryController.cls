/**
 * @description       : Fetch carriers for agent view based on Carrier Attribute Object.
 * @author            : Sumee
 * @group             :
 * @last modified on  : 05-02-2025
 * @last modified by  : Sumee
 **/
@SuppressWarnings('PMD.ExcessiveParameterList, PMD.EmptyStatementBlock')
public with sharing class RI_FilteredCarrierLibraryController {
    /**
     * @description Retrieves a list of available carriers based on the risk state, policy type, and department.
     *              Filters carriers based on department qualifier, policy type, state, and rater availability.
     *              Returns a list of carriers with their attributes wrapped in CarrierAttributeWrapper objects.
     *
     * @param riskState The U.S. state in which the risk is located.
     * @param policyType The type of insurance policy (LOB) being evaluated.
     * @param department The department used to filter based on additional qualifiers.
     * @param raterAvailable Boolean flag indicating if rater availability should be considered.
     * @return List of CarrierAttributeWrapper objects that match the criteria.
     */
    @AuraEnabled
    public static List<CarrierAttributeWrapper> getAvailableCarriers(
        String riskState,
        String policyType,
        String department,
        Boolean raterAvailable
    ) {
        String departmentFilter = '%' + department + '%';
        validateCarrierAttributeAccess();

        List<Carrier_Attribute__c> carrierAttributes = [
            SELECT
                Id,
                Carrier__c,
                Carrier__r.Name,
                Carrier__r.Commission_Percentage__c,
                Carrier__r.Carrier_Portal_URL__c,
                Tags__c,
                Appointed_LOBs__c,
                State__c,
                Rating__c,
                Accepting_Appointment__c,
                Rater_Available__c,
                Commission_Percent__c,
                Promotions__c
            FROM Carrier_Attribute__c
            WHERE
                Tags__c LIKE :departmentFilter
                AND Appointed_LOBs__c = :policyType
                AND State__c = :riskState
                AND Rating__c != 'Not Accepting'
                AND Carrier__r.Agent_Visibility__c = TRUE
                AND Source__c = 'Renegade'
                AND (Rater_Available__c = :raterAvailable
                OR Rater_Available__c = FALSE)
            ORDER BY Rating__c DESC
        ];

        // Map to hold the Carrier_Attribute__c per Carrier__c
        Map<Id, Carrier_Attribute__c> uniqueCarriers = new Map<Id, Carrier_Attribute__c>();
        for (Carrier_Attribute__c ca : carrierAttributes) {
            Carrier_Attribute__c existing = uniqueCarriers.get(ca.Carrier__c);
            if (existing == null || (!existing.Rater_Available__c && ca.Rater_Available__c)) {
                uniqueCarriers.put(ca.Carrier__c, ca);
            }
        }

        List<CarrierAttributeWrapper> results = new List<CarrierAttributeWrapper>();

        // Iterate over the result and populate wrapper list
        for (Carrier_Attribute__c ca : uniqueCarriers.values()) {
            CarrierAttributeWrapper carrierWrapper = new CarrierAttributeWrapper();
            carrierWrapper.carrierId = ca.Carrier__c;
            carrierWrapper.carrierName = ca.Carrier__r?.Name;
            carrierWrapper.commissionStatement = ca.Carrier__r?.Commission_Percentage__c;
            carrierWrapper.commissionPercent = ca.Commission_Percent__c;
            carrierWrapper.carrierUrl = ca.Carrier__r?.Carrier_Portal_URL__c;
            carrierWrapper.newBusiness = ca.Rating__c;
            carrierWrapper.raterAvailable = ca.Rater_Available__c ? 'Yes' : 'No';
            carrierWrapper.promotions = ca.Promotions__c;
            results.add(carrierWrapper);
        }

        // System.debug(LoggingLevel.DEBUG, 'End: getAvailableCarriers');
        return results;
    }

    /**
     * @description Validates user access to Carrier_Attribute__c object and its fields.
     *              Ensures the current user has read access to the object and all required fields
     *              before executing SOQL queries. Throws SecurityException if access is denied.
     * @throws SecurityException when user lacks sufficient permissions to access the object or fields
     */
    private static void validateCarrierAttributeAccess() {
        if (!Schema.sObjectType.Carrier_Attribute__c.isAccessible()) {
            throw new SecurityException('Insufficient permissions to access Carrier Attribute records');
        }
        List<String> carrierAttributesFields = new List<String>{
            'Id',
            'Carrier__c',
            'Tags__c',
            'Appointed_LOBs__c',
            'State__c',
            'Rating__c',
            'Accepting_Appointment__c',
            'Rater_Available__c',
            'Commission_Percent__c',
            'Promotions__c',
            'Source__c'
        };

        List<String> accountFields = new List<String>{ 'Commission_Percentage__c', 'Carrier_Portal_URL__c', 'Name' };

        for (String fieldName : carrierAttributesFields) {
            if (!Schema.sObjectType.Carrier_Attribute__c.fields.getMap().get(fieldName).getDescribe().isAccessible()) {
                throw new SecurityException('Insufficient permissions to access Carrier Attribute field: ' + fieldName);
            }
        }

        for (String fieldName : accountFields) {
            if (!Schema.sObjectType.Account.fields.getMap().get(fieldName).getDescribe().isAccessible()) {
                throw new SecurityException('Insufficient permissions to access Account field: ' + fieldName);
            }
        }
    }

    /**
     * @description Wrapper class to transport carrier attribute data to the front-end.
     *              Contains all necessary carrier information for display and processing.
     */
    public class CarrierAttributeWrapper {
        @AuraEnabled
        public Id carrierId;
        @AuraEnabled
        public String carrierName;
        @AuraEnabled
        public String commissionStatement;
        @AuraEnabled
        public String commissionPercent;
        @AuraEnabled
        public String carrierUrl;
        @AuraEnabled
        public String carrierUrlLabel;
        @AuraEnabled
        public String newBusiness;
        @AuraEnabled
        public String raterAvailable;
        @AuraEnabled
        public String promotions;
        /**
         * @description Default constructor required for Lightning component serialization.
         */
        public CarrierAttributeWrapper() {
            // Default constructor - intentionally left blank for framework requirements
        }

        /**
         * @description Parameterized constructor for quick instantiation of carrier wrapper with all attributes.
         *
         * @param carrierId Id of the Carrier.
         * @param carrierName Name of the Carrier.
         * @param commissionStatement Commission percentage text.
         * @param commissionPercent Commission percent value.
         * @param carrierUrl Portal URL for the carrier.
         * @param newBusiness Rating information (new business acceptance).
         * @param raterAvailable String indicating if rater is available ('Yes' or 'No').
         * @param promotions String containing promotions information.
         */
        public CarrierAttributeWrapper(
            Id carrierId,
            String carrierName,
            String commissionStatement,
            String commissionPercent,
            String carrierUrl,
            String newBusiness,
            String raterAvailable,
            String promotions
        ) {
            this.carrierId = carrierId;
            this.carrierName = carrierName;
            this.commissionStatement = commissionStatement;
            this.commissionPercent = commissionPercent;
            this.carrierUrl = carrierUrl;
            this.newBusiness = newBusiness;
            this.raterAvailable = raterAvailable;
            this.promotions = promotions;
        }
    }
}
