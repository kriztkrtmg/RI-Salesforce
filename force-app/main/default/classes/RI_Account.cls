/**
 * @class RI_Account
 * @description Handler class for Account trigger events. This class implements a trigger pattern
 *              to handle different trigger contexts (before insert, after insert, etc.) for Account records.
 *
 * @author Binod Mishra
 * @created 2024
 */
@SuppressWarnings('PMD.EmptyStatementBlock')
public with sharing class RI_Account {
    /**
     * @description Flag to prevent recursive address verification
     */
    public static Boolean addressVerified = false;

    /**
     * @description Interface for handling trigger events
     */
    interface HandleTrigger {
        void handle(Account[] history, Account[] current);
    }

    /**
     * @description Map of trigger context to handler class type
     */
    static Map<String, Type> handlerMap = new Map<String, Type>{
        'AFTER_INSERT' => AfterInsert.class,
        'AFTER_UPDATE' => AfterUpdate.class,
        'BEFORE_INSERT' => BeforeInsert.class,
        'BEFORE_UPDATE' => BeforeUpdate.class
    };

    /**
     * @description Executes the appropriate trigger handler based on the trigger context
     */
    public static void execute(Account[] history, Account[] current) {
        String key =
            (Trigger.isBefore ? 'BEFORE_' : 'AFTER_') +
            (Trigger.isInsert ? 'INSERT' : Trigger.isUpdate ? 'UPDATE' : Trigger.isDelete ? 'DELETE' : 'UNDELETE');

        if (handlerMap.containsKey(key)) {
            ((HandleTrigger) (handlerMap.get(key).newInstance())).handle(history, current);
        }
    }

    public with sharing class AfterInsert implements HandleTrigger {
        public void handle(Account[] history, Account[] current) {
        }
    }

    public with sharing class BeforeInsert implements HandleTrigger {
        public void handle(Account[] history, Account[] current) {
            populateNormalizedPhoneField(null, current);
        }
    }

    public with sharing class BeforeUpdate implements HandleTrigger {
        public void handle(Account[] history, Account[] current) {
            Map<Id, Account> historyMap = new Map<Id, Account>(history);
            populateNormalizedPhoneField(historyMap, current);
        }
    }

    public with sharing class AfterUpdate implements HandleTrigger {
        public void handle(Account[] history, Account[] current) {
        }
    }

    public static void populateNormalizedPhoneField(Map<Id, Account> oldMap, Account[] accounts) {
        if (accounts == null || accounts.isEmpty()) {
            return;
        }
        for (Account account : accounts) {
            Account oldAccount = oldMap != null ? oldMap.get(account.Id) : null;
            if (oldAccount == null && String.isNotBlank(account.Phone)) {
                account.Normalized_Phone__c = RI_PhoneUtility.stripFormatting(account.Phone);
            }
            if (oldAccount != null && account.Phone != oldAccount.Phone) {
                account.Normalized_Phone__c = RI_PhoneUtility.stripFormatting(account.Phone);
            }
        }
    }
}
