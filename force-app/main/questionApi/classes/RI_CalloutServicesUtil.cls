public with sharing class RI_CalloutServicesUtil {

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
                                     Mailing_County__c FROM Account WHERE Id=:quoteRequest.Policy__r.VRNA__Account__c];
        
            addressNode.put('typeCode', 'MAILING_ADDRESS');
            addressNode.put('line1', associatedAccount.ShippingStreet);
            addressNode.put('city', associatedAccount.ShippingCity);
            addressNode.put('postalCode', associatedAccount.ShippingPostalCode);
            addressNode.put('stateOrProvinceCode', associatedAccount.ShippingStateCode);
            addressNode.put('county', associatedAccount.Mailing_County__c);
        }
        return addressNode;
    }

    public static Map<String, Object> buildStatusTransactionNode(Quote_Request__c quoteRequest){
        Map<String, Object> statusOfTransaction = new Map<String, Object>();
        statusOfTransaction.put('transactionId', quoteRequest.Id);
        statusOfTransaction.put('effectiveDate', determineEffectiveDate(quoteRequest));
        statusOfTransaction.put('businessPurposeTypeCode', 'NBQ');
        statusOfTransaction.put('lineOfBusiness', quoteRequest.Line_of_Business_Type__c);
        return statusOfTransaction;
    }

    public static Long determineEffectiveDate(Quote_Request__c quoteRequest){
        Long actualEffectiveDate = RI_Utils.convertDateStringToEpochLong(String.valueOf(quoteRequest.Policy__r.VRNA__Effective_Date__c));
        if(RI_Utils.isEpochDateInPast(actualEffectiveDate)){
            System.debug('Updating the effective date in Policy to now as it is in past');
            RI_QuotingController.savePolicyEffectiveDate(quoteRequest.Policy__c, DateTime.now());
            System.debug('Effective Date is in Past Defaulting to Now for transactionId '+ quoteRequest.Id);
            return RI_Utils.epochLongNow(); 
        }
        return actualEffectiveDate;
    }
}