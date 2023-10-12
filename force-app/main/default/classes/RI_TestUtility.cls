@SuppressWarnings('PMD.ExcessiveParameterList')
@IsTest
public class RI_TestUtility {
    
	@TestVisible static Integer counter = 1;
	@TestVisible static final String EMAIL_VALUE = 'test@country.com';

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

}