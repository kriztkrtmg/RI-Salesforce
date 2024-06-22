public with sharing class RI_CarrierAttributeController{
    @AuraEnabled(cacheable = true)
    public static List<String> getStatePicklistValues(){
        Schema.DescribeFieldResult states = Carrier_Attribute__c.State__c.getDescribe();
        List<Schema.PicklistEntry> statesValues = states.getPicklistValues();
        
        List<String> picklistValues = new List<String>();
        for(Schema.PicklistEntry entry : statesValues) {
            picklistValues.add(entry.getValue());
        }
        picklistValues.add(0, 'All');
        return picklistValues;
    }

    @AuraEnabled(cacheable = true)
    public static List<String> getLobPicklistValues(){
        Schema.DescribeFieldResult lobs = Carrier_Attribute__c.Appointed_LOBs__c.getDescribe();
        List<Schema.PicklistEntry> lobValues = lobs.getPicklistValues();
        
        List<String> picklistValues = new List<String>();
        for(Schema.PicklistEntry entry : lobValues) {
            picklistValues.add(entry.getValue());
        }
        picklistValues.add(0, 'All');
        return picklistValues;
    }

    @AuraEnabled(cacheable = true)
    public static List<String> getSubLobPicklistValues(String lobValue){
        Set<String> picklistValues = new Set<String>();
        picklistValues.add('All');
        if (lobValue != null && lobValue != 'All') {
            for (Carrier_Attribute__c subLob : [SELECT Sub_LOBs__c FROM Carrier_Attribute__c 
            WHERE Appointed_LOBs__c = :lobValue ]) {
                picklistValues.add(subLob.Sub_LOBs__c);
            }
        }
        return new List<String>(picklistValues);
    }

    @AuraEnabled(cacheable = true)
    public static List<String> getDiscountPicklistValues(){
        Schema.DescribeFieldResult discounts = Carrier_Attribute__c.Discounts__c.getDescribe();
        List<Schema.PicklistEntry> discountValues = discounts.getPicklistValues();
        
        List<String> picklistValues = new List<String>();
        for(Schema.PicklistEntry entry : discountValues) {
            picklistValues.add(entry.getValue());
        }
        return picklistValues;
    }

    @AuraEnabled(cacheable = true)
    public static List<String> getAppointmentStatus(String carrierAttributeObjectName, String appointmentStatusPicklistField) {
        Schema.DescribeFieldResult appointmetStatus = Carrier_Attribute__c.Renegade_Appointment__c.getDescribe();
        List<Schema.PicklistEntry> appointmetStatusValues = appointmetStatus.getPicklistValues();
        
        List<String> picklistValues = new List<String>();
        for(Schema.PicklistEntry entry : appointmetStatusValues) {
            picklistValues.add(entry.getValue());
        }
        picklistValues.add(0, 'All');
        return picklistValues;
    }

    @AuraEnabled(cacheable = true)
    public static List<String> getRaterAvailableOptions(){
        return new List<String>{ 'All', 'With Rater' };
    }

    @AuraEnabled
    public static List<Carrier_Attribute__c> getCarrierAttributes(
        String state, 
        String lob, 
        String subLob, 
        List<String> discounts, 
        String appointmentStatus, 
        String additionalQualifier, 
        String raterAvailable)
    {

        String query = 'SELECT Carrier_Name__c, State__c, Appointed_LOBs__c, Sub_LOBs__c, Renegade_Appointment__c, Discounts__c ' + 
                             ', Additional_Qualifier__c, Rater_Available__c ' +
                             ', Quoting_Portal_URL__c, Carrier__r.Carrier_Portal_URL__c  ' +
                             ' FROM Carrier_Attribute__c ' + 
                             ' WHERE Carrier__c != \'\'';

        if (state != null && state != '' && state != 'All'){
            query = query + ' AND State__c = \'' + state + '\'';
        }

        if (lob != null && lob != '' && lob != 'All'){
            query = query + ' AND Appointed_LOBs__c = \'' + lob + '\'';
        }

        if (subLob != null && subLob != '' && subLob != 'All'){
            query = query + ' AND Sub_LOBs__c = \'' + subLob + '\'';
        }

        if (appointmentStatus != null && appointmentStatus != '' && appointmentStatus != 'All'){
            query = query + ' AND Renegade_Appointment__c = \'' + appointmentStatus + '\'';
        }

        if (discounts != null && !discounts.isEmpty()){
            String includeClause = '';
            for (String discount : discounts) {
                includeClause += '\'' + discount + '\',';
            }
            includeClause = includeClause.substring(0, includeClause.length() - 1);
            query = query + ' AND Discounts__c INCLUDES (' + includeClause + ')';
        }

        if (additionalQualifier != null && additionalQualifier != ''){
            String[] qualifiers = additionalQualifier.split(',');
            query = query + ' AND  ( Additional_Qualifier__c LIKE \'%' + qualifiers[0].trim() + '%\'';
            if (qualifiers.size() > 1){
                for (Integer index =1; index < qualifiers.size(); index++) {
                    query = query + ' OR Additional_Qualifier__c LIKE \'%' + qualifiers[index].trim() + '%\'';
                }
            }
            query =  query + ')';
        }

        if (raterAvailable != null && raterAvailable != '' && raterAvailable != 'All'){
            query = query + ' AND Rater_Available__c = true';
        }

        return Database.query(query);
    }

}