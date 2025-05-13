/**
 * @description       : This class is used to get the picklist labels for the risk fields
 * @author            : Sumee
 * @group             : 
 * @last modified on  : 05-13-2025
 * @last modified by  : Sumee
**/
public with sharing class RI_RiskPicklistLabelController {
    @AuraEnabled(cacheable=true)
    public static Map<String, Map<String, String>> getPicklistLabels(List<String> fieldApiNames) {
        Map<String, Map<String, String>> result = new Map<String, Map<String, String>>();
        String sObjectName = 'VRNA__Policy__c';
        Schema.SObjectType sType = Schema.getGlobalDescribe().get(sObjectName);
        if (sType == null) {
            return result;
        }
        Schema.DescribeSObjectResult describeResult = sType.getDescribe();

        for (String fieldApiName : fieldApiNames) {
            Map<String, String> valueToLabel = new Map<String, String>();
            Schema.DescribeFieldResult fieldDescribe = describeResult.fields.getMap().get(fieldApiName).getDescribe();
            for (Schema.PicklistEntry entry : fieldDescribe.getPicklistValues()) {
                valueToLabel.put(entry.getValue(), entry.getLabel());
            }
            result.put(fieldApiName, valueToLabel);
        }
        return result;
    }
}