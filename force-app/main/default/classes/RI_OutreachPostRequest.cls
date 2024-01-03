public class RI_OutreachPostRequest {
    public Agent agent;
    public ContactInfo contact;
    public String type;
    public String parentId;
    public String parentType;
    public String outreachRequestId;
    public List<String> templates;

    public RI_OutreachPostRequest() {
        agent = new Agent();
        contact = new ContactInfo();
        templates = new List<String>();
    }

    public class ContactInfo {
        public String firstName;
        public String lastName;
        public String email;
        public String phoneNumber;
        public String gender;
        public String maritalStatus;
        public Date dob;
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
    public static RI_OutreachPostRequest mapOutreachToPostRequest(User owner,Account account, Contact vrnaContact, Outreach__c outreach) {
        RI_OutreachPostRequest postRequest = new RI_OutreachPostRequest();

        postRequest.agent = mapOwnerToAgent(owner);
        postRequest.contact = mapLeadToContact(vrnaContact);
        postRequest.type = outreach.Insurance_Type__c;
        postRequest.templates = new List<String>(outreach.Product_Type__c.split(';'));
        postRequest.parentId = account.Id;
        postRequest.parentType = 'ACCOUNT';
        postRequest.outreachRequestId = outreach.Id;

        return postRequest;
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
    private static ContactInfo mapLeadToContact(Contact vrnaContact) {
        ContactInfo contact = new ContactInfo();

        contact.firstName = vrnaContact.FirstName;
        contact.lastName = vrnaContact.LastName;
        contact.email = vrnaContact.Email;
        contact.phoneNumber = vrnaContact.Phone;
        contact.gender = vrnaContact.Gender__c;
        //contact.dob = lead.Birthdate__c;

        return contact;
    }
}