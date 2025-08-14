/**
 * @description Handler class for Partner__c trigger events
 */
public with sharing class RI_Partner {
    /**
     * @description Interface for trigger handlers
     */
    interface HandleTrigger {
        /**
         * @description Handles the trigger event
         * @param history List of old Partner__c records (empty for insert)
         * @param current List of new Partner__c records that were inserted
         */
        void handle(Partner__c[] history, Partner__c[] current);
    }

    static Map<String, Type> handlerMap = new Map<String, Type>{
        'AFTER_INSERT' => AfterInsert.class,
        'AFTER_UPDATE' => AfterUpdate.class,
        'BEFORE_INSERT' => BeforeInsert.class,
        'BEFORE_UPDATE' => BeforeUpdate.class
    };

    /**
     * @description Executes the appropriate handler based on the trigger event
     * @param history List of old Partner__c records (empty for insert)
     * @param current List of new Partner__c records that were inserted
     */
    public static void execute(Partner__c[] history, Partner__c[] current) {
        String key =
            (Trigger.isBefore ? 'BEFORE_' : 'AFTER_') +
            (Trigger.isInsert ? 'INSERT' : Trigger.isUpdate ? 'UPDATE' : Trigger.isDelete ? 'DELETE' : 'UNDELETE');

        if (handlerMap.containsKey(key)) {
            ((HandleTrigger) (handlerMap.get(key).newInstance())).handle(history, current);
        }
    }

    /**
     * @description Handler class for after insert trigger events
     */
    public with sharing class AfterInsert implements HandleTrigger {
        /**
         * @description Handles the after insert trigger event
         * @param history List of old Partner__c records (empty for insert)
         * @param current List of new Partner__c records that were inserted
         */
        public void handle(Partner__c[] history, Partner__c[] current) {
            RI_PartnerShare_Helper.sharePartnersWithAgencyMembers(current);
        }
    }

    /**
     * @description Handler class for after update trigger events
     */
    public with sharing class AfterUpdate implements HandleTrigger {
        /**
         * @description Handles the after update trigger event
         * @param history List of old Partner__c records
         * @param current List of updated Partner__c records
         */
        public void handle(Partner__c[] history, Partner__c[] current) {
            List<Partner__c> ownerUpdatedPartners = new List<Partner__c>();
            Map<Id, Partner__c> historyMap = new Map<Id, Partner__c>(history);
            for (Partner__c partner : current) {
                if (partner.OwnerId != historyMap.get(partner.Id).OwnerId) {
                    ownerUpdatedPartners.add(partner);
                }
            }
            if (!ownerUpdatedPartners.isEmpty()) {
                RI_PartnerShare_Helper.sharePartnersWithAgencyMembers(ownerUpdatedPartners);
            }
        }
    }

    /**
     * @description Handler class for before update trigger events
     */
    public with sharing class BeforeUpdate implements HandleTrigger {
        /**
         * @description Handles the before update trigger event
         * @param history List of old Partner__c records
         * @param current List of updated Partner__c records
         */
        public void handle(Partner__c[] history, Partner__c[] current) {
            checkAndUnclaimPartnerForBankPartners(history, current);
        }
    }

    /**
     * @description Handler class for before insert trigger events
     */
    public with sharing class BeforeInsert implements HandleTrigger {
        /**
         * @description Handles the before insert trigger event
         * @param history List of old Partner__c records (empty for insert)
         * @param current List of new Partner__c records that were inserted
         */
        public void handle(Partner__c[] history, Partner__c[] current) {
            for (Partner__c partner : current) {
                if (partner.Partner_Bank__c) {
                    partner.Claim_Status__c = 'Unclaimed';
                    partner.Creation_Source__c = 'Partner Bank';
                } else {
                    partner.Claim_Status__c = 'Claimed';
                }
            }
        }
    }

    /**
     * @description Checks and unclaims partners for bank partners
     * @param history List of old Partner__c records
     * @param current List of new Partner__c records that were inserted
     */
    public static void checkAndUnclaimPartnerForBankPartners(Partner__c[] history, Partner__c[] current) {
        Map<Id, Partner__c> historyMap = new Map<Id, Partner__c>(history);
        User systemUser = getSystemUser();
        if (systemUser == null) {
            return;
        }
        for (Partner__c partner : current) {
            Partner__c historyPartner = historyMap.get(partner.Id);
            if (
                partner.Partner_Bank__c &&
                partner.Stage__c == 'Dropped' &&
                partner.Claim_Status__c == 'Claimed' &&
                partner.Stage__c != historyPartner.Stage__c
            ) {
                partner.Stage__c = 'Nurturing';
                partner.Claim_Status__c = 'Unclaimed';
                partner.OwnerId = systemUser.Id;
                partner.Last_Claimed_Date__c = null;
                partner.Reason__c = null;
            }
        }
    }

    /**
     * @description Gets the system user
     * @return System user
     */
    private static User getSystemUser() {
        if (!Schema.sObjectType.User.isAccessible()) {
            return null;
        }
        return [
            SELECT Id, ProfileId, Profile.Name, Name
            FROM User
            WHERE Profile.Name = 'System Administrator' AND Name = 'Renegade System'
            LIMIT 1
        ];
    }
}
