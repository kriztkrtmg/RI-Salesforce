public class RI_OutreachPostResponse {
    public Agent agent;
    public Contact contact;
    public String parentId;
    public String parentType;
    public String outreachRequestId;
    public String type;

    /** Templates returned by API: name = product/template value, id = opportunity (policy) id when present. */
    public List<OutreachTemplateItem> templates;
    public String link;

    /** Template item in response: name = value, id = opportunityId (saved on FactTransaction for this product). */
    public class OutreachTemplateItem {
        public String name;
        public String id;
    }

    public class Contact {
        public String firstName;
        public String lastName;
        public String email;
        public String phoneNumber;
        public String gender;
        public String maritalStatus;
    }

    public class Agent {
        public String firstName;
        public String lastName;
        public String displayName;
        public String email;
        public String phoneNumber;
        public String avatar;
    }
}
