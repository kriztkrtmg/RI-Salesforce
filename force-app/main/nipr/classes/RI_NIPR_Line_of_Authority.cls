/**
 * @class RI_NIPR_Line_of_Authority
 * @description Handler class for NIPR Line of Authority trigger events. This class implements a trigger pattern
 *              to handle different trigger contexts (before insert, after insert, etc.) for NIPR Line of Authority records.
 *              It manages the creation and updates of line of authority records in the NIPR system, ensuring proper
 *              association with licenses based on employee account and state code.
 *
 * @author Binod Mishra
 * @created 2024
 */
@SuppressWarnings('PMD.MethodNamingConventions')
public with sharing class RI_NIPR_Line_of_Authority {
    /**
     * @description Interface for handling trigger events
     */
    public interface HandleTrigger {
        /**
         * @description Handles the trigger event for NIPR Line of Authority records
         * @param oldList List of old NIPR Line of Authority records
         * @param newList List of new NIPR Line of Authority records
         */
        void handle(NIPR_Line_of_Authority__c[] oldList, NIPR_Line_of_Authority__c[] newList);
    }

    /**
     * @description Map of trigger context to handler class type
     */
    static Map<String, Type> handlerMap = new Map<String, Type>{ 'BEFORE_INSERT' => BeforeInsert.class };

    /**
     * @description Executes the appropriate trigger handler based on the trigger context
     * @param oldList List of old NIPR Line of Authority records
     * @param newList List of new NIPR Line of Authority records
     */
    public static void execute(NIPR_Line_of_Authority__c[] oldList, NIPR_Line_of_Authority__c[] newList) {
        String key =
            (Trigger.isBefore ? 'BEFORE_' : 'AFTER_') +
            (Trigger.isInsert ? 'INSERT' : Trigger.isUpdate ? 'UPDATE' : Trigger.isDelete ? 'DELETE' : 'UNDELETE');

        if (handlerMap.containsKey(key)) {
            ((HandleTrigger) (handlerMap.get(key).newInstance())).handle(oldList, newList);
        }
    }

    /**
     * @description Handler class for before insert trigger events
     */
    public with sharing class BeforeInsert implements HandleTrigger {
        /**
         * @description Handles the before insert trigger event
         * @param oldList List of old NIPR Line of Authority records (empty for insert)
         * @param newList List of new NIPR Line of Authority records to be inserted
         */
        public void handle(NIPR_Line_of_Authority__c[] oldList, NIPR_Line_of_Authority__c[] newList) {
            handleLoaBeforeInsert(newList);
        }
    }

    /**
     * @description Handles the before insert trigger event for NIPR Line of Authority records.
     *              This method associates line of authority records with their corresponding NIPR licenses
     *              based on the employee account and state code.
     *
     * @param lineOfAuthorities List of NIPR Line of Authority records to be inserted
     */
    private static void handleLoaBeforeInsert(NIPR_Line_of_Authority__c[] lineOfAuthorities) {
        Set<Id> accountIds = new Set<Id>();
        Set<String> states = new Set<String>();

        for (NIPR_Line_of_Authority__c loa : lineOfAuthorities) {
            if (loa.Employee_Account__c != null && loa.State_Code__c != null) {
                accountIds.add(loa.Employee_Account__c);
                states.add(loa.State_Code__c);
            }
        }

        Map<String, NIPR_License__c> licenseMap = new Map<String, NIPR_License__c>();
        if (!accountIds.isEmpty() && Schema.sObjectType.NIPR_License__c.isAccessible()) {
            List<NIPR_License__c> licenses = [
                SELECT Id, Employee_Account__c, State_Code__c
                FROM NIPR_License__c
                WHERE Employee_Account__c IN :accountIds AND State_Code__c IN :states
            ];

            for (NIPR_License__c license : licenses) {
                String key = license.Employee_Account__c + '-' + license.State_Code__c;
                licenseMap.put(key, license);
            }
        }

        for (NIPR_Line_of_Authority__c loa : lineOfAuthorities) {
            if (loa.License__c != null) {
                continue;
            }
            String key = loa.Employee_Account__c + '-' + loa.State_Code__c;
            if (licenseMap.containsKey(key)) {
                loa.License__c = licenseMap.get(key).Id;
            }
        }
    }
}
