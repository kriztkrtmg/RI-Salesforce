public class RI_OutreachPostResponse {
    public Agent agent;
    public Contact contact;
    public String parentId;
    public String parentType;
    public String outreachRequestId;
    public String type;

    public List<String> templates;
    public String link;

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