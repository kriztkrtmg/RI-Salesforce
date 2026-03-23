/** @description RI_OutreachPostResponse class */
public class RI_OutreachPostResponse {
    /** @description Agent */
    public Agent agent;
    /** @description Contact */
    public Contact contact;
    /** @description Parent id */
    public String parentId;
    /** @description Parent type */
    public String parentType;
    /** @description Outreach request id */
    public String outreachRequestId;
    /** @description Type */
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
        /** @description First name */
        public String firstName;
        /** @description Last name */
        public String lastName;
        /** @description Email */
        public String email;
        /** @description Phone number */
        public String phoneNumber;
        /** @description Gender */
        public String gender;
        /** @description Marital status */
        public String maritalStatus;
    }

    /** @description Agent class */
    public class Agent {
        /** @description First name */
        public String firstName;
        /** @description Last name */
        public String lastName;
        /** @description Display name */
        public String displayName;
        /** @description Email */
        public String email;
        /** @description Phone number */
        public String phoneNumber;
        /** @description Avatar */
        public String avatar;
    }
}
