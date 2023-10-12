public with sharing class RI_InboundLeadFormHelper {
    public static final List<String> PL_POLICIES_TEMPLATES = new List<String>{
            'AUTO', 'HOME', 'RENTER', 'CONDO', 'PET', 'FLOOD', 'WIND', 'UMBRELLA', 'MOTORCYCLE'
    };

    public static Map<Id, List<Inbound_Lead_Form__c>> getInboundLeadFormsByUserIds(List<Id> userIds) {
        Map<Id, List<Inbound_Lead_Form__c>> inboundLeadFormsByUserIds = new Map<Id, List<Inbound_Lead_Form__c>>();

        List<Inbound_Lead_Form__c> inboundLeadForms = RI_InboundLeadFormSelector.getInboundLeadFormsFromUserIds(userIds);

        for (Inbound_Lead_Form__c inboundLeadForm : inboundLeadForms) {
            if (inboundLeadFormsByUserIds.containsKey(inboundLeadForm.OwnerId)) {
                inboundLeadFormsByUserIds.get(inboundLeadForm.OwnerId).add(inboundLeadForm);
            } else {
                inboundLeadFormsByUserIds.put(
                    inboundLeadForm.OwnerId,
                    new List<Inbound_Lead_Form__c>{ inboundLeadForm }
                );
            }
        }

        return inboundLeadFormsByUserIds;
    }

    public static Inbound_Lead_Form__c getInboundLeadFormById(Id id) {
        List<Inbound_Lead_Form__c> inboundLeadForms = RI_InboundLeadFormSelector.getInboundLeadFormsFromIds(new List<Id>{id});
        if (inboundLeadForms.size() == 0) {
            return null;
        }
        return inboundLeadForms[0];
    }

    public class InboundLeadFormHelperException extends Exception {}
}