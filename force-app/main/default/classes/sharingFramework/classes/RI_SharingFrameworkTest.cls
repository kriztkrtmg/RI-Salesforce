/**
 * @description Test class for Sharing Framework
 * @author Ranjan Koirala
 * @group Sharing Framework
 */
@IsTest
@SuppressWarnings('PMD.ApexUnitTestClassShouldHaveRunAs')
public class RI_SharingFrameworkTest {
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
     * @param branch The branch of the account (can be null)
     * @return Account The test account
     */
    public static Account createTestAccount(String name, Id ownerId, String branch) {
        Account acc = new Account(Name = name, OwnerId = ownerId);
        // Only set Branch if provided and not empty
        if (String.isNotBlank(branch)) {
            acc.Branch__c = branch;
        }
        return acc;
    }

    /**
     * @description Creates a test policy
     * @param accountId The ID of the account
     * @param ownerId The ID of the owner
     * @param branch The branch of the policy (can be null)
     * @return VRNA__Policy__c The test policy
     */
    public static VRNA__Policy__c createTestPolicy(Id accountId, Id ownerId, String branch) {
        VRNA__Policy__c policy = new VRNA__Policy__c(
            VRNA__Account__c = accountId,
            OwnerId = ownerId,
            VRNA__Status__c = 'Active'
        );
        // Only set Branch if provided and not empty
        if (String.isNotBlank(branch)) {
            policy.VRNA__Branch__c = branch;
        }
        return policy;
    }

    /**
     * @description Creates a test inbound lead form with required fields
     * @param ownerId The ID of the owner
     * @return Inbound_Lead_Form__c The test inbound lead form
     */
    public static Inbound_Lead_Form__c createTestIBLF(Id ownerId) {
        return new Inbound_Lead_Form__c(OwnerId = ownerId, Type__c = 'Personal', Template__c = 'Auto');
    }

    /**
     * @description Gets a valid Branch picklist value for Account
     * Tries to find an existing Branch value, or returns null if none found
     * @param agencyId Optional agency ID to get dependent picklist values
     * @return String A valid Branch value or null
     */
    public static String getValidBranchValueForAccount(Id agencyId) {
        try {
            // Try to get picklist values from schema
            Schema.DescribeFieldResult fieldResult = Account.Branch__c.getDescribe();
            List<Schema.PicklistEntry> picklistEntries = fieldResult.getPicklistValues();

            if (!picklistEntries.isEmpty()) {
                // Return the first available value
                return picklistEntries[0].getValue();
            }
        } catch (Exception e) {
            // If schema access fails, try querying existing records
        }

        // Fallback: Query for an existing Branch value
        try {
            List<Account> accounts = [
                SELECT Branch__c
                FROM Account
                WHERE Branch__c != NULL
                LIMIT 1
            ];
            if (!accounts.isEmpty() && accounts[0].Branch__c != null) {
                return accounts[0].Branch__c;
            }
        } catch (Exception e) {
            // If query fails, return null
        }

        return null;
    }

    /**
     * @description Gets a valid Branch picklist value for Policy
     * Tries to find an existing Branch value, or returns null if none found
     * @param agencyId Optional agency ID to get dependent picklist values
     * @return String A valid Branch value or null
     */
    public static String getValidBranchValueForPolicy(Id agencyId) {
        try {
            // Try to get picklist values from schema
            Schema.DescribeFieldResult fieldResult = VRNA__Policy__c.VRNA__Branch__c.getDescribe();
            List<Schema.PicklistEntry> picklistEntries = fieldResult.getPicklistValues();

            if (!picklistEntries.isEmpty()) {
                // Return the first available value
                return picklistEntries[0].getValue();
            }
        } catch (Exception e) {
            // If schema access fails, try querying existing records
        }

        // Fallback: Query for an existing Branch value
        try {
            List<VRNA__Policy__c> policies = [
                SELECT VRNA__Branch__c
                FROM VRNA__Policy__c
                WHERE VRNA__Branch__c != NULL
                LIMIT 1
            ];
            if (!policies.isEmpty() && policies[0].VRNA__Branch__c != null) {
                return policies[0].VRNA__Branch__c;
            }
        } catch (Exception e) {
            // If query fails, return null
        }

        return null;
    }
}
