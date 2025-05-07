/**
 * @description       : Fetch carriers for agent view based on Carrier Attribute Object.
 * @author            : Sumee
 * @group             :
 * @last modified on  : 05-02-2025
 * @last modified by  : Sumee
 **/
@SuppressWarnings('PMD.ApexCRUDViolation, PMD.ExcessiveParameterList, PMD.EmptyStatementBlock')
public with sharing class RI_FilteredCarrierLibraryController {

    /**
     * Retrieves a list of available carriers based on the risk state, policy type, and department.
     *
     * @param riskState The U.S. state in which the risk is located.
     * @param policyType The type of insurance policy (LOB) being evaluated.
     * @param department The department used to filter based on additional qualifiers.
     * @return List of CarrierAttributeWrapper objects that match the criteria.
     */
    @AuraEnabled
    public static List<CarrierAttributeWrapper> getAvailableCarriers(
        String riskState,
        String policyType,
        String department
    ) {
        System.debug(LoggingLevel.DEBUG, 'Start: getAvailableCarriers');

        List<Carrier_Attribute__c> carrierAttributes = [
            SELECT
                Id,
                Carrier__c,
                Carrier__r.Name,
                Carrier__r.Commission_Percentage__c,
                Carrier__r.Carrier_Portal_URL__c,
                Additional_Qualifier_c__c,
                Appointed_LOBs__c,
                State__c,
                Rating__c,
                Accepting_Appointments__c
            FROM Carrier_Attribute__c
            WHERE
                Additional_Qualifier_c__c LIKE :department
                AND Appointed_LOBs__c = :policyType
                AND State__c = :riskState
        ];

        List<CarrierAttributeWrapper> results = new List<CarrierAttributeWrapper>();

        // Iterate over the result and populate wrapper list
        for (Carrier_Attribute__c ca : carrierAttributes) {
            CarrierAttributeWrapper carrierWrapper = new CarrierAttributeWrapper();
            carrierWrapper.carrierId = ca.Carrier__c;
            carrierWrapper.carrierName = ca.Carrier__r?.Name;
            carrierWrapper.commissionStatement = ca.Carrier__r?.Commission_Percentage__c;
            carrierWrapper.carrierUrl = ca.Carrier__r?.Carrier_Portal_URL__c;
            carrierWrapper.newBusiness = ca.Rating__c;

            results.add(carrierWrapper);
        }

        System.debug(LoggingLevel.DEBUG, 'End: getAvailableCarriers');
        return results;
    }

    /**
     * Wrapper class to transport carrier attribute data to the front-end.
     */
    public class CarrierAttributeWrapper {
        @AuraEnabled public Id carrierId;
        @AuraEnabled public String carrierName;
        @AuraEnabled public String commissionStatement;
        @AuraEnabled public String carrierUrl;
        @AuraEnabled public String carrierUrlLabel;
        @AuraEnabled public String newBusiness;

        /**
          * Default constructor required for Lightning component serialization.
         */
        public CarrierAttributeWrapper() {
            // Default constructor - intentionally left blank for framework requirements
        }

        /**
         * Parameterized constructor for quick instantiation.
         *
         * @param carrierId Id of the Carrier.
         * @param carrierName Name of the Carrier.
         * @param commissionStatement Commission percentage text.
         * @param carrierUrl Portal URL for the carrier.
         * @param newBusiness Rating information (new business acceptance).
         */
        public CarrierAttributeWrapper(
            Id carrierId,
            String carrierName,
            String commissionStatement,
            String carrierUrl,
            String newBusiness
        ) {
            this.carrierId = carrierId;
            this.carrierName = carrierName;
            this.commissionStatement = commissionStatement;
            this.carrierUrl = carrierUrl;
            this.newBusiness = newBusiness;
        }
    }
}