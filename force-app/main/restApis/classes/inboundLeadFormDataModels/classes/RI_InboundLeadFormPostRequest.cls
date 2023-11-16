// This is a wrapper class for the outgoing Inbound Lead Form
// Request for Insured API POST calls
@isTest
public with sharing class RI_InboundLeadFormPostRequest {
    public String formName;
    public String insuredFormId; // Salesforce Id
    public String source;
    public Agent agent;
    public Partner partner;
    public String type;
    public List<String> templates;
    public Boolean active;
    public String campaignId;
    public Boolean isMarketing;
    public class Partner {
        public String id;
        public String logo;
        public String name;
        public String welcomeMessage;
        public String tncLink;
        public Contact contact;
    }
    public class Contact {
        public String name,
            email,
            id;
    }
    public class Agent {
        public String firstName,
            lastName,
            displayName,
            email,
            phoneNumber;
        public String avatar;
    }
}