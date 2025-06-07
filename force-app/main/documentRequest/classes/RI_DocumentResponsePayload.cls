/**
 * @description Class representing the response payload from document request service.
 * Contains information about the document request, agent, contact, and document types.
 * @author            : Nabin Shrestha
 * @group             : Document Request
 * @last modified on  : 06-08-2025
 * @last modified by  : Arijeet
**/
public with sharing class RI_DocumentResponsePayload {
    /** @description Type of the document request */
    public String type;
    public String link;
    public Agent agent;
    public List<DocumentTypes> documentTypes;
    public Contact contact;
    public String parentId;
    public String parentType;
    public String documentRequestId;
    
    /**
     * @description Inner class representing agent information in the response
     */
    public class Agent {
        public String email;
        public String firstName;
        public String lastName;
        public String avatar;
    }

    /**
     * @description Inner class representing document types and their associated documents
     */
    public class DocumentTypes {
        public String productType;
        public List<Documents> documents;
    }

    /**
     * @description Inner class representing individual documents and their values
     */
    public class Documents {
        public String type;
        public List<Values> values;
    }

    /**
     * @description Inner class representing values associated with documents
     */
    public class Values {
        public String code;
        public String label;
    }

    /**
     * @description Inner class representing contact information in the response
     */
    public class Contact {
        public String firstName;
        public String lastName;
        public String phoneNumber;
        public String email;
    }
}