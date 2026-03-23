/**
 * @class RI_NIPR_Carrier_Appointment
 * @description Handler class for NIPR Carrier Appointment trigger events. Per-license carrier rows are created by
 *              {@link RI_AgentSyncEntityMapperBatch}; this trigger only backfills {@code License__c} when null.
 *
 * @author Binod Mishra
 * @created 2024
 */
public with sharing class RI_NIPR_Carrier_Appointment {
    /**
     * @description Interface for handling trigger events
     */
    public interface HandleTrigger {
        /**
         * @description Handles the trigger event for NIPR Carrier Appointment records
         * @param oldList List of old NIPR Carrier Appointment records
         * @param newList List of new NIPR Carrier Appointment records
         */
        void handle(NIPR_Carrier_Appointment__c[] oldList, NIPR_Carrier_Appointment__c[] newList);
    }

    /**
     * @description Map of trigger context to handler class type
     */
    static Map<String, Type> handlerMap = new Map<String, Type>{ 'BEFORE_INSERT' => BeforeInsert.class };

    /**
     * @description Executes the appropriate trigger handler based on the trigger context
     * @param oldList List of old NIPR Carrier Appointment records
     * @param newList List of new NIPR Carrier Appointment records
     */
    public static void execute(NIPR_Carrier_Appointment__c[] oldList, NIPR_Carrier_Appointment__c[] newList) {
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
         * @param oldList List of old NIPR Carrier Appointment records (empty for insert)
         * @param newList List of new NIPR Carrier Appointment records to be inserted
         */
        public void handle(NIPR_Carrier_Appointment__c[] oldList, NIPR_Carrier_Appointment__c[] newList) {
            handleAppointmentBeforeInsert(newList);
        }
    }

    /**
     * @description Sets License__c to the first license (by Name, Id) when null and licenses exist for account+state.
     *
     * @param carrierAppointments List of NIPR Carrier Appointment records to be inserted
     */
    private static void handleAppointmentBeforeInsert(NIPR_Carrier_Appointment__c[] carrierAppointments) {
        Map<String, List<NIPR_License__c>> licensesByAccountState = queryLicensesByAccountAndState(
            collectAccountIdsAndStates(carrierAppointments)
        );

        for (NIPR_Carrier_Appointment__c appointment : carrierAppointments) {
            if (appointment.License__c != null) {
                continue;
            }
            if (appointment.Employee_Account__c == null || appointment.State_Code__c == null) {
                continue;
            }
            String mapKey = appointment.Employee_Account__c + '-' + appointment.State_Code__c;
            if (!licensesByAccountState.containsKey(mapKey)) {
                continue;
            }
            List<NIPR_License__c> licenses = licensesByAccountState.get(mapKey);
            if (!licenses.isEmpty()) {
                appointment.License__c = licenses[0].Id;
            }
        }
    }

    private static AccountStateKeys collectAccountIdsAndStates(NIPR_Carrier_Appointment__c[] carrierAppointments) {
        Set<Id> accountIds = new Set<Id>();
        Set<String> states = new Set<String>();
        for (NIPR_Carrier_Appointment__c appointment : carrierAppointments) {
            if (appointment.Employee_Account__c != null && appointment.State_Code__c != null) {
                accountIds.add(appointment.Employee_Account__c);
                states.add(appointment.State_Code__c);
            }
        }
        return new AccountStateKeys(accountIds, states);
    }

    private static Map<String, List<NIPR_License__c>> queryLicensesByAccountAndState(AccountStateKeys keys) {
        Map<String, List<NIPR_License__c>> result = new Map<String, List<NIPR_License__c>>();
        if (keys.accountIds.isEmpty() || !Schema.sObjectType.NIPR_License__c.isAccessible()) {
            return result;
        }

        List<NIPR_License__c> licenses = [
            SELECT Id, Employee_Account__c, State_Code__c, Name
            FROM NIPR_License__c
            WHERE Employee_Account__c IN :keys.accountIds AND State_Code__c IN :keys.states
            ORDER BY Employee_Account__c, State_Code__c, Name ASC NULLS LAST, Id ASC
        ];

        for (NIPR_License__c license : licenses) {
            String mapKey = license.Employee_Account__c + '-' + license.State_Code__c;
            if (!result.containsKey(mapKey)) {
                result.put(mapKey, new List<NIPR_License__c>());
            }
            result.get(mapKey).add(license);
        }
        return result;
    }

    private class AccountStateKeys {
        final Set<Id> accountIds;
        final Set<String> states;

        AccountStateKeys(Set<Id> accountIds, Set<String> states) {
            this.accountIds = accountIds;
            this.states = states;
        }
    }
}
