/**
 * @description       : Service class for sharing objects with agency members.
 * @author            : Ranjan Koirala
 * @group             : Agency Sharing
 * @last modified on  : 07-16-2025
 * @last modified by  : Ranjan Koirala
 **/
public with sharing class AS_ObjectSharingService {
    /**
     * @description Shares the Account with the Agency Members
     * @param current List of Account records
     * @param historyMap Map of old Account records by ID (optional - null for before insert)
     */
    public static void shareAccountsWithAgencyMembers(List<SObject> current, Map<Id, SObject> historyMap) {
        List<Account> scope = (List<Account>) TF_TriggerScopeUtils.getScopeRecords(
            current,
            historyMap,
            new List<String>{ 'OwnerId' },
            TF_TriggerScopeUtils.FieldChangeMode.ANY_CHANGE
        );

        RI_AccountShare_Helper.shareAccountsWithAgencyMembers(scope);
    }

    /**
     * @description Shares the IBLF with the Agency Members
     * @param current List of IBLF records
     * @param historyMap Map of old IBLF records by ID (optional - null for before insert)
     */
    public static void shareIBLFWithAgencyMembers(List<SObject> current, Map<Id, SObject> historyMap) {
        List<Inbound_Lead_Form__c> scope = (List<Inbound_Lead_Form__c>) TF_TriggerScopeUtils.getScopeRecords(
            current,
            historyMap,
            new List<String>{ 'OwnerId' },
            TF_TriggerScopeUtils.FieldChangeMode.ANY_CHANGE
        );

        RI_IBLFShare_Helper.shareIBLFWithAgencyMembers(scope);
    }

    /**
     * @description Shares the Partner with the Agency Members
     * @param current List of Partner records
     * @param historyMap Map of old Partner records by ID (optional - null for before insert)
     */
    public static void sharePartnersWithAgencyMembers(List<SObject> current, Map<Id, SObject> historyMap) {
        List<Partner__c> scope = (List<Partner__c>) TF_TriggerScopeUtils.getScopeRecords(
            current,
            historyMap,
            new List<String>{ 'OwnerId' },
            TF_TriggerScopeUtils.FieldChangeMode.ANY_CHANGE
        );

        RI_PartnerShare_Helper.sharePartnersWithAgencyMembers(scope);
    }

    /**
     * @description Shares the Policy with the Agency Members
     * @param current List of Policy records
     * @param historyMap Map of old Policy records by ID (optional - null for before insert)
     */
    public static void sharePoliciesWithAgencyMembers(List<SObject> current, Map<Id, SObject> historyMap) {
        List<VRNA__Policy__c> scope = (List<VRNA__Policy__c>) TF_TriggerScopeUtils.getScopeRecords(
            current,
            historyMap,
            new List<String>{ 'OwnerId' },
            TF_TriggerScopeUtils.FieldChangeMode.ANY_CHANGE
        );

        RI_PolicyShare_Helper.sharePoliciesWithAgencyMembers(scope);
    }
}
