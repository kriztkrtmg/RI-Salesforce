/**
 * @description Test class for Sharing Framework
 * @author Sharing Framework
 * @group Sharing Framework
 */
@IsTest
@SuppressWarnings('PMD.ApexUnitTestClassShouldHaveRunAs')
private class RI_SharingFrameworkTest {
    /**
     * @description Creates a test user
     * @param profileName The name of the profile
     * @return User The test user
     */
    public static User createTestUser(String profileName) {
        Profile profile = [SELECT Id FROM Profile WHERE Name = :profileName LIMIT 1];
        return new User(
            FirstName = 'Test',
            LastName = 'User',
            Email = 'testuser@example.com',
            Username = 'testuser' + System.currentTimeMillis() + '@example.com',
            Alias = 'tuser',
            TimeZoneSidKey = 'America/New_York',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            ProfileId = profile.Id,
            LanguageLocaleKey = 'en_US'
        );
    }
    /**
     * @description Creates a test agency
     * @param name The name of the agency
     * @param type The type of the agency
     * @return Agency__c The test agency
     */
    public static Agency__c createTestAgency(String name, String type) {
        return new Agency__c(
            Name = name,
            Agency_Type__c = type,
            Agency_Status__c = RI_Agency_Member.AGENCY_MEMBER_STATUS_ACTIVE
        );
    }

    /**
     * @description Creates a test agency member
     * @param agencyId The ID of the agency
     * @param userId The ID of the user
     * @param role The role of the agency member
     * @return Agency_Member__c The test agency member
     */
    public static Agency_Member__c createTestAgencyMember(Id agencyId, Id userId, String role) {
        return new Agency_Member__c(Agency__c = agencyId, User__c = userId, Agency_Member_Role__c = role);
    }

    /**
     * @description Creates a test account
     * @param name The name of the account
     * @param ownerId The ID of the owner
     * @param branch The branch of the account
     * @return Account The test account
     */
    public static Account createTestAccount(String name, Id ownerId, String branch) {
        return new Account(Name = name, OwnerId = ownerId, Branch__c = branch);
    }

    /**
     * @description Creates a test policy
     * @param accountId The ID of the account
     * @param ownerId The ID of the owner
     * @param branch The branch of the policy
     * @return VRNA__Policy__c The test policy
     */
    public static VRNA__Policy__c createTestPolicy(Id accountId, Id ownerId, String branch) {
        return new VRNA__Policy__c(
            VRNA__Account__c = accountId,
            OwnerId = ownerId,
            VRNA__Branch__c = branch,
            VRNA__Status__c = 'Active'
        );
    }
}
