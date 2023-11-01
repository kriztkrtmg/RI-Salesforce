@SuppressWarnings('PMD.ExcessiveParameterList')
@IsTest
public class RI_TestUtility {
    
	@TestVisible static Integer counter = 1;
	@TestVisible static final String EMAIL_VALUE = 'test@country.com';
	@TestVisible static final String PHONE_VALUE = '9999999999';
	@TestVisible
	static final Id INDIVIDUAL_ACCOUNT_SUSPECT_PROSPECT = 
		Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('Individual_Account_Suspect_Prospect').getRecordTypeId();

    @TestVisible
    static final Id PROVIDER_RECORD_TYPE_ID_CARRIER = 
        Schema.SObjectType.Provider__c.getRecordTypeInfosByDeveloperName().get('Carrier').getRecordTypeId();

    @TestVisible
	static User createAdminUser () {
 		List<Profile> adminProfiles = [
            SELECT Id
            FROM Profile
            WHERE Name = 'System Administrator'
        ];

        UserRole role = new UserRole(
            DeveloperName = 'Role',
            Name = 'Role'
        );
        insert role;

        User adminUser = new User(
            Username = 'unitTestUser@renegadeinsurance.com',
            Email = 'unitTestUser@renegadeinsurance.com',
            LastName = 'Admin',
            Alias = 'admin',
            TimeZoneSidKey = 'America/Los_Angeles',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = adminProfiles[0].Id,
            UserRoleId = role.Id,
            MobilePhone = '3035555555'
        );
        insert adminUser;
        return adminUser;
    }

    @TestVisible
	static User createUser(String firstName, String lastName, Id profileId){
		User u = new User();
		u.Id = getFakeId(User.SObjectType);
		u.FirstName = firstName;
		u.LastName = lastName;
		u.email = EMAIL_VALUE+counter;
		u.Username = EMAIL_VALUE+counter;
		u.Alias = u.Username.substring(0,8);
		u.TimeZoneSidKey = 'America/New_York';
		u.LocaleSidKey = 'en_US';
		u.EmailEncodingKey = 'UTF-8';
		u.ProfileId = profileId; //Sys Admin
		u.LanguageLocaleKey = 'en_US';
		return u;
	}

	@TestVisible
    static Account createAccount(String name){
       Account acc = new Account();
       acc.RecordTypeId = INDIVIDUAL_ACCOUNT_SUSPECT_PROSPECT;
       acc.VRNA__First_Name__c = 'First Name';
       acc.VRNA__Last_Name__c = 'Last Name';
       acc.Name = name;
       acc.VRNA__Email__c = EMAIL_VALUE;
       acc.Phone = PHONE_VALUE;
       return acc;
   }

   @TestVisible
   static VRNA__Policy__c createPolicy(Id accountId, String status, Boolean setMockId){
       VRNA__Policy__c policy = new VRNA__Policy__c();
       if(setMockId){
           policy.Id = getFakeId(VRNA__Policy__c.SObjectType);
       } else {
           policy.VRNA__Account__c = accountId;
       }
       policy.VRNA__Status__c = status;
       policy.VRNA__Effective_Date__c = System.today();
       policy.VRNA__Expiration_Date__c = System.today();
       policy.VRNA__Target_Premium__c = 1200; 
       policy.VRNA__Annualized_Premium__c = 1200; 
       policy.VRNA__Policy_Type__c = 'Accident';
       return policy;
   }

	@TestVisible
	static Inbound_Lead_Form__c createInboundLeadForm(User user) {
		Inbound_Lead_Form__c inboundLeadForm = createInboundLeadForm();
		inboundLeadForm.OwnerId = user.Id;
		return inboundLeadForm;
	}

	@TestVisible
	static Inbound_Lead_Form__c createInboundLeadForm() {
        Inbound_Lead_Form__c leadForm = new Inbound_Lead_Form__c();
        
        leadForm.Name = 'Inbound Lead Form ' + String.valueOf(Math.random());
        leadForm.Active__c = true;
        leadForm.Source__c = 'Personal';
        leadForm.Template__c = 'Home;Auto';
        leadForm.UUID__c = 'External' + String.valueOf(Math.random());
        leadForm.QR_Code__c = 'http://qrcode.com/' + String.valueOf(Math.random());
        leadForm.Link__c = 'http://link.com/' + String.valueOf(Math.random());
        leadForm.Type__c = 'PERSONAL';
        leadForm.OwnerId = UserInfo.getUserId();
        
        return leadForm;
	}
    
    @TestVisible
    public static Partner__c createPartner() {
        Partner__c partner = new Partner__c(
        	Name = 'UT Partner',
            Email__c = 'unitTestPartner@renegadeinsurance.com',
            Partner_Type__c = 'Contractor',
            Phone__c = '9393939393'
        );
        return partner;
    }

    @TestVisible
	static Document_Request__c createDocumentRequest(Boolean isFakeId){
		Document_Request__c docRequest = new Document_Request__c();
		if(isFakeId){
			docRequest.Id = getFakeId(Document_Request__c.SObjectType);
		}
		return docRequest;
	}

    @TestVisible
	static ContentVersion createContentVersion(String encImage, Boolean isFakeId){
        ContentVersion cVersion = new ContentVersion();
        cVersion.Title = 'Test Attachment';
        cVersion.PathOnClient = 'Test Doc' + '.' + 'PNG';
        cVersion.VersionData = EncodingUtil.base64Decode(encImage);
		if(isFakeId){
			cVersion.Id = getFakeId(ContentVersion.SObjectType);
		}
        return cVersion;
    }

	@TestVisible
	static ContentDocumentLink createContentVersionLink(String linkedEntityId, String contentDocumentId , Boolean isFakeId){
        ContentDocumentLink conDocLink = new ContentDocumentLink();
        conDocLink.LinkedEntityId = linkedEntityId;
        conDocLink.ContentDocumentId = contentDocumentId;
        conDocLink.ShareType = 'V';
        conDocLink.Visibility = 'AllUsers';
        if (isFakeId) {
            conDocLink.id = getFakeId(ContentDocumentLink.SObjectType);
        }
		return conDocLink;
    }

	@TestVisible
	 static Id getFakeId(Schema.SObjectType sObjectType){
		String result = String.valueOf(counter++);
		return sObjectType.getDescribe().getKeyPrefix() + '0'.repeat(12-result.length()) + result;
	}

    @TestVisible
	 static Provider__c createProvider(String carrierCode) {
		Provider__c provider = new Provider__c();
		provider.External_ID__c = carrierCode;
		provider.Name = 'Encompass';
		provider.Active__c = true;
		provider.Epic_Issuing_Company_Code__c = 'ENC1'; 
		provider.Quoting_Active__c = true;
		provider.Website__c = 'https://encompass.com';
		provider.Logo__c = 'https://logourl.com';
		provider.RecordTypeId = PROVIDER_RECORD_TYPE_ID_CARRIER;
		return provider;
	}

    @TestVisible
    static Contact createContact(){
        Contact contact = new Contact();
        contact.FirstName = 'First';
        contact.LastName = 'Last';
        contact.Phone = '4443332222';
        contact.MailingStreet = '10650 Culebra Rd';
        contact.MailingCity = 'San Antonio';
        contact.MailingStateCode = 'TX';
        contact.MailingPostalCode = '1001';
        contact.MailingCountry = 'United States';
        contact.Email = 'unique@renegadeinsurance.com';
        return contact;
    }

    @TestVisible
	 static Product2 createProduct(String productCode, String productName) {
		Product2 product = new Product2();
		product.ProductCode = productCode;
		product.Name = productName;
		return product;
	}

    @TestVisible
    static Quote_Request__c createQuoteRequest() {
        Quote_Request__c quoteRequest = new Quote_Request__c();
        quoteRequest.Carrier_Codes__c = 'ABC,XYZ';
        quoteRequest.Line_of_Business_Type__c = RI_LineOfBusinessType.AUTO.name();
        return quoteRequest;
    }

    @TestVisible
    static RI_GoogleApiResponseClasses.GoogleDetailsResponse getMockedDetailsResponse() {
        RI_GoogleApiResponseClasses.AddressComponent postalCode = new RI_GoogleApiResponseClasses.AddressComponent();
        postalCode.types = new List<String>{'postal_code'};
        postalCode.long_name = '00100';

        RI_GoogleApiResponseClasses.AddressComponent country = new RI_GoogleApiResponseClasses.AddressComponent();
        country.types = new List<String>{'country'};
        country.short_name = 'USA';

        RI_GoogleApiResponseClasses.AddressComponent stateCode = new RI_GoogleApiResponseClasses.AddressComponent();
        stateCode.types = new List<String>{'administrative_area_level_1'};
        stateCode.short_name = 'GA';

        RI_GoogleApiResponseClasses.AddressComponent county = new RI_GoogleApiResponseClasses.AddressComponent();
        county.types = new List<String>{'administrative_area_level_2'};
        county.long_name = 'DANGEROUS Galli';

        RI_GoogleApiResponseClasses.AddressComponent city = new RI_GoogleApiResponseClasses.AddressComponent();
        city.types = new List<String>{'locality'};
        city.long_name = 'Famous';

        RI_GoogleApiResponseClasses.AddressComponent streetNumber = new RI_GoogleApiResponseClasses.AddressComponent();
        streetNumber.types = new List<String>{'street_number'};
        streetNumber.long_name = '010';

        RI_GoogleApiResponseClasses.AddressComponent aptNumber = new RI_GoogleApiResponseClasses.AddressComponent();
        aptNumber.types = new List<String>{'subpremise'};
        aptNumber.long_name = '420';

        List<RI_GoogleApiResponseClasses.AddressComponent> addressComponents = new List<RI_GoogleApiResponseClasses.AddressComponent>();
        addressComponents.add(postalCode);
        addressComponents.add(country);
        addressComponents.add(stateCode);
        addressComponents.add(county);
        addressComponents.add(city);
        addressComponents.add(streetNumber);
        addressComponents.add(aptNumber);

        RI_GoogleApiResponseClasses.GoogleDetailsResponse response = new RI_GoogleApiResponseClasses.GoogleDetailsResponse();
        response.result = new RI_GoogleApiResponseClasses.ResultObj();
        response.result.address_components = addressComponents;
        response.result.geometry = new RI_GoogleApiResponseClasses.Geometry();
        response.result.geometry.location = new RI_GoogleApiResponseClasses.Location();
        response.result.geometry.location.lat = 0.0;
        response.result.geometry.location.lng = 0.0;

        return response;
    }

    @TestVisible
    static List<Quote_Field_Definition__mdt> generateQuoteFieldDefinitionObjects(){
        Quote_Field_Definition__mdt qfd = new Quote_Field_Definition__mdt();
        qfd.Question_Id__c = 'SAGEPL0040';
        qfd.SF_Field__c = 'FirstName';
        qfd.sObject_Source__c = 'Contact';
        qfd.Quote_Type__c = 'AUTO';
        qfd.Category__c = 'Parties';
        Quote_Field_Definition__mdt qfd2 = new Quote_Field_Definition__mdt();
        qfd2.Question_Id__c = 'SAGEPL0041';
        qfd2.SF_Field__c = 'LastName';
        qfd2.sObject_Source__c = 'Contact';
        qfd2.Quote_Type__c = 'AUTO';
        qfd2.Category__c = 'Parties';
        Quote_Field_Definition__mdt qfd3 = new Quote_Field_Definition__mdt();
        qfd3.Question_Id__c = 'SAGEPL0108';
        qfd3.SF_Field__c = 'Date_of_Birth__c';
        qfd3.sObject_Source__c = 'Driver__c';
        qfd3.Quote_Type__c = 'AUTO';
        qfd3.Category__c = 'Driver';
        Quote_Field_Definition__mdt qfd4 = new Quote_Field_Definition__mdt();
        qfd4.Question_Id__c = 'SAGE_PLAUTO_00010';
        qfd4.SF_Field__c = 'First_Name__c';
        qfd4.sObject_Source__c = 'Driver__c';
        qfd4.Quote_Type__c = 'AUTO';
        qfd4.Category__c = 'Driver';
        Quote_Field_Definition__mdt qfd5 = new Quote_Field_Definition__mdt();
        qfd5.Question_Id__c = 'SAGEPL0044';
        qfd5.SF_Field__c = 'Good_Driver__c';
        qfd5.sObject_Source__c = 'Driver__c';
        qfd5.Quote_Type__c = 'AUTO';
        qfd5.Category__c = 'Driver';
        Quote_Field_Definition__mdt qfd6 = new Quote_Field_Definition__mdt();
        qfd6.Question_Id__c = 'SAGE_PLAUTO_00012';
        qfd6.SF_Field__c = 'Last_Name__c';
        qfd6.sObject_Source__c = 'Driver__c';
        qfd6.Quote_Type__c = 'AUTO';
        qfd6.Category__c = 'Driver';
        Quote_Field_Definition__mdt qfd7 = new Quote_Field_Definition__mdt();
        qfd7.Question_Id__c = 'SAGEPL0042';
        qfd7.SF_Field__c = 'Annual_Mileage__c';
        qfd7.sObject_Source__c = 'Vehicle__c';
        qfd7.Quote_Type__c = 'AUTO';
        qfd7.Category__c = 'Vehicle';
        Quote_Field_Definition__mdt qfd8 = new Quote_Field_Definition__mdt();
        qfd8.Question_Id__c = 'SAGEPL0043';
        qfd8.SF_Field__c = 'Anti_Lock_Brakes__c';
        qfd8.sObject_Source__c = 'Vehicle__c';
        qfd8.Quote_Type__c = 'AUTO';
        qfd8.Category__c = 'Vehicle';
        return new List<Quote_Field_Definition__mdt>{qfd, qfd2, qfd3, qfd4, qfd5, qfd6, qfd7, qfd8};
    }

}