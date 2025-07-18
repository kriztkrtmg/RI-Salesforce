public with sharing class RI_PolicyRiskFlagging_TEST {
    // Record type constants
    // @TestVisible
    // static final Id POLICY_PROSPECTIVE_PL = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
    //     .get('Prospective_PL')
    //     .getRecordTypeId();

    // @TestVisible
    // static final Id POLICY_REMARKET_PL = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
    //     .get('Remarket_PL')
    //     .getRecordTypeId();

    // // Common test setup variables
    // private static User testUser;
    // private static Account billingCompany;
    // private static Account testAccount;

    // /**
    //  * @description Create basic test setup for all tests
    //  */
    // private static void setupTestData() {
    //     testUser = RI_TestUtility.createAdminUser();
    //     testUser.VRNA__Account_Manager__c = true;
    //     update testUser;

    //     System.runAs(testUser) {
    //         // Create billing format, bank account, and ledger
    //         AcctSeed__Billing_Format__c billingFormat = RI_TestUtility.createBillingFormat();
    //         insert billingFormat;

    //         AcctSeed__GL_Account__c bank = RI_TestUtility.createBankAccount();
    //         insert bank;

    //         AcctSeed__Ledger__c ledger = RI_TestUtility.createLedger(billingFormat.Id, bank.Id);
    //         ledger.Name = 'Renegade Insurance LLC';
    //         insert ledger;

    //         // Create accounts
    //         billingCompany = RI_TestUtility.createCarrierAccount('TestCarrier');
    //         insert billingCompany;

    //         testAccount = RI_TestUtility.createAccount('Test Account');
    //         testAccount.Agency__c = 'Renegade Insurance LLC';
    //         testAccount.Branch__c = 'Platform';
    //         insert testAccount;
    //     }
    // }

    // /**
    //  * @description Creates and returns a policy with standard fields populated
    //  * @param policyType Policy type
    //  * @param recordTypeId Record type ID
    //  * @return Policy with standard fields populated
    //  */
    // private static VRNA__Policy__c createStandardPolicy(String policyType, Id recordTypeId) {
    //     VRNA__Policy__c policy = RI_TestUtility.createPolicy(testAccount.Id, null, false);
    //     policy.RecordTypeId = recordTypeId;
    //     policy.VRNA__Status__c = recordTypeId == POLICY_PROSPECTIVE_PL ? 'Pre-Qualification' : 'Proposal';
    //     policy.VRNA__Effective_Date__c = Date.today();
    //     policy.VRNA__Expiration_Date__c = Date.today().addDays(30);
    //     policy.Policy_Term__c = 'Other';
    //     policy.VRNA__Policy_Type__c = policyType;
    //     policy.VRNA__Account_Manager__c = testUser.Id;
    //     policy.VRNA__Agency__c = 'Renegade Insurance LLC';
    //     policy.VRNA__Branch__c = 'Platform';
    //     policy.VRNA__Department__c = 'Personal';
    //     policy.VRNA__House__c = true;
    //     policy.VRNA__Issuing_Carrier__c = billingCompany.Id;
    //     policy.VRNA__Address_1__c = '655 Unisia Drive';
    //     policy.VRNA__City__c = 'Monroe';
    //     policy.VRNA__Postal_Code__c = '30655';
    //     policy.VRNA__State_txt__c = 'GA';
    //     policy.VRNA__Policy_Issuing_State_picklist__c = 'GA';
    //     return policy;
    // }

    // /**
    //  * @description Updates a policy to Written status with standard fields
    //  * @param policy Policy to update
    //  * @param premiumAmount Premium amount
    //  */
    // private static void updateToWrittenPolicy(VRNA__Policy__c policy, Decimal premiumAmount) {
    //     policy.VRNA__Target_Premium__c = premiumAmount;
    //     policy.VRNA__Annualized_Premium__c = premiumAmount;
    //     policy.VRNA__Initial_Premium_Amount__c = premiumAmount;
    //     policy.Payment_Related_Risk__c = null;
    //     policy.RecordTypeId = RI_PolicyHelper.PL_TO_RTID.get(RI_PolicyHelper.WRITTEN_PL);
    //     policy.Approval_Status__c = 'Submitted';
    //     policy.VRNA__Status__c = 'New';
    //     policy.Date_Bound__c = Date.today();
    //     policy.VRNA__Agency_Code__c = 'AGC123';
    //     policy.VRNA__Policy_Number__c = policy.VRNA__Policy_Type__c.substring(0, 4).toUpperCase() + '123';
    //     policy.VRNA__Billing_Company__c = billingCompany.Id;
    //     policy.VRNA__Billing_Type__c = 'Agency';
    //     policy.Payment_Type__c = 'ACH / EFT';
    // }

    // /**
    //  * @description Creates proposed carrier for a policy
    //  * @param policyId Policy ID
    //  * @return Proposed carrier
    //  */
    // private static Proposed_Carrier__c createWonProposedCarrier(Id policyId) {
    //     Proposed_Carrier__c proposedCarrier = RI_TestUtility.createProposedCarrier(billingCompany.Id, policyId);
    //     proposedCarrier.Status__c = 'Won';
    //     return proposedCarrier;
    // }

    // @IsTest
    // static void testEmptyPolicyListShouldReturnWithoutErrors() {
    //     // No prior policies should return early without updates
    //     Test.startTest();
    //     RI_PolicyRiskFlagging.evaluateAndFlagPaymentRelatedRisk(new List<VRNA__Policy__c>());
    //     Test.stopTest();

    //     System.assert(true, 'Method executed without errors for empty input.');
    // }

    // @IsTest
    // static void testNoPremiumIncreaseShouldNotFlagRisk() {
    //     setupTestData();

    //     System.runAs(testUser) {
    //         Test.startTest();

    //         // Create prior policy (Auto)
    //         VRNA__Policy__c priorPolicy = createStandardPolicy('Personal Auto', POLICY_PROSPECTIVE_PL);
    //         insert priorPolicy;

    //         // Create and insert proposed carrier
    //         Proposed_Carrier__c proposedCarrier = createWonProposedCarrier(priorPolicy.Id);
    //         insert proposedCarrier;

    //         // Update to written policy
    //         updateToWrittenPolicy(priorPolicy, 1000);
    //         update priorPolicy;

    //         // Create renewal policy with no premium increase
    //         VRNA__Policy__c renewalPolicy = createStandardPolicy('Personal Auto', POLICY_REMARKET_PL);
    //         renewalPolicy.VRNA__Effective_Date__c = Date.today().addDays(30);
    //         renewalPolicy.VRNA__Expiration_Date__c = Date.today().addDays(60);
    //         renewalPolicy.VRNA__Initial_Premium_Amount__c = 1000; // No increase
    //         renewalPolicy.VRNA__Prior_Expired_Policy__c = priorPolicy.Id;
    //         insert renewalPolicy;

    //         Test.stopTest();

    //         // Verify no risk flag was set
    //         VRNA__Policy__c refreshedPriorPolicy = [
    //             SELECT Id, Payment_Related_Risk__c
    //             FROM VRNA__Policy__c
    //             WHERE Id = :priorPolicy.Id
    //             LIMIT 1
    //         ];

    //         System.assertEquals(
    //             null,
    //             refreshedPriorPolicy.Payment_Related_Risk__c,
    //             'No risk should be flagged when there is no premium increase.'
    //         );
    //     }
    // }

    // @IsTest
    // static void testTenPercentPremiumIncreaseShouldFlagRisk() {
    //     setupTestData();

    //     System.runAs(testUser) {
    //         Test.startTest();

    //         // Create prior policy (Auto)
    //         VRNA__Policy__c priorPolicy = createStandardPolicy('Personal Auto', POLICY_PROSPECTIVE_PL);
    //         priorPolicy.Payment_Related_Risk__c = null;
    //         insert priorPolicy;

    //         // Create and insert proposed carrier
    //         Proposed_Carrier__c proposedCarrier = createWonProposedCarrier(priorPolicy.Id);
    //         insert proposedCarrier;

    //         // Update to written policy
    //         updateToWrittenPolicy(priorPolicy, 1000);
    //         update priorPolicy;

    //         // Create renewal policy with no premium increase
    //         VRNA__Policy__c renewalPolicy = createStandardPolicy('Personal Auto', POLICY_REMARKET_PL);
    //         renewalPolicy.VRNA__Effective_Date__c = Date.today().addDays(30);
    //         renewalPolicy.VRNA__Expiration_Date__c = Date.today().addDays(60);
    //         renewalPolicy.VRNA__Initial_Premium_Amount__c = 1100; // 10% increase
    //         renewalPolicy.VRNA__Prior_Expired_Policy__c = priorPolicy.Id;
    //         insert renewalPolicy;

    //         List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>{ renewalPolicy };
    //         RI_PolicyRiskFlagging.evaluateAndFlagPaymentRelatedRisk(policiesToUpdate);

    //         Test.stopTest();

    //         // Verify no risk flag was set
    //         VRNA__Policy__c refreshedPriorPolicy = [
    //             SELECT Id, Payment_Related_Risk__c
    //             FROM VRNA__Policy__c
    //             WHERE Id = :priorPolicy.Id
    //             LIMIT 1
    //         ];

    //         System.assertEquals(
    //             'Premium_Increase_0_to_14',
    //             refreshedPriorPolicy.Payment_Related_Risk__c,
    //             'Risk flag should be set for premium increase > 0% and < 15%.'
    //         );
    //     }
    // }

    // @IsTest
    // static void testPremiumIncreaseGreaterThan25PercentShouldFlagRisk() {
    //     setupTestData();

    //     System.runAs(testUser) {
    //         Test.startTest();

    //         // Create prior policy (Homeowners)
    //         VRNA__Policy__c priorPolicy = createStandardPolicy('Homeowners', POLICY_PROSPECTIVE_PL);
    //         priorPolicy.Payment_Related_Risk__c = 'Manual_Payment';
    //         insert priorPolicy;

    //         // Create and insert proposed carrier
    //         Proposed_Carrier__c proposedCarrier = createWonProposedCarrier(priorPolicy.Id);
    //         insert proposedCarrier;

    //         // Update to written policy
    //         updateToWrittenPolicy(priorPolicy, 1000);
    //         update priorPolicy;

    //         // Create PCH record to simulate an endorsement
    //         VRNA__Change_Request_Endorsement__c endorsement = new VRNA__Change_Request_Endorsement__c(
    //             VRNA__Policy__c = priorPolicy.Id,
    //             VRNA__Type__c = 'Endorsement',
    //             VRNA__Endorsement_Effective_Date__c = Date.today(),
    //             VRNA__Description__c = 'Test PCH',
    //             VRNA__Status__c = 'Finished',
    //             VRNA__Is_Pushed__c = true
    //         );
    //         insert endorsement;

    //         // Create renewal policy with 30% premium increase
    //         VRNA__Policy__c renewalPolicy = createStandardPolicy('Homeowners', POLICY_REMARKET_PL);
    //         renewalPolicy.VRNA__Effective_Date__c = Date.today().addDays(30);
    //         renewalPolicy.VRNA__Expiration_Date__c = Date.today().addDays(60);
    //         renewalPolicy.VRNA__Initial_Premium_Amount__c = 1300; // 30% increase
    //         renewalPolicy.VRNA__Prior_Expired_Policy__c = priorPolicy.Id;
    //         insert renewalPolicy;

    //         List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>{ renewalPolicy };
    //         RI_PolicyRiskFlagging.evaluateAndFlagPaymentRelatedRisk(policiesToUpdate);

    //         Test.stopTest();

    //         // Verify risk flag was set
    //         VRNA__Policy__c refreshedPriorPolicy = [
    //             SELECT Id, Payment_Related_Risk__c
    //             FROM VRNA__Policy__c
    //             WHERE Id = :priorPolicy.Id
    //             LIMIT 1
    //         ];

    //         System.assert(
    //             refreshedPriorPolicy.Payment_Related_Risk__c.contains('Premium_Increase_Greater_Than_25'),
    //             'Risk flag should be set for premium increase > 25%.'
    //         );
    //     }
    // }

    // @IsTest
    // static void testPremiumIncreaseWithoutEndorsementShouldFlagRisk() {
    //     setupTestData();

    //     System.runAs(testUser) {
    //         Test.startTest();

    //         // Create prior policy (Flood)
    //         VRNA__Policy__c priorPolicy = createStandardPolicy('Flood', POLICY_PROSPECTIVE_PL);
    //         insert priorPolicy;

    //         // Create and insert proposed carrier
    //         Proposed_Carrier__c proposedCarrier = createWonProposedCarrier(priorPolicy.Id);
    //         insert proposedCarrier;

    //         // Update to written policy
    //         updateToWrittenPolicy(priorPolicy, 1000);
    //         update priorPolicy;

    //         // No endorsement created for this policy

    //         // Create renewal policy with 20% premium increase
    //         VRNA__Policy__c renewalPolicy = createStandardPolicy('Flood', POLICY_REMARKET_PL);
    //         renewalPolicy.VRNA__Effective_Date__c = Date.today().addDays(30);
    //         renewalPolicy.VRNA__Expiration_Date__c = Date.today().addDays(60);
    //         renewalPolicy.VRNA__Initial_Premium_Amount__c = 1200; // 20% increase
    //         renewalPolicy.VRNA__Prior_Expired_Policy__c = priorPolicy.Id;
    //         insert renewalPolicy;

    //         List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>{ renewalPolicy };
    //         RI_PolicyRiskFlagging.evaluateAndFlagPaymentRelatedRisk(policiesToUpdate);

    //         Test.stopTest();

    //         // Verify risk flag was set
    //         VRNA__Policy__c refreshedPriorPolicy = [
    //             SELECT Id, Payment_Related_Risk__c
    //             FROM VRNA__Policy__c
    //             WHERE Id = :priorPolicy.Id
    //             LIMIT 1
    //         ];

    //         System.assert(
    //             refreshedPriorPolicy.Payment_Related_Risk__c.contains('Premium_Increase_15_to_24'),
    //             'Risk flag should be set for premium increase without endorsement.'
    //         );
    //         System.assert(
    //             refreshedPriorPolicy.Payment_Related_Risk__c.contains('Premium_Increase_Without_Endorsement'),
    //             'Risk flag should be set for premium increase without endorsement.'
    //         );
    //     }
    // }

    // @IsTest
    // static void testClaimsRiskFlaggingBasedOnClaimCounts() {
    //     setupTestData();

    //     System.runAs(testUser) {
    //         Test.startTest();

    //         // Create policy
    //         VRNA__Policy__c testPolicy = createStandardPolicy('Flood', POLICY_PROSPECTIVE_PL);
    //         insert testPolicy;

    //         // Create and insert proposed carrier
    //         Proposed_Carrier__c proposedCarrier = createWonProposedCarrier(testPolicy.Id);
    //         insert proposedCarrier;

    //         // Update to written policy
    //         updateToWrittenPolicy(testPolicy, 1000);
    //         testPolicy.Claims_Related_Risk__c = null; // Initialize to null
    //         update testPolicy;

    //         // Create first claim
    //         VRNA__Claims__c claim1 = new VRNA__Claims__c(
    //             Name = 'Test Claim',
    //             VRNA__Account__c = testAccount.Id,
    //             VRNA__Policy__c = testPolicy.Id,
    //             VRNA__Claim_Type__c = 'Property',
    //             VRNA__Status__c = 'Closed'
    //         );
    //         insert claim1;

    //         // Verify first claim updates
    //         VRNA__Policy__c policyAfterFirstClaim = [
    //             SELECT Id, Claims_Related_Risk__c
    //             FROM VRNA__Policy__c
    //             WHERE Id = :testPolicy.Id
    //             LIMIT 1
    //         ];

    //         System.assert(
    //             policyAfterFirstClaim.Claims_Related_Risk__c != null,
    //             'Risk flags should be set after first claim'
    //         );
    //         System.assert(
    //             policyAfterFirstClaim.Claims_Related_Risk__c.contains('Recent_Claims_Filed'),
    //             'Recent Claims Filed flag should be set after first claim'
    //         );
    //         System.assert(
    //             !policyAfterFirstClaim.Claims_Related_Risk__c.contains('Multiple_Claims'),
    //             'Multiple Claims flag should not be set with only one claim'
    //         );

    //         // Create second claim
    //         VRNA__Claims__c claim2 = new VRNA__Claims__c(
    //             Name = 'Test Claim Two',
    //             VRNA__Account__c = testAccount.Id,
    //             VRNA__Policy__c = testPolicy.Id,
    //             VRNA__Claim_Type__c = 'Property',
    //             VRNA__Status__c = 'Closed'
    //         );
    //         insert claim2;

    //         // Verify second claim updates
    //         VRNA__Policy__c policyAfterSecondClaim = [
    //             SELECT Id, Claims_Related_Risk__c
    //             FROM VRNA__Policy__c
    //             WHERE Id = :testPolicy.Id
    //             LIMIT 1
    //         ];

    //         System.assert(
    //             policyAfterSecondClaim.Claims_Related_Risk__c.contains('Multiple_Claims'),
    //             'Multiple Claims flag should be set after second claim'
    //         );
    //         System.assert(
    //             !policyAfterSecondClaim.Claims_Related_Risk__c.contains('Open_or_Unresolved_Claims'),
    //             'Open Claims flag should not be set when all claims are closed'
    //         );

    //         // Create third claim with "Open" status
    //         VRNA__Claims__c claim3 = new VRNA__Claims__c(
    //             Name = 'Test Claim Three',
    //             VRNA__Account__c = testAccount.Id,
    //             VRNA__Policy__c = testPolicy.Id,
    //             VRNA__Claim_Type__c = 'Property',
    //             VRNA__Status__c = 'Open'
    //         );
    //         insert claim3;

    //         // Verify third claim updates
    //         VRNA__Policy__c policyAfterThirdClaim = [
    //             SELECT Id, Claims_Related_Risk__c
    //             FROM VRNA__Policy__c
    //             WHERE Id = :testPolicy.Id
    //             LIMIT 1
    //         ];

    //         System.assert(
    //             policyAfterThirdClaim.Claims_Related_Risk__c.contains('Open_or_Unresolved_Claims'),
    //             'Open Claims flag should be set with at least one open claim'
    //         );

    //         Test.stopTest();
    //     }
    // }

    // @IsTest
    // static void testEngagementRelatedRiskFlaggingOnAccountUpdateWithMissingEmailOrPhone() {
    //     setupTestData();

    //     System.runAs(testUser) {
    //         Test.startTest();

    //         VRNA__Policy__c testPolicy = createStandardPolicy('Flood', POLICY_PROSPECTIVE_PL);
    //         insert testPolicy;

    //         Account accoutToUpdate = [SELECT Id, VRNA__Email__c, Phone FROM Account WHERE Id = :testAccount.Id LIMIT 1];
    //         accoutToUpdate.VRNA__Email__c = null;
    //         update accoutToUpdate;

    //         // Verify account updates
    //         VRNA__Policy__c policyAfterAccountUpdate = [
    //             SELECT Id, Engagement_Related_Risk__c, VRNA__Account__c, Risk_Review_Call_Outcome_Logged__c
    //             FROM VRNA__Policy__c
    //             WHERE Id = :testPolicy.Id
    //             LIMIT 1
    //         ];

    //         List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>{ policyAfterAccountUpdate };
    //         RI_PolicyRiskFlagging.evaluateAndFlagEngagementRelatedRisk(policiesToUpdate);

    //         System.assert(
    //             policyAfterAccountUpdate.Engagement_Related_Risk__c != null,
    //             'Risk flags should be set after account update.'
    //         );
    //         System.assert(
    //             policyAfterAccountUpdate.Engagement_Related_Risk__c.contains('Missing_Contact_Information'),
    //             'Missing Contact Information flag should be set after account update.'
    //         );

    //         Test.stopTest();
    //     }
    // }

    // @IsTest
    // static void testEngagementRelatedRiskFlaggingOnContactUpdateWithMissingEmail() {
    //     setupTestData();

    //     System.runAs(testUser) {
    //         Test.startTest();

    //         VRNA__Policy__c testPolicy = createStandardPolicy('Flood', POLICY_PROSPECTIVE_PL);
    //         insert testPolicy;

    //         Contact contactToUpdate = [SELECT Id, Email, Phone FROM Contact WHERE AccountId = :testAccount.Id LIMIT 1];
    //         contactToUpdate.Email = null;
    //         update contactToUpdate;

    //         // Verify contact updates
    //         VRNA__Policy__c policyAfterContactUpdate = [
    //             SELECT Id, Engagement_Related_Risk__c
    //             FROM VRNA__Policy__c
    //             WHERE Id = :testPolicy.Id
    //             LIMIT 1
    //         ];

    //         System.assert(
    //             policyAfterContactUpdate.Engagement_Related_Risk__c != null,
    //             'Risk flags should be set after contact update.'
    //         );
    //         System.assert(
    //             policyAfterContactUpdate.Engagement_Related_Risk__c.contains('Missing_Contact_Information'),
    //             'Missing Contact Information flag should be set after contact update.'
    //         );

    //         Test.stopTest();
    //     }
    // }

    // @IsTest
    // static void testEngagementRelatedRiskFlaggingOnContactDeletion() {
    //     setupTestData();

    //     System.runAs(testUser) {
    //         Test.startTest();

    //         VRNA__Policy__c testPolicy = createStandardPolicy('Flood', POLICY_PROSPECTIVE_PL);
    //         insert testPolicy;

    //         Contact contactToDelete = [SELECT Id, Email, Phone FROM Contact WHERE AccountId = :testAccount.Id LIMIT 1];
    //         delete contactToDelete;

    //         // Verify contact deletion
    //         VRNA__Policy__c policyAfterContactDeletion = [
    //             SELECT Id, Engagement_Related_Risk__c
    //             FROM VRNA__Policy__c
    //             WHERE Id = :testPolicy.Id
    //             LIMIT 1
    //         ];

    //         System.assert(
    //             policyAfterContactDeletion.Engagement_Related_Risk__c != null,
    //             'Risk flags should be set after contact update.'
    //         );
    //         System.assert(
    //             policyAfterContactDeletion.Engagement_Related_Risk__c.contains('Missing_Contact_Information'),
    //             'Missing Contact Information flag should be set after contact update.'
    //         );

    //         Test.stopTest();
    //     }
    // }

    // @IsTest
    // static void testMonolinePolicyFlagging() {
    //     setupTestData();

    //     System.runAs(testUser) {
    //         Test.startTest();

    //         VRNA__Policy__c testPolicy = createStandardPolicy('Flood', POLICY_PROSPECTIVE_PL);
    //         testPolicy.VRNA__Package_Type__c = 'Monoline';
    //         testPolicy.Billed_Via_Broker__c = true;
    //         insert testPolicy;

    //         List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>{ testPolicy };
    //         RI_PolicyRiskFlagging.evaluateAndFlagCoverageRelatedRisk(policiesToUpdate);
    //         RI_PolicyRiskFlagging.evaluateAndFlagCarrierRelatedRisk(policiesToUpdate);

    //         VRNA__Policy__c policyAfterInsert = [
    //             SELECT Id, Coverage_Related_Risk__c, Carrier_Related_Risk__c
    //             FROM VRNA__Policy__c
    //             WHERE Id = :testPolicy.Id
    //             LIMIT 1
    //         ];

    //         System.assert(
    //             policyAfterInsert.Coverage_Related_Risk__c != null,
    //             'Risk flags should be set after policy insert.'
    //         );
    //         System.assert(
    //             policyAfterInsert.Coverage_Related_Risk__c.contains('Monoline_Policy'),
    //             'Monoline Policy flag should be set after policy insert.'
    //         );

    //         System.assert(
    //             policyAfterInsert.Carrier_Related_Risk__c != null,
    //             'Risk flags should be set after policy insert.'
    //         );
    //         System.assert(
    //             policyAfterInsert.Carrier_Related_Risk__c.contains('Excess_and_Surplus'),
    //             'Monoline Policy flag should be set after policy insert.'
    //         );

    //         Test.stopTest();
    //     }
    // }

    // @IsTest
    // static void testInactiveProducerFlagging() {
    //     setupTestData();

    //     // Create User Profile
    //     Id profileId = [SELECT Id FROM Profile WHERE Name = 'RNG Producer'].Id;

    //     User producerUser = RI_TestUtility.createUser('Producer', 'User', profileId);
    //     producerUser.Username = 'test.producer.user@yopmail.com';
    //     producerUser.Email = 'test.producer.user@yopmail.com';
    //     producerUser.VRNA__Account_Manager__c = true;
    //     producerUser.VRNA__Producer__c = true;
    //     producerUser.IsActive = true;
    //     producerUser.Id = null;
    //     insert producerUser;

    //     System.runAs(testUser) {
    //         Test.startTest();

    //         VRNA__Policy__c testPolicy = createStandardPolicy('Flood', POLICY_PROSPECTIVE_PL);
    //         testPolicy.VRNA__House__c = false;
    //         testPolicy.VRNA__Primary_Producer__c = producerUser.Id;
    //         insert testPolicy;

    //         // Update Producer User to inactive
    //         User producerUserToUpdate = [
    //             SELECT Id, IsActive
    //             FROM User
    //             WHERE Id = :producerUser.Id
    //             LIMIT 1
    //         ];
    //         producerUserToUpdate.IsActive = false;
    //         update producerUserToUpdate;

    //         // Update to written policy
    //         VRNA__Policy__c policyToUpdate = [
    //             SELECT Id, Risk_Review_Call_Outcome_Logged__c, VRNA__Primary_Producer__c, People_Related_Risk__c
    //             FROM VRNA__Policy__c
    //             WHERE Id = :testPolicy.Id
    //             LIMIT 1
    //         ];

    //         policyToUpdate.Risk_Review_Call_Outcome_Logged__c = 'Dialed';
    //         update policyToUpdate;

    //         List<VRNA__Policy__c> policiesToUpdate = new List<VRNA__Policy__c>{ policyToUpdate };
    //         RI_PolicyRiskFlagging.evaluateAndFlagPeopleRelatedRisk(policiesToUpdate);

    //         // Verify risk flags are set
    //         VRNA__Policy__c policyAfterUpdate = [
    //             SELECT Id, People_Related_Risk__c
    //             FROM VRNA__Policy__c
    //             WHERE Id = :testPolicy.Id
    //             LIMIT 1
    //         ];

    //         System.assert(
    //             policyAfterUpdate.People_Related_Risk__c != null,
    //             'Risk flags should be set after policy update.'
    //         );
    //         System.assert(
    //             policyAfterUpdate.People_Related_Risk__c.contains('Inactive_Producer'),
    //             'Inactive Producer flag should be set after policy update.'
    //         );
    //         Test.stopTest();
    //     }
    // }
}
