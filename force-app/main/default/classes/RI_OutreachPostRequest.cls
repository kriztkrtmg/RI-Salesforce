public class RI_OutreachPostRequest {
    public Agent agent;
    public Contact contact;
    public String type;
    public String parentId;
    public String parentType;
    public String outreachRequestId;
    public List<String> templates;

    public RI_OutreachPostRequest() {
        agent = new Agent();
        contact = new Contact();
        templates = new List<String>();
    }

    public class Contact {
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
    public static RI_OutreachPostRequest mapOutreachToPostRequest(User owner, Account account, Outreach__c outreach) {
        RI_OutreachPostRequest postRequest = new RI_OutreachPostRequest();

        postRequest.agent = mapOwnerToAgent(owner);
        postRequest.contact = mapLeadToContact(account);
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
    private static Contact mapLeadToContact(Account account) {
        Contact contact = new Contact();

        contact.firstName = account.VRNA__First_Name__c;
        contact.lastName = account.VRNA__Last_Name__c;
        contact.email = account.VRNA__Email__c;
        contact.phoneNumber = account.Phone;
        contact.gender = account.VRNA__Gender__c;
        //contact.dob = lead.Birthdate__c;

        return contact;
    }
}