@SuppressWarnings('PMD.ExcessivePublicCount')
public with sharing class RI_OutreachPostRequest {
    public Agent agent;
    public ContactInfo contact;
    public String type;
    public String parentId;
    public String parentType;
    /** Account (lead) id; always sent so consumer can link to the lead. */
    public String leadId;
    /** Policy (opportunity) id; set when outreach is created from a policy, else not sent. */
    public String opportunityId;
    public String outreachRequestId;
    /** Templates as objects with name (product type) and id (policy id when outreach is from a policy). */
    public List<TemplateInfo> templates;
    public String flowType;
    public String policyType;

    public RI_OutreachPostRequest() {
        agent = new Agent();
        contact = new ContactInfo();
        templates = new List<TemplateInfo>();
    }

    public class TemplateInfo {
        public String name;
        public String id;
    }

    public class ContactInfo {
        public String firstName;
        public String lastName;
        public String email;
        public String phoneNumber;
        public String gender;
        public String maritalStatus;
        public Date dob;
        public Address address;
        public Boolean isEmployee;
    }

    public class Address {
        public String line1;
        public String line2;
        public String city;
        public String county;
        public String stateCode;
        public String zipCode;
        public String countryCode;
        public String stateOrProvinceCode;
        public String postalCode;
        public String typeCode;
    }

    public class Agent {
        public String firstName;
        public String lastName;
        public String displayName;
        public String email;
        public String phoneNumber;
        public String avatar;
    }

    // Method to map Outreach__c to OutreachPostRequest
    @SuppressWarnings('PMD.ExcessiveParameterList')
    public static RI_OutreachPostRequest mapOutreachToPostRequest(
        User owner,
        Account account,
        Contact vrnaContact,
        Outreach__c outreach
    ) {
        RI_OutreachPostRequest postRequest = new RI_OutreachPostRequest();

        postRequest.agent = mapOwnerToAgent(owner);
        postRequest.contact = mapLeadToContact(account, vrnaContact);
        postRequest.type = outreach.Insurance_Type__c;
        postRequest.templates = buildTemplates(outreach);
        postRequest.leadId = account.Id;
        if (outreach.Policy__c != null) {
            VRNA__Policy__c policy = [
                SELECT VRNA__Policy_Type__c
                FROM VRNA__Policy__c
                WHERE Id = :outreach.Policy__c
                LIMIT 1
            ];
            postRequest.policyType = policy.VRNA__Policy_Type__c;
            postRequest.parentId = outreach.Policy__c;
            postRequest.parentType = 'POLICY';
            postRequest.opportunityId = outreach.Policy__c;
        } else {
            postRequest.parentId = account.Id;
            postRequest.parentType = 'ACCOUNT';
        }
        postRequest.outreachRequestId = outreach.Id;
        postRequest.flowType = outreach.FlowType__c;

        return postRequest;
    }

    private static List<TemplateInfo> buildTemplates(Outreach__c outreach) {
        List<TemplateInfo> result = new List<TemplateInfo>();
        if (String.isBlank(outreach.Product_Type__c)) {
            return result;
        }
        String policyId = outreach.Policy__c != null ? String.valueOf(outreach.Policy__c) : null;
        for (String productType : outreach.Product_Type__c.split(';')) {
            String name = productType.trim();
            if (String.isBlank(name)) {
                continue;
            }
            TemplateInfo t = new TemplateInfo();
            t.name = name;
            t.id = policyId;
            result.add(t);
        }
        return result;
    }

    // Method to map Owner fields to Agent
    private static Agent mapOwnerToAgent(User owner) {
        Agent agent = new Agent();

        agent.firstName = owner.FirstName;
        agent.lastName = owner.LastName;
        agent.email = owner.Email;
        agent.phoneNumber = owner.Phone;

        return agent;
    }

    // Method to map Lead fields to Contact
    private static ContactInfo mapLeadToContact(Account account, Contact vrnaContact) {
        ContactInfo contact = new ContactInfo();
        Address address = new Address();

        contact.firstName = account.VRNA__First_Name__c;
        contact.lastName = account.VRNA__Last_Name__c;
        if (vrnaContact != null && String.isNotBlank(vrnaContact.Email)) {
            contact.email = vrnaContact.Email;
        } else {
            contact.email = account.VRNA__Email__c;
        }
        if (!String.isBlank(account.Phone)) {
            contact.phoneNumber = account.Phone;
        } else if (!String.isBlank(account.VRNA__Cell_Phone__c)) {
            contact.phoneNumber = account.VRNA__Cell_Phone__c;
        } else {
            contact.phoneNumber = account.Home_Phone_Number__c;
        }
        contact.gender = account.VRNA__Gender__c;
        if (account.ShippingAddress != null) {
            address.line1 = account.ShippingStreet;
            address.city = account.ShippingCity;
            address.stateCode = account.ShippingStateCode;
            address.zipCode = account.ShippingPostalCode;
            address.county = account.Mailing_County__c;

            contact.address = address;
        }
        //contact.dob = lead.Birthdate__c;

        return contact;
    }
}
