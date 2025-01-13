@isTest
public with sharing class RI_DocumentRequestPayload {
	public String type;
	public Agent agent;
	public List<DocumentTypes> documentTypes;
	public Contact contact;
	public String parentId;
	public String parentType;
	public String documentRequestId;

    public class Agent {
		public String email;
		public String phoneNumber;
		public String firstName;
		public String lastName;
		public String avatar;
	}

	public class DocumentTypes {
		public String productType;
		public List<Documents> documents;
	}

	public class Documents {
		public String type;
		public List<Values> values;
	}

	public class Values {
		public String code;
		public String label;
		public String genCode;
		public String description;
	}

	public class Contact {
		public String firstName;
		public String lastName;
		public String phoneNumber;
		public String email;
	}
}