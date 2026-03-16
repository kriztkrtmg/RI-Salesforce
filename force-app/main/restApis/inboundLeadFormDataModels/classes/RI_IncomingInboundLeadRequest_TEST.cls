@SuppressWarnings('PMD.VariableNamingConventions')
@IsTest
private class RI_IncomingInboundLeadRequest_TEST {
    private static Id EMPLOYEE_ACCOUNT = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
        .get('Employee')
        .getRecordTypeId();

    private static List<Profile> adminProfiles = [
        SELECT Id
        FROM Profile
        WHERE Name = 'System Administrator'
    ];

    @IsTest
    private static void testConstructAccount() {
        List<Profile> adminProfiles = [
            SELECT Id
            FROM Profile
            WHERE Name = 'System Administrator'
        ];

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
            MobilePhone = '3035555555'
        );
        insert adminUser;

        Account createdAccount = null;

        Inbound_Lead_Form__c inboundLeadForm = null;

        System.runAs(adminUser) {
            inboundLeadForm = createInboundLeadForm(adminUser);
            inboundLeadForm.Source__c = 'Website - Facebook';
            insert inboundLeadForm;
        }

        Test.startTest();

        RI_IncomingInboundLeadRequest request = createRequest(inboundLeadForm);

        createdAccount = request.createAccount();

        Test.stopTest();

        System.assertNotEquals(null, createdAccount, 'An account should be created from the inbound lead form request');
        System.assertEquals(
            createdAccount.Name,
            request.contact.firstName + ' ' + request.contact.lastName,
            'Account Name should match with the contact first and last name'
        );
        System.assertEquals(
            'Website - Facebook',
            createdAccount.VRNA__Referral_Source__c,
            'Account Source not mapped properly.'
        );
    }

    @IsTest
    private static void testUpdateAccount() {
        List<Profile> adminProfiles = [
            SELECT Id
            FROM Profile
            WHERE Name = 'System Administrator'
        ];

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
            MobilePhone = '3035555555'
        );
        insert adminUser;

        Inbound_Lead_Form__c inboundLeadForm;

        Account account;

        System.runAs(adminUser) {
            inboundLeadForm = createInboundLeadForm(adminUser);

            insert inboundLeadForm;

            account = RI_TestUtility.createAccount('Test');

            insert account;
        }

        RI_IncomingInboundLeadRequest request = createRequest(inboundLeadForm);
        request.leadId = account.Id;

        Test.startTest();
        Account updatedAccount = request.updateLead();
        Test.stopTest();

        System.assertEquals(
            updatedAccount.Name,
            request.contact.firstName + ' ' + request.contact.lastName,
            'Account Name should match with the contact first and last name'
        );
    }

    @IsTest
    private static void testUpdateLeadForExistingPolicyPreservesPrimaryProducer() {
        List<Profile> adminProfiles = [
            SELECT Id
            FROM Profile
            WHERE Name = 'System Administrator'
        ];

        User primaryProducer = new User(
            Username = 'producer@renegadeinsurance.com',
            Email = 'producer@renegadeinsurance.com',
            LastName = 'Producer',
            Alias = 'prod',
            TimeZoneSidKey = 'America/Los_Angeles',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = adminProfiles[0].Id,
            MobilePhone = '3035555555'
        );
        insert primaryProducer;

        User formSender = new User(
            Username = 'sender@renegadeinsurance.com',
            Email = 'sender@renegadeinsurance.com',
            LastName = 'Sender',
            Alias = 'send',
            TimeZoneSidKey = 'America/Los_Angeles',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = adminProfiles[0].Id,
            MobilePhone = '3035555556'
        );
        insert formSender;

        Inbound_Lead_Form__c inboundLeadForm;
        Account account;
        VRNA__Policy__c policy;

        System.runAs(primaryProducer) {
            inboundLeadForm = createInboundLeadForm(primaryProducer);
            insert inboundLeadForm;

            account = RI_TestUtility.createAccount('Test Account');
            account.OwnerId = primaryProducer.Id;
            account.Agency__c = 'Renegade Insurance LLC';
            account.Branch__c = 'Platform';
            insert account;

            policy = RI_TestUtility.createPolicy(account.Id, 'Pre-Qualification', false);
            policy.VRNA__Primary_Producer__c = primaryProducer.Id;
            policy.VRNA__Agency__c = 'Renegade Insurance LLC';
            policy.VRNA__Branch__c = 'Platform';
            policy.OwnerId = primaryProducer.Id;
            insert policy;
        }

        RI_IncomingInboundLeadRequest request = createRequest(inboundLeadForm);
        request.leadId = policy.Id;
        request.agentEmail = formSender.Email;

        Test.startTest();
        request.updateLead();
        Test.stopTest();

        VRNA__Policy__c updatedPolicy = [
            SELECT Id, VRNA__Primary_Producer__c, VRNA__Agency__c, VRNA__Branch__c, OwnerId
            FROM VRNA__Policy__c
            WHERE Id = :policy.Id
        ];
        System.assertEquals(
            primaryProducer.Id,
            updatedPolicy.VRNA__Primary_Producer__c,
            'Policy Primary Producer should be preserved when intake form is submitted by a different user'
        );
        System.assertEquals(
            'Renegade Insurance LLC',
            updatedPolicy.VRNA__Agency__c,
            'Policy Agency should be preserved when intake form is submitted by a different user'
        );
        System.assertEquals(
            'Platform',
            updatedPolicy.VRNA__Branch__c,
            'Policy Branch should be preserved when intake form is submitted by a different user'
        );
        System.assertEquals(
            primaryProducer.Id,
            updatedPolicy.OwnerId,
            'Policy Owner should be preserved when intake form is submitted by a different user'
        );
    }

    @IsTest
    private static void testPatchAccount() {
        List<Profile> adminProfiles = [
            SELECT Id
            FROM Profile
            WHERE Name = 'System Administrator'
        ];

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
            MobilePhone = '3035555555'
        );
        insert adminUser;

        Inbound_Lead_Form__c inboundLeadForm;

        Account account;

        System.runAs(adminUser) {
            inboundLeadForm = createInboundLeadForm(adminUser);

            insert inboundLeadForm;

            account = RI_TestUtility.createAccount('Personal Test');

            insert account;
        }

        RI_IncomingInboundLeadRequest request = new RI_IncomingInboundLeadRequest();
        request.interestedProducts = new List<String>{ 'HOME' };
        request.leadId = account.Id;

        Test.startTest();
        Account patchedAccount = request.patchAccount();
        Test.stopTest();

        System.assertEquals(
            'Homeowners',
            patchedAccount.VRNA__Target_LOBs__c.replaceAll('^;+|;+$', ''),
            'Target LOBs should match with interested products.'
        );
    }

    @TestVisible
    private static RI_IncomingInboundLeadRequest createRequest(Inbound_Lead_Form__c inboundLeadForm) {
        String jsonString =
            '{"contact":{"firstName":"Test","lastName":"Test","gender":"MALE","phoneNumber":"9852223190","email":"test@yopmail.com","maritalStatus":"SINGLE","address":{"line1":"2663 Pinto Dr","city":"Duluth","county":"Gwinnett","stateCode":"GA","zipCode":"30096","countryCode":"US"}},"opportunities":[{"productType":"AUTO","priorPolicy":{"priorPolicyIndicator":true,"carrierCode":"TRAVELERS","totalPremium":789,"policyTermCode":"6","claimDocument":{},"insuranceStatus":"CURRENTLYINSURED"},"auto":{"drivers":[{"selectionIndicator":true,"licenseStatus":"VALID","ageAtFirstLicense":19,"primaryDriverIndicator":true,"driverId":"65082d5d17213079e726191d","firstName":"Sandance","lastName":"NotSoJung","gender":"MALE","phoneNumber":"9852223190","email":"sandancenotsojung@yopmail.com","licensedState":"GA","maritalStatus":"SINGLE","occupationClass":"AG2","address":{"line1":"2663 Pinto Dr","city":"Duluth","county":"Gwinnett","stateCode":"GA","zipCode":"30096","countryCode":"US"}}],"vehicles":[{"make":"HONDA","year":"2020","model":"ACCORD EX","vehicleTypeCode":"1HGCV1F45L1111111","vehicleUsageCode":"COMMUTE","oneWayDistance":10,"annualMileage":12000,"ownershipCode":"OWNNOPAYMENT","newVehicleIndicator":true,"rideShareIndicator":false,"address":{"line1":"2663 Pinto Dr","city":"Duluth","county":"Gwinnett","stateCode":"GA","zipCode":"30096","countryCode":"US"},"attributes":{"make":"HONDA","model":"ACCORD EX","year":"2020","antiLock":"","bodyType":"","vehicleType":"","turbo":false,"fuelType":"","maker":"HONDA","modelGroupCode":0,"modelCode":0,"passSeatRestraint":"","airBags":"","antiTheft":"","truckSize":"","uniqueSymCode":0,"convertible":false,"hatchback":false,"fourWheelDrive":false,"frontWd":false,"msrp":0,"numOfCyl":0,"numOfDoors":0},"primaryDriverId":"65082d5d17213079e726191d","vehicleId":"65082d860a6e6002ab2e39d6"}]}},{"productType":"HOME","priorPolicy":{"priorPolicyIndicator":true,"carrierCode":"SAFECO","totalPremium":789,"policyTermCode":"6","claimDocument":{}},"home":{"purchaseAmount":200000,"trampolineOnPremisesIndicator":false,"solidFuelHeaterIndicator":false,"swimmingPoolIndicator":false,"hotTubIndicator":false,"address":{"line1":"2663 Pinto Dr","city":"Duluth","county":"Gwinnett","stateCode":"GA","zipCode":"30096","countryCode":"US"},"occupancy":{},"construction":{"yearBuilt":"1984","buildingArea":1368,"numberOfStories":"ONESTORY","numberOfFullBaths":4,"numberOfHalfBaths":2,"primaryHeatSource":"CENTRALELECTRIC","constructionType":"BRICKVENEER","constructionStyle":"COLONIAL","foundationType":"BASEMENTFINISHED","roofMaterialType":"ASPHALT","roofShapeType":"GABLE"},"inspectionValuation":{"garageType":"ATTACHED","numberOfGarages":"1"},"buildingProtection":{"burglarProtectionDeviceIndicator":true,"fireProtectionDeviceIndicator":true,"sprinklerProtectionDeviceIndicator":false,"fireExtinguishersIndicator":true,"smokeDetectionDeviceIndicator":false,"doorLockIndicator":true,"fireProtectionClassCode":"MASONRY","numberOfFireDivisions":1},"buildingImprovement":{"roofingSystemUpdateIndicator":true,"roofingUpdatedType":"PARTIAL","roofingUpdatedYear":"2019","heatingSystemUpdateIndicator":false,"electricalSystemUpdateIndicator":false,"plumbingSystemUpdateIndicator":false},"animalExposure":{"animalExposureIndicator":false,"biteHistoryIndicator":false,"animals":["none"]}}}]},' +
            '"insuranceType":"PERSONAL"}';

        RI_IncomingInboundLeadRequest request = (RI_IncomingInboundLeadRequest) JSON.deserialize(
            jsonString,
            RI_IncomingInboundLeadRequest.class
        );

        request.insuranceType = 'PERSONAL';
        request.agentEmail = 'admin@renegadeinsurance.com';
        request.businessName = 'Big Business';
        request.insuredFormId = inboundLeadForm.Id;

        RI_IncomingInboundLeadRequest.NaicsCodeInfo naicsCodeInfo = new RI_IncomingInboundLeadRequest.NaicsCodeInfo();
        naicsCodeInfo.code = 'NAICS123';
        naicsCodeInfo.description = 'business description';
        naicsCodeInfo.title = 'Naics Title';
        request.naicsCode = naicsCodeInfo;

        request.numberOfPartTimeEmployees = 10;
        request.numberOfFullTimeEmployees = 20;
        request.website = 'https://website.com';
        request.contactVia = 'EMAIL';
        request.contactTime = '3-6PM';
        request.yearlyRevenue = 1204323.00;
        request.yearlyPayroll = 324033.00;
        request.startedYear = '2007';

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

    @IsTest
    private static void testInsertAndHandleDuplicateAccount() {
        // Create test data
        List<Profile> adminProfiles = [
            SELECT Id
            FROM Profile
            WHERE Name = 'System Administrator'
        ];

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
            MobilePhone = '3035555555'
        );
        insert adminUser;

        Inbound_Lead_Form__c inboundLeadForm = null;

        System.runAs(adminUser) {
            inboundLeadForm = createInboundLeadForm(adminUser);
            insert inboundLeadForm;
        }

        Test.startTest();

        RI_IncomingInboundLeadRequest request = createRequest(inboundLeadForm);

        Account createdAccount = request.createAccount();

        Account duplicateCreatedAccount = request.createAccount();

        Test.stopTest();

        List<Account> accounts = [SELECT Id FROM Account];

        // Assertions
        System.assertEquals(true, accounts.size() >= 1, 'Accounts should be created');

        //System.assertEquals(createdAccount.Id, duplicateCreatedAccount.Id, 'Duplicate account should be the original');
    }

    @IsTest
    private static void testMapAccountOwnerForAssignedEmployee() {
        User adminUser = createAdminUser();
        insert adminUser;

        Inbound_Lead_Form__c inboundLeadForm = createMarketingIBLF();
        insert inboundLeadForm;

        Website_Lead_Assignment__c websiteLeadAssignment = createWLA(adminUser.Id);
        insert websiteLeadAssignment;

        RI_IncomingInboundLeadRequest request = createRequest(inboundLeadForm);

        Account leadAccount = RI_TestUtility.createAccount('Lead Account');
        leadAccount.Creation_Source__c = 'ILF';
        leadAccount.Inbound_Lead_Form__c = inboundLeadForm.Id;
        insert leadAccount;

        User accountOwner;
        Test.startTest();
        accountOwner = request.mapAccountOwner(leadAccount, inboundLeadForm, true);
        Test.stopTest();

        System.assertEquals(
            adminUser.Id,
            accountOwner.Id,
            'Lead Account should be assigned to employee with same resident state'
        );
    }

    @IsTest
    private static void testMapAccountOwnerForNoAssignedEmployee() {
        User adminUser = createAdminUser();
        insert adminUser;

        Inbound_Lead_Form__c inboundLeadForm = createMarketingIBLF();
        insert inboundLeadForm;

        RI_IncomingInboundLeadRequest request = createRequest(inboundLeadForm);

        Account leadAccount = RI_TestUtility.createAccount('Lead Account');
        leadAccount.Creation_Source__c = 'ILF';
        leadAccount.Inbound_Lead_Form__c = inboundLeadForm.Id;
        insert leadAccount;

        User accountOwner;
        Test.startTest();
        accountOwner = request.mapAccountOwner(leadAccount, inboundLeadForm, true);
        Test.stopTest();

        System.assertEquals(
            adminUser.Id,
            accountOwner.Id,
            'Lead Account should be assigned to IBLF owner if employee account is not found'
        );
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

    @TestVisible
    private static Inbound_Lead_Form__c createMarketingIBLF() {
        Inbound_Lead_Form__c inboundLeadForm = RI_TestUtility.createInboundLeadForm();
        inboundLeadForm.Is_Marketing__c = true;
        return inboundLeadForm;
    }

    @TestVisible
    private static User createAdminUser() {
        return new User(
            Username = 'admin@renegadeinsurance.com',
            Email = 'admin@renegadeinsurance.com',
            LastName = 'Admin',
            Alias = 'admin',
            TimeZoneSidKey = 'America/Los_Angeles',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = adminProfiles[0].Id,
            MobilePhone = '3035555555'
        );
    }

    private static Account createEmployeeAccount(Id employeeUserId) {
        Account employeeAccount = RI_TestUtility.createAccount('Employee Account');
        employeeAccount.RecordTypeId = EMPLOYEE_ACCOUNT;
        employeeAccount.Resident_State__c = 'Georgia';
        employeeAccount.VRNA__Producers_User_Record__c = employeeUserId;
        employeeAccount.VRNA__Active_Employee__c = true;
        return employeeAccount;
    }

    private static Website_Lead_Assignment__c createWLA(Id userId) {
        Website_Lead_Assignment__c wla = new Website_Lead_Assignment__c();
        wla.Insured_State__c = 'GA';
        wla.Lead_Assignee__c = userId;
        return wla;
    }
}
