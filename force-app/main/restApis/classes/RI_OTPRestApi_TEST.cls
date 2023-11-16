@IsTest
private class RI_OTPRestApi_TEST {
    @IsTest
    private static void sendOtpEmailTest() {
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
            Username = 'admin@renegadeinsurance.com',
            Email = 'admin@renegadeinsurance.com',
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
        
        RestContext.request = constructOTPRequest();
        RestContext.response = new RestResponse();
        
        Test.startTest();
        
        System.runAs(adminUser) {
        	RI_OTPRestApi.sendOtpEmail();
            // Verify API response status code
        	System.assertEquals(200, RestContext.response.statusCode);
        }
           
        Test.stopTest();
    }
    
    @IsTest
    private static void sendInvliadOtpEmailTest() {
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
            Username = 'admin@renegadeinsurance.com',
            Email = 'admin@renegadeinsurance.com',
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
        
        RestContext.request = constructOTPRequestWithoutToAddress();
        RestContext.response = new RestResponse();
        
        Test.startTest();
        
        System.runAs(adminUser) {
        	RI_OTPRestApi.sendOtpEmail();
            // Verify API response status code
        	System.assertEquals(500, RestContext.response.statusCode);
        }
           
        Test.stopTest();
    }
    
    private static RestRequest constructOTPRequest() {
       	RI_OTPRequest otpRequest = new RI_OTPRequest();
        RestRequest request = new RestRequest();
        otpRequest.otp = '1234';
        otpRequest.toEmailAddress = 'test@test.com';
       	request.requestBody = Blob.valueOf(JSON.serialize(otpRequest));
        request.requestUri = URL.getOrgDomainUrl() + '/services/apexrest/v1/send/otp';
        request.httpMethod = 'POST';
        return request;
    }
    
    private static RestRequest constructOTPRequestWithoutToAddress() {
       	RI_OTPRequest otpRequest = new RI_OTPRequest();
        RestRequest request = new RestRequest();
        otpRequest.otp = '1234';
       	request.requestBody = Blob.valueOf(JSON.serialize(otpRequest));
        request.requestUri = URL.getOrgDomainUrl() + '/services/apexrest/v1/send/otp';
        request.httpMethod = 'POST';
        return request;
    }
}