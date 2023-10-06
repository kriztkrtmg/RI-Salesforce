public class CalloutServicesUtil {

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
        List<Property__c> properties = PropertySelector.getPropertyByIds(new List<Id>{quoteRequest.Property__c});
        Property__c propertyOnQuote;
        if (!properties.isEmpty()) {
            propertyOnQuote = properties[0];
        }
        Map<String, String> addressNode = new Map<String, String>();
        if(propertyOnQuote != null){
            addressNode.put('typeCode', 'MAILING_ADDRESS');
            addressNode.put('line1', propertyOnQuote.Property_Street__c);
            addressNode.put('city', propertyOnQuote.Property_City__c);
            addressNode.put('postalCode', propertyOnQuote.Property_Postal_Code__c);
            addressNode.put('stateOrProvinceCode', propertyOnQuote.Property_State__c);
            addressNode.put('county', propertyOnQuote.Property_County__c);
        }
        //UNKNOW-USAGE 
        /*else if (quoteRequest.Opportunity__c != null && quoteRequest.Opportunity__r.Primary_Contact__c != null) {
            addressNode.put('typeCode', 'MAILING_ADDRESS');
            addressNode.put('line1', quoteRequest.Opportunity__r.Primary_Contact__r.MailingStreet);
            addressNode.put('city', quoteRequest.Opportunity__r.Primary_Contact__r.MailingCity);
            addressNode.put('postalCode', quoteRequest.Opportunity__r.Primary_Contact__r.MailingPostalCode);
            addressNode.put('stateOrProvinceCode', quoteRequest.Opportunity__r.Primary_Contact__r.MailingStateCode);
            addressNode.put('county', quoteRequest.Opportunity__r.Primary_Contact__r.Mailing_County__c);
        }*/
        return addressNode;
    }

    public static Map<String, Object> buildStatusTransactionNode(Quote_Request__c quoteRequest){
        Map<String, Object> statusOfTransaction = new Map<String, Object>();
        statusOfTransaction.put('transactionId', quoteRequest.Id);
        statusOfTransaction.put('effectiveDate', RenegadeUtils.convertDateStringToEpochLong(String.valueOf(quoteRequest.Policy__r.VRNA__Effective_Date__c)));
        statusOfTransaction.put('businessPurposeTypeCode', 'NBQ');
        statusOfTransaction.put('lineOfBusiness', quoteRequest.Line_of_Business_Type__c);
        return statusOfTransaction;
    }
}
