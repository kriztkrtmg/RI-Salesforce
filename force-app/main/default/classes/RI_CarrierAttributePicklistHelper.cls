public with sharing class RI_CarrierAttributePicklistHelper{
     /**
     * @description Method to get list of allowed state values from the Carrier_Attribute__c object
     * @return list
     */
    @AuraEnabled(cacheable = true)
    public static List<String> getStatePicklistValues() {
        return getPicklistValuesWithAll(Carrier_Attribute__c.State__c.getDescribe());
    }

    /**
     * @description Method to get list of allowed LOB values from the Carrier_Attribute__c object
     * @return list
     */
    @AuraEnabled(cacheable = true)
    public static List<String> getLobPicklistValues() {
        return getPicklistValuesWithAll(Carrier_Attribute__c.Appointed_LOBs__c.getDescribe());
    }


    /**
     * @description Method to get list of allowed sub LOB values from the Carrier_Attribute__c object
     * @param selected Sub LOB
     * @return list
     */
    @AuraEnabled(cacheable = true)
    public static List<String> getSubLobPicklistValues(String lobValue){
        if (!Schema.sObjectType.Carrier_Attribute__c.isAccessible()) {
            throw new AuraHandledException('You don\'t have permission to access Carrier Attribute records.');
        }

        Set<String> picklistValues = new Set<String>{'All'};
        
        picklistValues.add('All');
        if (lobValue != null && lobValue != 'All') {
            String escapedLobValue = String.escapeSingleQuotes(lobValue);
            for (Carrier_Attribute__c subLob : [SELECT Sub_LOBs__c
                                                FROM Carrier_Attribute__c
                                                WHERE Appointed_LOBs__c = :escapedLobValue
                                                AND Source__c = 'Renegade']) {
                if (String.isNotBlank(subLob.Sub_LOBs__c)) {
                    picklistValues.add(subLob.Sub_LOBs__c);
                }
            }
        }
        
        return new List<String>(picklistValues);
    }

    /**
     * @description Method to get list of allowed discounts values from the Carrier_Attribute__c object
     * @return list
     */
    @AuraEnabled(cacheable = true)
    public static List<String> getDiscountPicklistValues() {
        return getPicklistValues(Carrier_Attribute__c.Discounts__c.getDescribe());
    }


    /**
     * @description Method to get list of allowed appointment status values from the Carrier_Attribute__c object  
     * @return list
     */
    @AuraEnabled(cacheable = true)
    public static List<String> getAppointmentStatus() {
        return getPicklistValuesWithAll(Carrier_Attribute__c.Appointment_Status__c.getDescribe());
    }


    /**
     * @description Method to provide the options for Rater Avaialbility
     * @return list
     */
    @AuraEnabled(cacheable = true)
    public static List<String> getRaterAvailableOptions(){
        return new List<String>{ 'All', 'With Rater' };
    }

    /**
     * @description Helper method to get picklist values
     * @param fieldDescribe Schema.DescribeFieldResult
     * @return List<String>
     */
    private static List<String> getPicklistValues(Schema.DescribeFieldResult fieldDescribe) {
        List<String> picklistValues = new List<String>();
        for (Schema.PicklistEntry entry : fieldDescribe.getPicklistValues()) {
            picklistValues.add(entry.getValue());
        }
        return picklistValues;
    }

    /**
     * @description Helper method to get picklist values including 'All' option
     * @param fieldDescribe Schema.DescribeFieldResult
     * @return List<String>
     */
    private static List<String> getPicklistValuesWithAll(Schema.DescribeFieldResult fieldDescribe) {
        List<String> picklistValues = getPicklistValues(fieldDescribe);
        picklistValues.add(0, 'All');
        return picklistValues;
    }

}