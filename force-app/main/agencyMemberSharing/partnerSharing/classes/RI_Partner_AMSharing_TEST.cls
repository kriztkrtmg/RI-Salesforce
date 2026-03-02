@SuppressWarnings('PMD.NcssMethodCount')
@IsTest
private class RI_Partner_AMSharing_TEST {
    // Create Admin User
    private static User adminUser = RI_TestUtility.createAdminUser();

    // Create Users to add into Agency
    private static Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer'].Id;

    @IsTest
    static void sharePartnerOwnedByPlatformAgencyMembersToMembersOfSameAgency() {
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

        // As an individual User Create Partner Objects
        Partner__c partnerA;
        Partner__c partnerB;
        Partner__c partnerC;

        System.runAs(userA) {
            partnerA = RI_TestUtility.createPartner();
            partnerA.Name = 'Test PartnerA';
            partnerA.Email__c = 'partner.a@example.com';
            partnerA.Phone__c = '8889991111';
            partnerA.Id = null;
            insert partnerA;
        }

        System.runAs(userB) {
            partnerB = RI_TestUtility.createPartner();
            partnerB.Name = 'Test PartnerB';
            partnerB.Email__c = 'partner.b@example.com';
            partnerB.Phone__c = '8889992222';
            partnerB.Id = null;
            insert partnerB;
        }

        System.runAs(userC) {
            partnerC = RI_TestUtility.createPartner();
            partnerC.Name = 'Test PartnerC';
            partnerC.Email__c = 'partner.c@example.com';
            partnerC.Phone__c = '8889993333';
            partnerC.Id = null;
            insert partnerC;
        }

        // Test the Accessibility Scenarios before sharing batch execution
        System.runAs(userA) {
            Database.SaveResult userApartnerA = Database.update(partnerA, false);
            System.assertEquals(true, userApartnerA.isSuccess(), 'The update should be successful');

            Database.SaveResult userApartnerB = Database.update(partnerB, false);
            System.assertEquals(false, userApartnerB.isSuccess(), 'The update should not be successful');
        }

        System.runAs(userB) {
            Database.SaveResult userBpartnerB = Database.update(partnerB, false);
            System.assertEquals(true, userBpartnerB.isSuccess(), 'The update should be successful');

            Database.SaveResult userBpartnerC = Database.update(partnerC, false);
            System.assertEquals(false, userBpartnerC.isSuccess(), 'The update should not be successful');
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
        Database.executeBatch(new RI_Partner_AMSharing(platformAgencyId));
        Test.stopTest();

        // Test the Accessibility Scenarios after sharing batch execution
        System.runAs(userA) {
            Database.SaveResult userApartnerB = Database.update(partnerB, false);
            System.assertEquals(true, userApartnerB.isSuccess(), 'The update should be successful');

            Database.SaveResult userApartnerC = Database.update(partnerC, false);
            System.assertEquals(true, userApartnerC.isSuccess(), 'The update should be successful');
        }

        System.runAs(userB) {
            Database.SaveResult userBpartnerA = Database.update(partnerA, false);
            System.assertEquals(false, userBpartnerA.isSuccess(), 'The update should not be successful');

            Database.SaveResult userBpartnerC = Database.update(partnerC, false);
            System.assertEquals(true, userBpartnerC.isSuccess(), 'The update should be successful');
        }

        System.runAs(userC) {
            Database.SaveResult userCpartnerA = Database.update(partnerA, false);
            System.assertEquals(false, userCpartnerA.isSuccess(), 'The update should not be successful');

            Database.SaveResult userCpartnerB = Database.update(partnerB, false);
            System.assertEquals(false, userCpartnerB.isSuccess(), 'The update should not be successful');
        }
    }

    @IsTest
    static void sharePartnerOwnedByHiveAgencyMembersToMembersOfSameAgency() {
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

        // As an individual User Create Partner Objects
        Partner__c partnerD;
        Partner__c partnerE;
        Partner__c partnerF;

        System.runAs(userD) {
            partnerD = RI_TestUtility.createPartner();
            partnerD.Name = 'Test PartnerD';
            partnerD.Email__c = 'partner.d@example.com';
            partnerD.Phone__c = '8889994444';
            partnerD.Id = null;
            insert partnerD;
        }

        System.runAs(userE) {
            partnerE = RI_TestUtility.createPartner();
            partnerE.Name = 'Test PartnerE';
            partnerE.Email__c = 'partner.e@example.com';
            partnerE.Phone__c = '8889995555';
            partnerE.Id = null;
            insert partnerE;
        }

        System.runAs(userF) {
            partnerF = RI_TestUtility.createPartner();
            partnerF.Name = 'Test PartnerF';
            partnerF.Email__c = 'partner.f@example.com';
            partnerF.Phone__c = '8889996666';
            partnerF.Id = null;
            insert partnerF;
        }

        // Test the Accessibility Scenarios before sharing batch execution
        System.runAs(userE) {
            Database.SaveResult userEpartnerD = Database.update(partnerD, false);
            System.assertEquals(false, userEpartnerD.isSuccess(), 'The update should not be successful');

            Database.SaveResult userEpartnerE = Database.update(partnerE, false);
            System.assertEquals(true, userEpartnerE.isSuccess(), 'The update should be successful');
        }

        System.runAs(userF) {
            Database.SaveResult userFpartnerE = Database.update(partnerE, false);
            System.assertEquals(false, userFpartnerE.isSuccess(), 'The update should not be successful');

            Database.SaveResult userFpartnerF = Database.update(partnerF, false);
            System.assertEquals(true, userFpartnerF.isSuccess(), 'The update should be successful');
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
        Database.executeBatch(new RI_Partner_AMSharing(hiveAgencyId));
        Test.stopTest();

        // Test the Accessibility Scenarios after sharing batch execution
        System.runAs(userD) {
            Database.SaveResult userDpartnerE = Database.update(partnerE, false);
            System.assertEquals(true, userDpartnerE.isSuccess(), 'The update should be successful');

            Database.SaveResult userDpartnerF = Database.update(partnerF, false);
            System.assertEquals(true, userDpartnerF.isSuccess(), 'The update should be successful');
        }

        System.runAs(userE) {
            Database.SaveResult userEpartnerD = Database.update(partnerD, false);
            System.assertEquals(false, userEpartnerD.isSuccess(), 'The update should not be successful');

            Database.SaveResult userEpartnerF = Database.update(partnerF, false);
            System.assertEquals(true, userEpartnerF.isSuccess(), 'The update should be successful');
        }

        System.runAs(userF) {
            Database.SaveResult userFpartnerD = Database.update(partnerD, false);
            System.assertEquals(false, userFpartnerD.isSuccess(), 'The update should not be successful');

            Database.SaveResult userFpartnerE = Database.update(partnerE, false);
            System.assertEquals(false, userFpartnerE.isSuccess(), 'The update should not be successful');
        }
    }

    @IsTest
    static void sharePartnerOwnedByRetailAgencyMembersToMembersOfSameAgency() {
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

        // As an individual User Create Partner Objects
        Partner__c partnerG;
        Partner__c partnerH;
        Partner__c partnerI;

        System.runAs(userG) {
            partnerG = RI_TestUtility.createPartner();
            partnerG.Name = 'Test PartnerG';
            partnerG.Email__c = 'partner.g@example.com';
            partnerG.Phone__c = '8889997777';
            partnerG.Id = null;
            insert partnerG;
        }

        System.runAs(userH) {
            partnerH = RI_TestUtility.createPartner();
            partnerH.Name = 'Test PartnerH';
            partnerH.Email__c = 'partner.h@example.com';
            partnerH.Phone__c = '8889998888';
            partnerH.Id = null;
            insert partnerH;
        }

        System.runAs(userI) {
            partnerI = RI_TestUtility.createPartner();
            partnerI.Name = 'Test PartnerI';
            partnerI.Email__c = 'partner.i@example.com';
            partnerI.Phone__c = '8889999999';
            partnerI.Id = null;
            insert partnerI;
        }

        // Test the Accessibility Scenarios before sharing batch execution
        System.runAs(userH) {
            Database.SaveResult userHpartnerH = Database.update(partnerH, false);
            System.assertEquals(true, userHpartnerH.isSuccess(), 'The update should be successful');

            Database.SaveResult userHpartnerI = Database.update(partnerI, false);
            System.assertEquals(false, userHpartnerI.isSuccess(), 'The update should not be successful');
        }

        System.runAs(userI) {
            Database.SaveResult userIpartnerG = Database.update(partnerG, false);
            System.assertEquals(false, userIpartnerG.isSuccess(), 'The update should not be successful');

            Database.SaveResult userIpartnerI = Database.update(partnerI, false);
            System.assertEquals(true, userIpartnerI.isSuccess(), 'The update should be successful');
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
        Database.executeBatch(new RI_Partner_AMSharing(retailAgencyId));
        Test.stopTest();

        // Test the Accessibility Scenarios after sharing batch execution
        System.runAs(userG) {
            Database.SaveResult userGpartnerH = Database.update(partnerH, false);
            System.assertEquals(true, userGpartnerH.isSuccess(), 'The update should be successful');

            Database.SaveResult userGpartnerI = Database.update(partnerI, false);
            System.assertEquals(true, userGpartnerI.isSuccess(), 'The update should be successful');
        }

        System.runAs(userH) {
            Database.SaveResult userHpartnerG = Database.update(partnerG, false);
            System.assertEquals(true, userHpartnerG.isSuccess(), 'The update should be successful');

            Database.SaveResult userHpartnerI = Database.update(partnerI, false);
            System.assertEquals(true, userHpartnerI.isSuccess(), 'The update should be successful');
        }

        System.runAs(userI) {
            Database.SaveResult userIpartnerG = Database.update(partnerG, false);
            System.assertEquals(false, userIpartnerG.isSuccess(), 'The update should not be successful');

            Database.SaveResult userIpartnerH = Database.update(partnerH, false);
            System.assertEquals(false, userIpartnerH.isSuccess(), 'The update should not be successful');
        }
    }
}
