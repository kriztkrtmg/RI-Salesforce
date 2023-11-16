// This is a wrapper class for the outgoing Inbound Lead Form
// Response JSON for Insured API PUT/POST calls
@isTest
public with sharing class RI_InboundLeadFormPostResponse {
    public String formName,
        insuredFormId,
        type,
        source,
        link,
        qrCode;
    public Agent agent;
    public String campaignId; // For the UUID__c field on the Inbound_Lead_Form__c object
    public List<String> templates;
    public Boolean active;

    public class Agent {
        //public Integer sequence;
        public String email,
            phoneNumber,
            firstName,
            lastName,
            avatar;
    }
}