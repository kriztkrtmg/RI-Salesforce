/**
 * @description Helper class for record type identification
 * @author Binod Mishra
 * @date 2025
 */
public with sharing class RI_RecordTypeHelper {
    /**
     * @description Check if target record is a Policy
     * @param targetRecord The target record
     * @return Boolean indicating if it's a Policy record
     */
    public static Boolean isPolicyRecord(sObject targetRecord) {
        return targetRecord.getSObjectType() == VRNA__Policy__c.SObjectType;
    }

    /**
     * @description Check if target record is an Account
     * @param targetRecord The target record
     * @return Boolean indicating if it's an Account record
     */
    public static Boolean isAccountRecord(sObject targetRecord) {
        return targetRecord.getSObjectType() == Account.SObjectType;
    }
}
