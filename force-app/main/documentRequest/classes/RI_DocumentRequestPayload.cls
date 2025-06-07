/**
 * @description Test class for handling document request payloads, including agent, contact, and document type information.
 * @author            : Nabin Shrestha
 * @group             : Document Request
 * @last modified on  : 06-08-2025
 * @last modified by  : Arijeet
**/
@isTest
public with sharing class RI_DocumentRequestPayload {
	public String type;
	public Agent agent;
	public List<DocumentTypes> documentTypes;
	public Contact contact;
	public String parentId;
	public String parentType;
	public String documentRequestId;

	/**
	 * @description Inner class representing agent information for the document request
	 */
	public class Agent {
		/** @description Agent's email address */
		public String email;
		public String phoneNumber;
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
		public String genCode;
		public String description;
	}

	/**
	 * @description Inner class representing contact information for the document request
	 */
	public class Contact {
		public String firstName;
		public String lastName;
		public String phoneNumber;
		public String email;
	}
}