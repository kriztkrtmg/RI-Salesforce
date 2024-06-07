@SuppressWarnings('PMD.MethodNamingConventions,PMD.VariableNamingConventions')
@IsTest
private class RI_LeadRestApi_TEST {
    static final List<Inbound_Lead_Form__c> testInboundLeadForms = new List<Inbound_Lead_Form__c>();

    @IsTest
    private static void createAccount_success() {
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

        System.runAs(adminUser) {
            Inbound_Lead_Form__c inboundLeadForm1 = createInboundLeadForm(adminUser);
            testInboundLeadForms.add(inboundLeadForm1);
            insert testInboundLeadForms;
        }

        RestContext.request = constructRequest(false, 'POST', null);
        RestContext.response = new RestResponse();

        Test.startTest();
        {
            System.runAs(adminUser) {
                RI_LeadRestApi.createAccount();
                System.assertEquals(201, RestContext.response.statusCode);
            }
        }
        Test.stopTest();
    }

    @IsTest
    private static void createAccount_failure() {
        RestContext.request = constructRequest(true, 'POST', null);
        RestContext.response = new RestResponse();

        Test.startTest();
        {
            RI_LeadRestApi.createAccount();
            System.assertEquals(500, RestContext.response.statusCode);
        }
        Test.stopTest();
    }
    
    @IsTest
    private static void updateAccount_success() {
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
		Account account;
        System.runAs(adminUser) {
            Inbound_Lead_Form__c inboundLeadForm1 = createInboundLeadForm(adminUser);
            testInboundLeadForms.add(inboundLeadForm1);
            insert testInboundLeadForms;
            account = RI_TestUtility.createAccount('Personal Test');
            insert account;
        }

        RestContext.request = constructRequest(false, 'PUT', account.Id);
        RestContext.response = new RestResponse();

        Test.startTest();
        {
            System.runAs(adminUser) {
                RI_LeadRestApi.updateAccount();
                System.assertEquals(200, RestContext.response.statusCode);
            }
        }
        Test.stopTest();
    }
    
    @IsTest
    private static void updateAccount_failure() {
        RestContext.request = constructRequest(true, 'PUT', null);
        RestContext.response = new RestResponse();

        Test.startTest();
        {
            RI_LeadRestApi.updateAccount();
            System.assertEquals(500, RestContext.response.statusCode);
        }
        Test.stopTest();
    }
    
    @IsTest
    private static void patchAccount_success() {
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
		Account account;
        System.runAs(adminUser) {
            Inbound_Lead_Form__c inboundLeadForm1 = createInboundLeadForm(adminUser);
            testInboundLeadForms.add(inboundLeadForm1);
            insert testInboundLeadForms;
            account = RI_TestUtility.createAccount('Personal Test');
            insert account;
        }

        RestContext.request = constructRequest(false, 'PATCH', account.Id);
        RestContext.response = new RestResponse();

        Test.startTest();
        {
            System.runAs(adminUser) {
                RI_LeadRestApi.patchAccount();
                System.assertEquals(200, RestContext.response.statusCode);
            }
        }
        Test.stopTest();
    }
    
    @IsTest
    private static void patchAccount_failure() {
        RestContext.request = constructRequest(true, 'PATCH', null);
        RestContext.response = new RestResponse();

        Test.startTest();
        {
            RI_LeadRestApi.patchAccount();
            System.assertEquals(500, RestContext.response.statusCode);
        }
        Test.stopTest();
    }

    private static RestRequest constructRequest(Boolean fail, String method, Id accountId) {
        RestRequest request = new RestRequest();
        if ( fail ) {
            RI_IncomingInboundLeadRequest inboundLeadRequest = new RI_IncomingInboundLeadRequest();
            inboundLeadRequest.insuranceType = 'invalid';

            request.requestBody = Blob.valueOf(JSON.serialize(inboundLeadRequest));
        } else {
            RI_IncomingInboundLeadRequest inboundLeadRequest = createRequest(testInboundLeadForms[0]);
            if(null != accountId){
                inboundLeadRequest.leadId = accountId;
            }
            request.requestBody = Blob.valueOf(JSON.serialize(inboundLeadRequest));
        }
        request.requestUri = URL.getOrgDomainUrl() + '/services/apexrest/v1/lead';
        request.httpMethod = method;
        return request;
    }

    private static Inbound_Lead_Form__c createInboundLeadForm(User user) {
        Inbound_Lead_Form__c inboundLeadForm = new Inbound_Lead_Form__c();
        inboundLeadForm.OwnerId = user.Id;
        inboundLeadForm.Active__c = true;
        inboundLeadForm.Name = 'Inbound Lead Form ' + String.valueOf(Math.random());
        inboundLeadForm.Source__c = 'Personal';
        inboundLeadForm.Template__c = 'Home;Auto';
        inboundLeadForm.UUID__c = 'External' + String.valueOf(Math.random());
        inboundLeadForm.QR_Code__c = 'http://qrcode.com/' + String.valueOf(Math.random());
        inboundLeadForm.Link__c = 'http://link.com/' + String.valueOf(Math.random());
        inboundLeadForm.Type__c = 'PERSONAL';

        return inboundLeadForm;
    }

    private static RI_IncomingInboundLeadRequest createRequest(Inbound_Lead_Form__c inboundLeadForm) {
        RI_IncomingInboundLeadRequest request = new RI_IncomingInboundLeadRequest();
        request.insuranceType = 'PERSONAL';
        request.agentEmail = 'admin@renegadeinsurance.com';
        request.businessName = 'Big Business';
        request.insuredFormId = inboundLeadForm.Id;
        request.interestedProducts = new List<String>{'HOME'};

        RI_Address address = new RI_Address();
        address.line1 = 'Line 123';
        address.line2 = 'line 2';
        address.city = 'Denver';
        address.stateCode = 'CO';
        address.zipCode = '80002';

        RI_ContactInfo contact = new RI_ContactInfo();
        contact.email = 'lead@email.com';
        contact.phoneNumber = '5553334444';
        contact.firstName = 'LeadFirst';
        contact.lastName = 'LeadLast';
        contact.address = address;

        request.contact = contact;

        RI_OpportunityDetail opportunityDetail = new RI_OpportunityDetail();
        RI_TruckingOpportunity truckingOpportunity = new RI_TruckingOpportunity();
        truckingOpportunity.numberOfTrailers = 3;
        truckingOpportunity.numberOfTrucks = 5;
        truckingOpportunity.dotNumber = 'DOT123';
        truckingOpportunity.motorCarrierNumber = 'MC2243';
        opportunityDetail.trucking = truckingOpportunity;
        request.opportunities.add(opportunityDetail);

        return request;
    }

}