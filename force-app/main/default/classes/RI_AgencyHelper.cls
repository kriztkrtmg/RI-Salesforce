public without sharing class RI_AgencyHelper {
    @TestVisible final static String ACTIVE_STATUS = 'Active';
    @TestVisible final static String SUSPENDED_STATUS = 'Suspended';
    @TestVisible final static String CLOSED_STATUS = 'Closed';
    
    public static void deleteSharesForInactiveAgencies(List<Agency__c> history, List<Agency__c> updatedAgencies){
        List<String> agencyIdsToClear = new List<String>();
        Map<Id, Agency__c> agencyIdToOldReord = new Map<Id, Agency__c>(history);
        for(Agency__c ag : updatedAgencies){
            Agency__c oldRec = agencyIdToOldReord.get(ag.Id);
            if(oldRec != null && agencyWentInactive(oldRec, ag)){
                agencyIdsToClear.add(ag.Id);
            }
        }
        if(!agencyIdsToClear.isEmpty()){
            System.scheduleBatch(
                new RI_DeleteAgencySharesBatch(agencyIdsToClear),
                'Delete All Agency Shares Batch',
                2 //minutes from now
            );
        }
    }

    static Boolean agencyWentInactive(Agency__c oldRecord, Agency__c currentRecord){
        return oldRecord != null && //Nothing to delete for new agencies
                oldRecord.Agency_Status__c == ACTIVE_STATUS && //Nothing to delete for inactive agencies
                (currentRecord.Agency_Status__c == SUSPENDED_STATUS || currentRecord.Agency_Status__c == CLOSED_STATUS); //Current closed statuses
    }
}