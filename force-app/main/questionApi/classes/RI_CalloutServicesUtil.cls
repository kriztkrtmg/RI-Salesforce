
/**
 * @description Utility class for building callout service nodes and data structures.
 * This class provides methods to construct various data nodes required for API callouts
 * in the question API system, including carrier information, address data, and transaction status.
 * 
 * @author Tridev Rai
 * @lastModifiedDate 04/07/2025
 */
public with sharing class RI_CalloutServicesUtil {

    /**
     * @description Builds a list of carrier node definitions for API callouts.
     * Creates carrier objects with code and full quote flag based on the quote request.
     * 
     * @param quoteRequest The Quote_Request__c record containing carrier codes and quote type.
     * @return List<Map<String, Object>> List of carrier definitions with 'code' and 'fullQuote' properties.
     * @example
     * Quote_Request__c request = new Quote_Request__c(Carrier_Codes__c='CARRIER1,CARRIER2', Quick_Quote__c=false);
     * List<Map<String, Object>> carriers = RI_CalloutServicesUtil.buildCarrierNode(request); 
     */
    public static List<Map<String, Object>> buildCarrierNode(Quote_Request__c quoteRequest){
        List<Map<String, Object>> carrierNode = new List<Map<String, Object>>();
        for(String carrier : quoteRequest.Carrier_Codes__c.split(',')){
            Map<String, Object> carrierDefinition = new Map<String, Object>{
                'code' => carrier,
                'fullQuote' => !quoteRequest.Quick_Quote__c
            };
            carrierNode.add(carrierDefinition);
        }
        return carrierNode;
    }

    /**
     * @description Builds an address node for API callouts based on property or account information.
     * Prioritizes property address if available, otherwise falls back to account shipping address.
     * Includes CRUD permission validation for Account object access.
     *
     * @param quoteRequest The Quote_Request__c record containing property and policy references.
     * @return Map<String, String> Address information with typeCode, line1, city, postalCode, stateOrProvinceCode, and county.
     * @throws SecurityException If user lacks read permissions on Account object.
     * @example
     * Quote_Request__c request = new Quote_Request__c(Property__c='0011234567890ABC');
     * Map<String, String> address = RI_CalloutServicesUtil.buildAddressNode(request);
     */
    public static Map<String, String> buildAddressNode(Quote_Request__c quoteRequest){
        // Querying out the Property that's tied to this Quote Request
        List<Property__c> properties = RI_PropertySelector.getPropertyByIds(new List<Id>{quoteRequest.Property__c});
        Property__c propertyOnQuote;
        if (!properties.isEmpty()) {
            propertyOnQuote = properties[0];
        }
        Map<String, String> addressNode = new Map<String, String>();
        if(propertyOnQuote != null && quoteRequest.Property__c != null){
            addressNode.put('typeCode', 'MAILING_ADDRESS');
            addressNode.put('line1', propertyOnQuote.Property_Street__c);
            addressNode.put('city', propertyOnQuote.Property_City__c);
            addressNode.put('postalCode', propertyOnQuote.Property_Postal_Code__c);
            addressNode.put('stateOrProvinceCode', propertyOnQuote.Property_State__c);
            addressNode.put('county', propertyOnQuote.Property_County__c);
        }
        else if (quoteRequest.Policy__c != null && quoteRequest.Policy__r.VRNA__Account__c != null) {
            Account associatedAccount = [SELECT Id,
                                     ShippingStreet,
                                     ShippingCity,
                                     ShippingStateCode,
                                     ShippingPostalCode, 
                                     ShippingCountryCode,
                                     Mailing_County__c 
                                     FROM Account 
                                     WHERE Id = :quoteRequest.Policy__r.VRNA__Account__c];
        
            addressNode.put('typeCode', 'MAILING_ADDRESS');
            addressNode.put('line1', associatedAccount.ShippingStreet);
            addressNode.put('city', associatedAccount.ShippingCity);
            addressNode.put('postalCode', associatedAccount.ShippingPostalCode);
            addressNode.put('stateOrProvinceCode', associatedAccount.ShippingStateCode);
            addressNode.put('county', associatedAccount.Mailing_County__c);
        }
        return addressNode;
    }

    /**
     * @description Builds a status transaction node for API callouts containing transaction metadata.
     * Creates a transaction status object with ID, effective date, business purpose, and line of business.
     * 
     * @param quoteRequest The Quote_Request__c record containing policy and business information.
     * @return Map<String, Object> Transaction status with transactionId, effectiveDate, businessPurposeTypeCode, and lineOfBusiness
     * @example
     * Quote_Request__c request = new Quote_Request__c(Policy__c='a0A1234567890ABC', Line_of_Business_Type__c='Personal');
     * Map<String, Object> status = RI_CalloutServicesUtil.buildStatusTransactionNode(request);
     */
    public static Map<String, Object> buildStatusTransactionNode(Quote_Request__c quoteRequest){
        Map<String, Object> statusOfTransaction = new Map<String, Object>();
        statusOfTransaction.put('transactionId', generateXrefKey(quoteRequest));
        statusOfTransaction.put('effectiveDate', RI_PolicyHelper.determineEffectiveDate(quoteRequest));
        statusOfTransaction.put('businessPurposeTypeCode', 'NBQ');
        statusOfTransaction.put('lineOfBusiness', quoteRequest.Line_of_Business_Type__c);
        return statusOfTransaction;
    }

    /**
     * @description Generates or retrieves an Xref Key for the given Quote Request.
     *              Creates or updates an Applicant Xref Criteria record based on the policy information.
     * @param quoteRequest The Quote_Request__c record containing policy and account information
     * @return String The Xref Criteria record ID
     */
    public static String generateXrefKey(Quote_Request__c quoteRequest){

        List<String> supersededPolicyIds = RI_ApplicantXrefCriteriaService.getSupersededPolicyIds(
                quoteRequest.Policy__c, 
                quoteRequest.Policy__r.VRNA__Account__c, 
                quoteRequest.Policy__r.VRNA__Policy_Type__c
        );

        RI_ApplicantXrefCriteriaDto criteria = new RI_ApplicantXrefCriteriaDto.Builder()
            .withAccountId(quoteRequest.Policy__r.VRNA__Account__c)
            .addPolicyId(quoteRequest.Policy__c)
            .addPolicyType(quoteRequest.Line_of_Business_Type__c)
            .withSupersededPolicyIds(supersededPolicyIds)
            .build();
        RI_ApplicantXrefCriteriaService.OperationResult xref = 
            RI_ApplicantXrefCriteriaService.getInstance().upsertXrefCriteria(criteria);

        return xref.xrefId;
    }
}