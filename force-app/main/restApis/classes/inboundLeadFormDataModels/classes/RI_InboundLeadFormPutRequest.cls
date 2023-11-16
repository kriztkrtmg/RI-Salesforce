// This is a wrapper class for the outgoing Inbound Lead Form
// Request for Insured API PUT calls
@isTest
public with sharing class RI_InboundLeadFormPutRequest {
    public String formName;
    public String insuredFormId; // Salesforce Id
    public String source,
        link,
        qrCode;
    public Partner partner;
    public Agent agent;
    public String type;
    public List<String> templates;
    public Boolean active;
    public String campaignId;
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