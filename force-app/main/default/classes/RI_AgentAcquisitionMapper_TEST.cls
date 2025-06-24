@isTest
public class RI_AgentAcquisitionMapper_TEST {
    @testSetup
    static void setupTestData() {
        Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer'].Id;

        User userProducer = RI_TestUtility.createUser('Primary', 'Producer', profileId);
        userProducer.Email = 'primary_producer@example.com';
        userProducer.Id = null;
        insert userProducer;

        // Create a test Account
        Account testAccount = RI_TestUtility.createEmployeeAccount('Employee Account', userProducer.Id);
        insert testAccount;

        Renegade_Org_Settings__c settings1 = new Renegade_Org_Settings__c(Renegade_Base_URL__c = 'https://example.com');
        RI_Synergy_Creds__c settings2 = new RI_Synergy_Creds__c(
            username__c = 'test',
            password__c = 'test',
            url__c = 'https://example.com/auth'
        );

        insert settings1;
        insert settings2;
    }

    @isTest
    static void testMapAgentAcquisitionForm() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());

        // Retrieve test data
        Account testAccount = [
            SELECT
                Id,
                Name,
                National_Producer_Number__c,
                Residence_Address__Street__s,
                Residence_Address__City__s,
                Residence_Address__StateCode__s,
                Residence_Address__PostalCode__s,
                Residence_Address__CountryCode__s,
                Mailing_Address__Street__s,
                Mailing_County__c,
                Misdemeanor_conviction_or_charge_status__c,
                Felony_conviction_deferral_or_charge__c,
                VRNA__Birthdate__c
            FROM Account
            LIMIT 1
        ];
        RI_IncomingInboundLeadRequest inboundLeadRequest = getTestInboundLeadRequest();

        // Call the method
        Account updatedAccount = RI_AgentAcquisitionMapper.mapAgentAcquisitionForm(testAccount, inboundLeadRequest);

        // Assertions
        System.assertEquals(
            '123456',
            updatedAccount.National_Producer_Number__c,
            'National Producer Number should be mapped'
        );
        System.assertEquals(
            '123 Main St',
            updatedAccount.Residence_Address__Street__s,
            'Residence Address should be mapped'
        );
        System.assertEquals('Test City', updatedAccount.Residence_Address__City__s, 'City should be mapped');
        System.assertEquals('CA', updatedAccount.Residence_Address__StateCode__s, 'State should be mapped');
        System.assertEquals('12345', updatedAccount.Residence_Address__PostalCode__s, 'Postal Code should be mapped');
        System.assertEquals('US', updatedAccount.Residence_Address__CountryCode__s, 'Country should be mapped');
        System.assertEquals(
            '789 Mailing Ave',
            updatedAccount.Mailing_Address__Street__s,
            'Mailing Address should be mapped'
        );
        System.assertEquals('Test County', updatedAccount.Mailing_County__c, 'County should be mapped');
        System.assertEquals(
            'Yes',
            updatedAccount.Misdemeanor_conviction_or_charge_status__c,
            'Misdemeanor conviction or charge status should be mapped'
        );
        System.assertEquals(
            'No',
            updatedAccount.Felony_conviction_deferral_or_charge__c,
            'Felony conviction deferral or charge should be mapped'
        );
    }

    @isTest
    static void testMapAgentAcquisitionFormNoOpportunities() {
        Test.setMock(HttpCalloutMock.class, new MockHttpResponseGenerator());

        Account testAccount = [SELECT Id, Name, National_Producer_Number__c FROM Account LIMIT 1];
        RI_IncomingInboundLeadRequest inboundLeadRequest = new RI_IncomingInboundLeadRequest();
        inboundLeadRequest.opportunities = null;

        Account updatedAccount = RI_AgentAcquisitionMapper.mapAgentAcquisitionForm(testAccount, inboundLeadRequest);

        // Verify no updates made to the account
        System.assertEquals(testAccount.Id, updatedAccount.Id, 'Account ID should not change');
        System.assertEquals(
            null,
            updatedAccount.National_Producer_Number__c,
            'National Producer Number should not be updated'
        );
    }

    // Utility method to retrieve test RI_IncomingInboundLeadRequest
    static RI_IncomingInboundLeadRequest getTestInboundLeadRequest() {
        // Create test RI_IncomingInboundLeadRequest and RI_OpportunityDetail
        RI_OpportunityDetail.AgentAcquisition agentAcquisition = new RI_OpportunityDetail.AgentAcquisition();
        agentAcquisition.npmNumber = '123456';

        // Create test RI_Address instances
        RI_Address residenceAddress = new RI_Address();
        residenceAddress.line1 = '123 Main St';
        residenceAddress.city = 'Test City';
        residenceAddress.stateCode = 'CA';
        residenceAddress.zipCode = '12345';
        residenceAddress.countryCode = 'US';
        agentAcquisition.residenceAddress = residenceAddress;

        RI_Address businessAddress = new RI_Address();
        businessAddress.line1 = '456 Business Rd';
        businessAddress.city = 'Business City';
        businessAddress.stateCode = 'NY';
        businessAddress.zipCode = '67890';
        businessAddress.countryCode = 'US';
        agentAcquisition.businessAddress = businessAddress;

        RI_Address mailingAddress = new RI_Address();
        mailingAddress.line1 = '789 Mailing Ave';
        mailingAddress.city = 'Mail City';
        mailingAddress.stateCode = 'TX';
        mailingAddress.zipCode = '54321';
        mailingAddress.countryCode = 'US';
        mailingAddress.county = 'Test County';
        agentAcquisition.mailingAddress = mailingAddress;

        agentAcquisition.mailingAddressIndicator = false;
        agentAcquisition.businessPhoneNumber = '123-456-7890';
        agentAcquisition.personalEmailAddress = 'test@test.com';
        agentAcquisition.dob = '946684800'; // Epoch for Jan 1, 2000
        agentAcquisition.misdemeanorIndicator = true;
        agentAcquisition.felonyIndicator = false;

        RI_OpportunityDetail opportunityDetail = new RI_OpportunityDetail();
        opportunityDetail.agentAcquisition = agentAcquisition;

        RI_IncomingInboundLeadRequest inboundLeadRequest = new RI_IncomingInboundLeadRequest();
        inboundLeadRequest.opportunities = new List<RI_OpportunityDetail>{ opportunityDetail };
        return inboundLeadRequest;
    }

    /**
     * @description Mock HTTP response generator
     */
    private class MockHttpResponseGenerator implements HttpCalloutMock {
        /**
         * @description Mock HTTP response generator
         * @param req HttpRequest
         * @return HttpResponse
         */
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody('{"status": "success"}');
            res.setStatusCode(200);
            return res;
        }
    }
}
