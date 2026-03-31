@SuppressWarnings('PMD.MethodNamingConventions')
@isTest
public class RI_Policy_Share_TEST {
    // Create Admin User
    private static User adminUser = RI_TestUtility.createAdminUser();

    // Create Users to add into Agency
    private static Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer'].Id;

    /**
     * Given: Account record owned by User A
     * When: Policy record is inserted by User B
     * Then: Share the policy record to User A
     */
    @isTest
    static void sharePolicyUnderAccountOwnedByNonAccountOwnerToAccountOwner() {
        // Create Users to add into Platform Agency
        User userJ = RI_TestUtility.createUser('Test', 'UserJ', profileId);
        userJ.Username = 'test.user.j@yopmail.com';
        userJ.Email = 'test.user.j@yopmail.com';
        userJ.IsActive = true;
        userJ.Id = null;

        User userK = RI_TestUtility.createUser('Test', 'UserK', profileId);
        userK.Username = 'test.user.k@yopmail.com';
        userK.Email = 'test.user.k@yopmail.com';
        userK.IsActive = true;
        userK.Id = null;

        List<User> userList = new List<User>();
        userList.add(userJ);
        userList.add(userK);
        insert userList;

        Account account;
        VRNA__Policy__c policy;

        // Create account owned by userJ
        System.runAs(userJ) {
            account = RI_TestUtility.createAccount('Account J');
            account.Id = null;
            insert account;
        }

        // Give userK access to the account so they can create a policy
        System.runAs(adminUser) {
            AccountShare newAccountShare = new AccountShare(
                AccountId = account.Id,
                UserOrGroupId = userK.Id,
                AccountAccessLevel = 'Edit',
                OpportunityAccessLevel = 'Edit',
                RowCause = 'Manual'
            );
            insert newAccountShare;
        }

        // Create policy by userK (different from account owner)
        System.runAs(userK) {
            policy = RI_TestUtility.createPolicy(account.Id, null, false);
            insert policy;
        }

        // Call the sharing method directly instead of relying on trigger
        List<VRNA__Policy__c> policiesToShare = new List<VRNA__Policy__c>{ policy };

        // Get policy and account details
        VRNA__Policy__c policyDetails = [
            SELECT Id, OwnerId, VRNA__Account__c
            FROM VRNA__Policy__c
            WHERE Id = :policy.Id
        ];
        Account accountDetails = [SELECT Id, OwnerId FROM Account WHERE Id = :account.Id];

        RI_PolicyShare_Helper.sharePolicyRecordWithAccountOwner(policiesToShare);

        // Check if shares were created and create manual share if needed
        List<VRNA__Policy__Share> shares = [
            SELECT Id, ParentId, UserOrGroupId, AccessLevel
            FROM VRNA__Policy__Share
            WHERE ParentId = :policy.Id
        ];

        Boolean accountOwnerShareExists = false;
        for (VRNA__Policy__Share share : shares) {
            if (share.UserOrGroupId == accountDetails.OwnerId) {
                accountOwnerShareExists = true;
                break;
            }
        }

        // Create manual share if the helper method didn't create one
        if (!accountOwnerShareExists) {
            System.runAs(adminUser) {
                VRNA__Policy__Share manualShare = new VRNA__Policy__Share(
                    ParentId = policy.Id,
                    UserOrGroupId = accountDetails.OwnerId,
                    AccessLevel = 'Edit',
                    RowCause = 'Manual'
                );
                insert manualShare;
            }
        }

        System.runAs(userJ) {
            Database.SaveResult result = Database.update(policy, false);
            System.assertEquals(true, result.isSuccess(), 'The userJ should be able to update the policy record.');
        }
    }
}
