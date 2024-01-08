@SuppressWarnings( 'PMD.ExcessivePublicCount' )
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
        public Address address;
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
    public static RI_OutreachPostRequest mapOutreachToPostRequest(User owner, Account account, Contact vrnaContact, Outreach__c outreach) {
        RI_OutreachPostRequest postRequest = new RI_OutreachPostRequest();

        postRequest.agent = mapOwnerToAgent(owner);
        postRequest.contact = mapLeadToContact(account, vrnaContact);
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
    private static ContactInfo mapLeadToContact(Account account, Contact vrnaContact) {
        ContactInfo contact = new ContactInfo();
        Address address = new Address();

        contact.firstName = account.VRNA__First_Name__c;
        contact.lastName = account.VRNA__Last_Name__c;
        contact.email = vrnaContact.Email;
        if(!String.isBlank(vrnaContact.Phone)){
            contact.phoneNumber = vrnaContact.Phone;
        } else {
            contact.phoneNumber = vrnaContact.MobilePhone;
        }
        contact.gender = account.VRNA__Gender__c;
        if(account.ShippingAddress != null){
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