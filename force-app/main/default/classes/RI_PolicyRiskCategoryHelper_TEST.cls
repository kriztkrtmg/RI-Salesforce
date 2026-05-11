@IsTest
public with sharing class RI_PolicyRiskCategoryHelper_TEST {
    @isTest
    static void testCriticalRiskCategory() {
        // Carrier_Non_Renewal was promoted to a standalone checkbox field (Carrier_Non_Renewal__c).
        // The multi-select FLAG_METADATA no longer maps it; highest severity via multi-select is now High.
        // Test that Carrier_De_Population (High precedence) evaluates correctly.
        VRNA__Policy__c testPolicy = new VRNA__Policy__c();
        testPolicy.Carrier_Related_Risk__c = 'Carrier_De_Population';
        testPolicy.Claims_Related_Risk__c = null;
        testPolicy.Coverage_Related_Risk__c = null;
        testPolicy.Documents_Related_Risk__c = null;
        testPolicy.Engagement_Related_Risk__c = null;
        testPolicy.Payment_Related_Risk__c = null;
        testPolicy.People_Related_Risk__c = null;
        testPolicy.Risk_Profile_Related_Risk__c = null;

        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>{ testPolicy };
        policies = RI_PolicyRiskCategoryHelper.evaluateUpdatedRiskCategory(policies);

        System.assertEquals(
            'High',
            policies[0].Risk_Category__c,
            'Should update to High for Carrier_De_Population flag'
        );
    }

    @isTest
    static void testHighRiskCategory() {
        // Test with a High risk flag using direct method reference
        VRNA__Policy__c testPolicy = new VRNA__Policy__c();

        // Set only the High risk flag, explicitly set all others to null
        testPolicy.People_Related_Risk__c = 'Inactive_Producer';
        testPolicy.Carrier_Related_Risk__c = null;
        testPolicy.Claims_Related_Risk__c = null;
        testPolicy.Coverage_Related_Risk__c = null;
        testPolicy.Documents_Related_Risk__c = null;
        testPolicy.Engagement_Related_Risk__c = null;
        testPolicy.Payment_Related_Risk__c = null;
        testPolicy.Risk_Profile_Related_Risk__c = null;

        // Test the direct method
        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>{ testPolicy };
        policies = RI_PolicyRiskCategoryHelper.evaluateUpdatedRiskCategory(policies);

        System.assertEquals('High', policies[0].Risk_Category__c, 'Should update to High for Inactive_Producer flag');
    }

    /*
     * Premium_Increase_* picklist values were retired with the Payment Related Risk
     * cleanup. The Moderate / Low / mixed-precedence tests below depended on those
     * flags. Re-enable (and rewrite, since no Moderate/Low flags exist in the map
     * anymore) under VRNA-11534 once the Renewal_Price_Increase_Pct__c-based replacement
     * lands.
     *
    @isTest
    static void testModerateRiskCategory() {
        // Test with a Moderate risk flag using direct method reference
        VRNA__Policy__c testPolicy = new VRNA__Policy__c();

        // Set only the Moderate risk flag, explicitly set all others to null
        testPolicy.Payment_Related_Risk__c = 'Premium_Increase_15_to_24';
        testPolicy.Carrier_Related_Risk__c = null;
        testPolicy.Claims_Related_Risk__c = null;
        testPolicy.Coverage_Related_Risk__c = null;
        testPolicy.Documents_Related_Risk__c = null;
        testPolicy.Engagement_Related_Risk__c = null;
        testPolicy.People_Related_Risk__c = null;
        testPolicy.Risk_Profile_Related_Risk__c = null;

        // Test the direct method
        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>{ testPolicy };
        policies = RI_PolicyRiskCategoryHelper.evaluateUpdatedRiskCategory(policies);

        System.assertEquals(
            'Moderate',
            policies[0].Risk_Category__c,
            'Should update to Moderate for Premium_Increase_15_to_24 flag'
        );
    }

    @isTest
    static void testLowRiskCategory() {
        // Test with a Low risk flag using direct method reference
        VRNA__Policy__c testPolicy = new VRNA__Policy__c();

        // Set only the Low risk flag, explicitly set all others to null
        testPolicy.Payment_Related_Risk__c = 'Premium_Increase_0_to_14';
        testPolicy.Carrier_Related_Risk__c = null;
        testPolicy.Claims_Related_Risk__c = null;
        testPolicy.Coverage_Related_Risk__c = null;
        testPolicy.Documents_Related_Risk__c = null;
        testPolicy.Engagement_Related_Risk__c = null;
        testPolicy.People_Related_Risk__c = null;
        testPolicy.Risk_Profile_Related_Risk__c = null;

        // Test the direct method
        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>{ testPolicy };
        policies = RI_PolicyRiskCategoryHelper.evaluateUpdatedRiskCategory(policies);

        System.assertEquals(
            'Low',
            policies[0].Risk_Category__c,
            'Should update to Low for Premium_Increase_0_to_14 flag'
        );
    }

    @isTest
    static void testMultipleRiskFlags() {
        // Test with multiple risk flags using direct method reference
        VRNA__Policy__c testPolicy = new VRNA__Policy__c();

        // Set a Low and a High flag, explicitly set all others to null
        testPolicy.Payment_Related_Risk__c = 'Premium_Increase_0_to_14'; // Low
        testPolicy.People_Related_Risk__c = 'Inactive_Producer'; // High
        testPolicy.Carrier_Related_Risk__c = null;
        testPolicy.Claims_Related_Risk__c = null;
        testPolicy.Coverage_Related_Risk__c = null;
        testPolicy.Documents_Related_Risk__c = null;
        testPolicy.Engagement_Related_Risk__c = null;
        testPolicy.Risk_Profile_Related_Risk__c = null;

        // Test the direct method
        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>{ testPolicy };
        policies = RI_PolicyRiskCategoryHelper.evaluateUpdatedRiskCategory(policies);

        System.assertEquals(
            'High',
            policies[0].Risk_Category__c,
            'Should update to High due to precedence (High takes precedence over Low)'
        );
    }
    */

    @isTest
    static void testNoRiskFlags() {
        // Test with no risk flags using direct method reference
        VRNA__Policy__c testPolicy = new VRNA__Policy__c();

        // Set all risk flags to null
        testPolicy.Carrier_Related_Risk__c = null;
        testPolicy.Claims_Related_Risk__c = null;
        testPolicy.Coverage_Related_Risk__c = null;
        testPolicy.Documents_Related_Risk__c = null;
        testPolicy.Engagement_Related_Risk__c = null;
        testPolicy.Payment_Related_Risk__c = null;
        testPolicy.People_Related_Risk__c = null;
        testPolicy.Risk_Profile_Related_Risk__c = null;

        // Test the direct method
        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>{ testPolicy };
        policies = RI_PolicyRiskCategoryHelper.evaluateUpdatedRiskCategory(policies);

        System.assertEquals(null, policies[0].Risk_Category__c, 'Should be null if no flags are set');
    }

    @isTest
    static void testPersonalAutoClaimsFlag() {
        // Test that Recent_Claims_Filed is included for Personal Auto (not ignored)
        VRNA__Policy__c testPolicy = new VRNA__Policy__c();

        // Set policy type to Personal Auto and set Claims flag, explicitly set all others to null
        testPolicy.VRNA__Policy_Type__c = 'Personal Auto';
        testPolicy.Claims_Related_Risk__c = 'Recent_Claims_Filed';
        testPolicy.Carrier_Related_Risk__c = null;
        testPolicy.Coverage_Related_Risk__c = null;
        testPolicy.Documents_Related_Risk__c = null;
        testPolicy.Engagement_Related_Risk__c = null;
        testPolicy.Payment_Related_Risk__c = null;
        testPolicy.People_Related_Risk__c = null;
        testPolicy.Risk_Profile_Related_Risk__c = null;

        // Test the direct method
        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>{ testPolicy };
        policies = RI_PolicyRiskCategoryHelper.evaluateUpdatedRiskCategory(policies);

        // Recent_Claims_Filed should be included for Personal Auto and has High precedence
        System.assertEquals(
            'High',
            policies[0].Risk_Category__c,
            'Should be High as Recent_Claims_Filed is included for Personal Auto'
        );
    }

    @isTest
    static void testBatchProcessing() {
        // Test batch processing using direct method reference
        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>();

        // Policy 1 - High risk via Carrier_De_Population (Carrier_Non_Renewal moved to standalone checkbox)
        VRNA__Policy__c policy1 = new VRNA__Policy__c();
        policy1.Carrier_Related_Risk__c = 'Carrier_De_Population';
        policy1.Claims_Related_Risk__c = null;
        policy1.Coverage_Related_Risk__c = null;
        policy1.Documents_Related_Risk__c = null;
        policy1.Engagement_Related_Risk__c = null;
        policy1.Payment_Related_Risk__c = null;
        policy1.People_Related_Risk__c = null;
        policy1.Risk_Profile_Related_Risk__c = null;
        policies.add(policy1);

        // Policy 2 - High risk
        VRNA__Policy__c policy2 = new VRNA__Policy__c();
        policy2.People_Related_Risk__c = 'Inactive_Producer';
        policy2.Carrier_Related_Risk__c = null;
        policy2.Claims_Related_Risk__c = null;
        policy2.Coverage_Related_Risk__c = null;
        policy2.Documents_Related_Risk__c = null;
        policy2.Engagement_Related_Risk__c = null;
        policy2.Payment_Related_Risk__c = null;
        policy2.Risk_Profile_Related_Risk__c = null;
        policies.add(policy2);

        // Test the direct method
        policies = RI_PolicyRiskCategoryHelper.evaluateUpdatedRiskCategory(policies);

        System.assertEquals(2, policies.size(), 'Should have 2 policies');
        System.assertEquals(
            'High',
            policies[0].Risk_Category__c,
            'First policy should be High via Carrier_De_Population'
        );
        System.assertEquals('High', policies[1].Risk_Category__c, 'Second policy should be High via Inactive_Producer');
    }

    @isTest
    static void testCarrierRiskFlaggingHelper() {
        // Test that carrier risk flagging helper preserves existing flags
        VRNA__Policy__c testPolicy = new VRNA__Policy__c();

        // Set the Critical risk flag
        testPolicy.Carrier_Related_Risk__c = 'Carrier_Non_Renewal';
        testPolicy.Billed_Via_Broker__c = false;

        // Test the carrier risk flagging helper directly
        Map<Id, VRNA__Policy__c> policiesToUpdate = new Map<Id, VRNA__Policy__c>();
        List<VRNA__Policy__c> policies = new List<VRNA__Policy__c>{ testPolicy };

        // Since the policy doesn't have an ID, it won't be added to the map
        // This is expected behavior for in-memory objects
        policiesToUpdate = RI_CarrierRelatedRiskFlaggingHelper.processCarrierRelatedRiskFlags(
            policies,
            policiesToUpdate
        );

        // The map should be empty since the policy has no ID
        System.assertEquals(0, policiesToUpdate.size(), 'Map should be empty for in-memory policy without ID');

        // Test that the original policy still has the flag
        System.assertEquals(
            'Carrier_Non_Renewal',
            testPolicy.Carrier_Related_Risk__c,
            'Carrier_Non_Renewal flag should be preserved in original policy'
        );
    }
}
