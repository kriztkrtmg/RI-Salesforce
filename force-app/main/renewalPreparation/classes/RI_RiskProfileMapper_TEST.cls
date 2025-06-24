@isTest
private class RI_RiskProfileMapper_TEST {
    @testSetup
    private static void setupTestData() {
        // Create testAccount
        Account testAccount = RI_TestUtility.createAccount('Test Account');
        insert testAccount;

        // Create  Policy
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
        insert policy;
    }
    @isTest
    static void testMapRiskProfileFromOpportunityInsert() {
        // Query Account
        Id accId = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1].Id;

        // Query Policy
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c WHERE VRNA__Account__c = :accId LIMIT 1];

        // Create RenewalPreparation mock
        RI_OpportunityDetail.RenewalPreparation renewal = new RI_OpportunityDetail.RenewalPreparation();
        renewal.changeInUser = true;
        renewal.changeInVehicle = true;
        renewal.driveMoreOrLess = 'More';
        renewal.recentClaim = true;
        renewal.recentTrafficViolation = false;
        renewal.roadsideRentalReimbursement = true;
        renewal.vehicleForDelivery = false;
        renewal.youthfulDriver = true;
        renewal.usageBasedInsurance = true;
        renewal.renovationsInLast12Months = true;
        renewal.newValuablesAdded = true;
        renewal.updatedSafetyFeatures = false;
        renewal.rentedProperty = true;
        renewal.smartHomeDevices = false;
        renewal.interestedInFloodEarthquakeServiceLine = true;

        // Create Opportunity Detail mock
        RI_OpportunityDetail detail = new RI_OpportunityDetail();
        detail.renewalPreparation = renewal;

        // Create Contact mock
        RI_ContactInfo contact = new RI_ContactInfo();
        contact.changeInContact = true;

        // Create lead request with opportunity and contact
        RI_IncomingInboundLeadRequest leadRequest = new RI_IncomingInboundLeadRequest();
        leadRequest.opportunities = new List<RI_OpportunityDetail>{ detail };
        leadRequest.contact = contact;

        // Run the mapper
        Test.startTest();
        Risk_Profile__c result = RI_RiskProfileMapper.mapRiskProfileFromOpportunity(policy.Id, leadRequest);
        Test.stopTest();

        // Assertions
        System.assertNotEquals(null, result, 'Mapped Risk_Profile__c should not be null');
        System.assertEquals(
            true,
            result.Any_new_drivers_or_operators__c,
            'Any_new_drivers_or_operators__c should be true'
        );
        System.assertEquals('More', result.Driving_frequency_change__c, 'Driving_frequency_change__c should be More');
        System.assertEquals(
            true,
            result.Any_changes_in_contact_info__c,
            'Any_changes_in_contact_info__c should be true'
        );

        // Confirm it was inserted and linked to policy
        VRNA__Policy__c updatedPolicy = [SELECT Id, Risk_Profile__c FROM VRNA__Policy__c WHERE Id = :policy.Id];
        System.assertEquals(result.Id, updatedPolicy.Risk_Profile__c, 'Risk profile should be linked to the policy');
    }

    @isTest
    static void testMapRiskProfileFromOpportunityUpdate() {
        // Query Account
        Id accId = [SELECT Id FROM Account WHERE Name = 'Test Account' LIMIT 1].Id;

        // Query Policy
        VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c WHERE VRNA__Account__c = :accId LIMIT 1];

        Risk_Profile__c existingProfile = new Risk_Profile__c(Policy__c = policy.Id);
        insert existingProfile;

        // Attach to policy
        policy.Risk_Profile__c = existingProfile.Id;
        update policy;

        // Setup mock data
        RI_OpportunityDetail.RenewalPreparation renewal = new RI_OpportunityDetail.RenewalPreparation();
        renewal.changeInUser = false;
        renewal.changeInVehicle = false;

        RI_OpportunityDetail detail = new RI_OpportunityDetail();
        detail.renewalPreparation = renewal;

        RI_ContactInfo contact = new RI_ContactInfo();
        contact.changeInContact = false;

        RI_IncomingInboundLeadRequest leadRequest = new RI_IncomingInboundLeadRequest();
        leadRequest.opportunities = new List<RI_OpportunityDetail>{ detail };
        leadRequest.contact = contact;

        // Call mapper
        Test.startTest();
        Risk_Profile__c result = RI_RiskProfileMapper.mapRiskProfileFromOpportunity(policy.Id, leadRequest);
        Test.stopTest();

        System.assertEquals(existingProfile.Id, result.Id, 'Should reuse the existing risk profile');
        System.assertEquals(
            false,
            result.Any_changes_in_contact_info__c,
            'Any_changes_in_contact_info__c should be false'
        );
    }
}
