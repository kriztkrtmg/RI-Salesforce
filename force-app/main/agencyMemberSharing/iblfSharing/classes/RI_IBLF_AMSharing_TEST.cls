@SuppressWarnings('PMD.NcssMethodCount')
@IsTest
private class RI_IBLF_AMSharing_TEST {
    // Create Admin User
    private static User adminUser = RI_TestUtility.createAdminUser();

    // Create User Profile
    private static Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer'].Id;

    @IsTest
    static void shareIBLFOwnedByPlatformAgencyMembersToMembersOfSameAgency() {
        Id platformAgencyId;

        // Create Users to add into Platform Agency
        User userA = RI_TestUtility.createUser('Test', 'UserA', profileId);
        userA.Username = 'test.user.a@yopmail.com';
        userA.Email = 'test.user.a@yopmail.com';
        userA.Id = null;

        User userB = RI_TestUtility.createUser('Test', 'UserB', profileId);
        userB.Username = 'test.user.b@yopmail.com';
        userB.Email = 'test.user.b@yopmail.com';
        userB.Id = null;

        User userC = RI_TestUtility.createUser('Test', 'UserC', profileId);
        userC.Username = 'test.user.c@yopmail.com';
        userC.Email = 'test.user.c@yopmail.com';
        userC.Id = null;

        List<User> userListPlatform = new List<User>();
        userListPlatform.add(userA);
        userListPlatform.add(userB);
        userListPlatform.add(userC);
        insert userListPlatform;

        // As an individual User Create IBLF Objects
        Inbound_Lead_Form__c iblfA;
        Inbound_Lead_Form__c iblfB;
        Inbound_Lead_Form__c iblfC;

        System.runAs(userA) {
            iblfA = RI_TestUtility.createInboundLeadForm();
            iblfA.Name = 'IBLF A';
            insert iblfA;
        }

        System.runAs(userB) {
            iblfB = RI_TestUtility.createInboundLeadForm();
            iblfB.Name = 'IBLF B';
            insert iblfB;
        }

        System.runAs(userC) {
            iblfC = RI_TestUtility.createInboundLeadForm();
            iblfC.Name = 'IBLF C';
            insert iblfC;
        }

        // Test the Accessibility Scenarios before sharing batch execution
        System.runAs(userA) {
            Database.SaveResult userAiblfA = Database.update(iblfA, false);
            System.assertEquals(true, userAiblfA.isSuccess(), 'The update should be successful');

            Database.SaveResult userAiblfB = Database.update(iblfB, false);
            System.assertEquals(false, userAiblfB.isSuccess(), 'The update should not be successful');
        }

        System.runAs(userB) {
            Database.SaveResult userBiblfB = Database.update(iblfB, false);
            System.assertEquals(true, userBiblfB.isSuccess(), 'The update should be successful');

            Database.SaveResult userBiblfC = Database.update(iblfC, false);
            System.assertEquals(false, userBiblfC.isSuccess(), 'The update should not be successful');
        }

        // Create Platform Agency And Add Different Users Into It
        System.runAs(adminUser) {
            Agency__c platformAgency = new Agency__c(Agency_Type__c = 'Platform', Agency_Status__c = 'Active');
            platformAgency.Name = 'PlatformTest';
            platformAgency.Id = null;
            insert platformAgency;

            platformAgencyId = platformAgency.Id;

            Agency_Member__c memberA = new Agency_Member__c(
                User__c = userA.Id,
                Agency__c = platformAgency.Id,
                Agency_Member_Role__c = 'Agency Manager'
            );

            Agency_Member__c memberB = new Agency_Member__c(
                User__c = userB.Id,
                Agency__c = platformAgency.Id,
                Agency_Member_Role__c = 'Producer'
            );

            Agency_Member__c memberC = new Agency_Member__c(
                User__c = userC.Id,
                Agency__c = platformAgency.Id,
                Agency_Member_Role__c = 'Subproducer',
                Primary_Producer__c = userB.Id
            );

            List<Agency_Member__c> agencyMemberListPlatform = new List<Agency_Member__c>();
            agencyMemberListPlatform.add(memberA);
            agencyMemberListPlatform.add(memberB);
            agencyMemberListPlatform.add(memberC);
            insert agencyMemberListPlatform;
        }

        // Execute the batch
        Test.startTest();
        Database.executeBatch(new RI_IBLF_AMSharing(platformAgencyId));
        Test.stopTest();

        // Test the Accessibility Scenarios after sharing batch execution
        System.runAs(userA) {
            Database.SaveResult userAiblfB = Database.update(iblfB, false);
            System.assertEquals(true, userAiblfB.isSuccess(), 'The update should be successful');

            Database.SaveResult userAiblfC = Database.update(iblfC, false);
            System.assertEquals(true, userAiblfC.isSuccess(), 'The update should be successful');
        }

        System.runAs(userB) {
            Database.SaveResult userBiblfA = Database.update(iblfA, false);
            System.assertEquals(false, userBiblfA.isSuccess(), 'The update should not be successful');

            Database.SaveResult userBiblfC = Database.update(iblfC, false);
            System.assertEquals(true, userBiblfC.isSuccess(), 'The update should be successful');
        }

        System.runAs(userC) {
            Database.SaveResult userCiblfA = Database.update(iblfA, false);
            System.assertEquals(false, userCiblfA.isSuccess(), 'The update should not be successful');

            Database.SaveResult userCiblfB = Database.update(iblfB, false);
            System.assertEquals(false, userCiblfB.isSuccess(), 'The update should not be successful');
        }
    }

    @IsTest
    static void shareIBLFOwnedByHiveAgencyMembersToMembersOfSameAgency() {
        Id hiveAgencyId;

        // Create Users to add into Hive Agency
        User userD = RI_TestUtility.createUser('Test', 'UserD', profileId);
        userD.Username = 'test.user.d@yopmail.com';
        userD.Email = 'test.user.d@yopmail.com';
        userD.Id = null;

        User userE = RI_TestUtility.createUser('Test', 'UserE', profileId);
        userE.Username = 'test.user.e@yopmail.com';
        userE.Email = 'test.user.e@yopmail.com';
        userE.Id = null;

        User userF = RI_TestUtility.createUser('Test', 'UserF', profileId);
        userF.Username = 'test.user.f@yopmail.com';
        userF.Email = 'test.user.f@yopmail.com';
        userF.Id = null;

        List<User> userListHive = new List<User>();
        userListHive.add(userD);
        userListHive.add(userE);
        userListHive.add(userF);
        insert userListHive;

        // As an individual User Create IBLF Objects
        Inbound_Lead_Form__c iblfD;
        Inbound_Lead_Form__c iblfE;
        Inbound_Lead_Form__c iblfF;

        System.runAs(userD) {
            iblfD = RI_TestUtility.createInboundLeadForm();
            iblfD.Name = 'IBLF D';
            insert iblfD;
        }

        System.runAs(userE) {
            iblfE = RI_TestUtility.createInboundLeadForm();
            iblfE.Name = 'IBLF E';
            insert iblfE;
        }

        System.runAs(userF) {
            iblfF = RI_TestUtility.createInboundLeadForm();
            iblfF.Name = 'IBLF F';
            insert iblfF;
        }

        // Test the Accessibility Scenarios before sharing batch execution
        System.runAs(userE) {
            Database.SaveResult userEiblfD = Database.update(iblfD, false);
            System.assertEquals(false, userEiblfD.isSuccess(), 'The update should not be successful');

            Database.SaveResult userEiblfE = Database.update(iblfE, false);
            System.assertEquals(true, userEiblfE.isSuccess(), 'The update should be successful');
        }

        System.runAs(userF) {
            Database.SaveResult userFiblfE = Database.update(iblfE, false);
            System.assertEquals(false, userFiblfE.isSuccess(), 'The update should not be successful');

            Database.SaveResult userFiblfF = Database.update(iblfF, false);
            System.assertEquals(true, userFiblfF.isSuccess(), 'The update should be successful');
        }

        // Create Hive Agency And Add Different Users Into It
        System.runAs(adminUser) {
            Agency__c hiveAgency = new Agency__c(Agency_Type__c = 'Hive', Agency_Status__c = 'Active');
            hiveAgency.Name = 'HiveTest';
            hiveAgency.Id = null;
            insert hiveAgency;

            hiveAgencyId = hiveAgency.Id;

            Agency_Member__c memberD = new Agency_Member__c(
                User__c = userD.Id,
                Agency__c = hiveAgency.Id,
                Agency_Member_Role__c = 'Hive Manager'
            );

            Agency_Member__c memberE = new Agency_Member__c(
                User__c = userE.Id,
                Agency__c = hiveAgency.Id,
                Agency_Member_Role__c = 'Producer'
            );

            Agency_Member__c memberF = new Agency_Member__c(
                User__c = userF.Id,
                Agency__c = hiveAgency.Id,
                Agency_Member_Role__c = 'Subproducer',
                Primary_Producer__c = userE.Id
            );

            List<Agency_Member__c> agencyMemberListHive = new List<Agency_Member__c>();
            agencyMemberListHive.add(memberD);
            agencyMemberListHive.add(memberE);
            agencyMemberListHive.add(memberF);
            insert agencyMemberListHive;
        }

        // Execute the batch
        Test.startTest();
        Database.executeBatch(new RI_IBLF_AMSharing(hiveAgencyId));
        Test.stopTest();

        // Test the Accessibility Scenarios after sharing batch execution
        System.runAs(userD) {
            Database.SaveResult userDiblfE = Database.update(iblfE, false);
            System.assertEquals(true, userDiblfE.isSuccess(), 'The update should be successful');

            Database.SaveResult userDiblfF = Database.update(iblfF, false);
            System.assertEquals(true, userDiblfF.isSuccess(), 'The update should be successful');
        }

        System.runAs(userE) {
            Database.SaveResult userEiblfD = Database.update(iblfD, false);
            System.assertEquals(false, userEiblfD.isSuccess(), 'The update should not be successful');

            Database.SaveResult userEiblfF = Database.update(iblfF, false);
            System.assertEquals(true, userEiblfF.isSuccess(), 'The update should be successful');
        }

        System.runAs(userF) {
            Database.SaveResult userFiblfD = Database.update(iblfD, false);
            System.assertEquals(false, userFiblfD.isSuccess(), 'The update should not be successful');

            Database.SaveResult userFiblfE = Database.update(iblfE, false);
            System.assertEquals(false, userFiblfE.isSuccess(), 'The update should not be successful');
        }
    }

    @IsTest
    static void shareIBLFOwnedByRetailAgencyMembersToMembersOfSameAgency() {
        Id retailAgencyId;

        // Create Users to add into Retail Agency
        User userG = RI_TestUtility.createUser('Test', 'UserG', profileId);
        userG.Username = 'test.user.g@yopmail.com';
        userG.Email = 'test.user.g@yopmail.com';
        userG.Id = null;

        User userH = RI_TestUtility.createUser('Test', 'userH', profileId);
        userH.Username = 'test.user.h@yopmail.com';
        userH.Email = 'test.user.h@yopmail.com';
        userH.Id = null;

        User userI = RI_TestUtility.createUser('Test', 'userI', profileId);
        userI.Username = 'test.user.i@yopmail.com';
        userI.Email = 'test.user.i@yopmail.com';
        userI.Id = null;

        List<User> userListRetail = new List<User>();
        userListRetail.add(userG);
        userListRetail.add(userH);
        userListRetail.add(userI);
        insert userListRetail;

        // As an individual User Create IBLF Objects
        Inbound_Lead_Form__c iblfG;
        Inbound_Lead_Form__c iblfH;
        Inbound_Lead_Form__c iblfI;

        System.runAs(userG) {
            iblfG = RI_TestUtility.createInboundLeadForm();
            iblfG.Name = 'IBLF G';
            insert iblfG;
        }

        System.runAs(userH) {
            iblfH = RI_TestUtility.createInboundLeadForm();
            iblfH.Name = 'IBLF H';
            insert iblfH;
        }

        System.runAs(userI) {
            iblfI = RI_TestUtility.createInboundLeadForm();
            iblfI.Name = 'IBLF I';
            insert iblfI;
        }

        // Test the Accessibility Scenarios before sharing batch execution
        System.runAs(userH) {
            Database.SaveResult userHiblfH = Database.update(iblfH, false);
            System.assertEquals(true, userHiblfH.isSuccess(), 'The update should be successful');

            Database.SaveResult userHiblfI = Database.update(iblfI, false);
            System.assertEquals(false, userHiblfI.isSuccess(), 'The update should not be successful');
        }

        System.runAs(userI) {
            Database.SaveResult userIiblfG = Database.update(iblfG, false);
            System.assertEquals(false, userIiblfG.isSuccess(), 'The update should not be successful');

            Database.SaveResult userIiblfI = Database.update(iblfI, false);
            System.assertEquals(true, userIiblfI.isSuccess(), 'The update should be successful');
        }

        // Create Retail Agency And Add Different Users Into It
        System.runAs(adminUser) {
            Agency__c retailAgency = new Agency__c(Agency_Type__c = 'Retail', Agency_Status__c = 'Active');
            retailAgency.Name = 'RetailTest';
            retailAgency.Id = null;
            insert retailAgency;

            retailAgencyId = retailAgency.Id;

            Agency_Member__c memberG = new Agency_Member__c(
                User__c = userG.Id,
                Agency__c = retailAgency.Id,
                Agency_Member_Role__c = 'Agency Manager'
            );

            Agency_Member__c memberH = new Agency_Member__c(
                User__c = userH.Id,
                Agency__c = retailAgency.Id,
                Agency_Member_Role__c = 'Producer'
            );

            Agency_Member__c memberI = new Agency_Member__c(
                User__c = userI.Id,
                Agency__c = retailAgency.Id,
                Agency_Member_Role__c = 'Subproducer',
                Primary_Producer__c = userH.Id
            );

            List<Agency_Member__c> agencyMemberListRetail = new List<Agency_Member__c>();
            agencyMemberListRetail.add(memberG);
            agencyMemberListRetail.add(memberH);
            agencyMemberListRetail.add(memberI);
            insert agencyMemberListRetail;
        }

        // Execute the batch
        Test.startTest();
        Database.executeBatch(new RI_IBLF_AMSharing(retailAgencyId));
        Test.stopTest();

        // Test the Accessibility Scenarios after sharing batch execution
        System.runAs(userG) {
            Database.SaveResult userGiblfH = Database.update(iblfH, false);
            System.assertEquals(true, userGiblfH.isSuccess(), 'The update should be successful');

            Database.SaveResult userGiblfI = Database.update(iblfI, false);
            System.assertEquals(true, userGiblfI.isSuccess(), 'The update should be successful');
        }

        System.runAs(userH) {
            Database.SaveResult userHiblfG = Database.update(iblfG, false);
            System.assertEquals(true, userHiblfG.isSuccess(), 'The update should be successful');

            Database.SaveResult userHiblfI = Database.update(iblfI, false);
            System.assertEquals(true, userHiblfI.isSuccess(), 'The update should be successful');
        }

        System.runAs(userI) {
            Database.SaveResult userIiblfG = Database.update(iblfG, false);
            System.assertEquals(false, userIiblfG.isSuccess(), 'The update should not be successful');

            Database.SaveResult userIiblfH = Database.update(iblfH, false);
            System.assertEquals(false, userIiblfH.isSuccess(), 'The update should not be successful');
        }
    }
}
