@IsTest
private class RI_RatingMasterSelector_TEST {
    private static final Set<String> TRAVELERS_SET = new Set<String>{ RI_RMTestDataFactory.CARRIER_CODE_TRAVELERS };

    @TestSetup
    static void setup() {
        Account a = RI_RMTestDataFactory.newIndividualAccount();
        VRNA__Policy__c home = RI_RMTestDataFactory.newHomePolicy(a.Id);
        VRNA__Policy__c flood = RI_RMTestDataFactory.newFloodPolicy(a.Id);

        Account carrier = RI_RMTestDataFactory.newCarrierAccount();
        RI_RMTestDataFactory.newCarrierAttribute(
            carrier.Id,
            RI_RMTestDataFactory.CARRIER_CODE_TRAVELERS,
            RI_RMTestDataFactory.DEFAULT_STATE,
            RI_RMTestDataFactory.POLICY_TYPE_HOME
        );

        RI_RMTestDataFactory.newQuoteRequest(
            flood.Id,
            RI_RMTestDataFactory.LOB_FLOOD,
            RI_RMTestDataFactory.DEFAULT_STATE
        );
        RI_RMTestDataFactory.newAgentCredential(
            UserInfo.getUserId(),
            RI_RMTestDataFactory.CARRIER_CODE_TRAVELERS,
            RI_RMTestDataFactory.DEFAULT_STATE,
            RI_RMTestDataFactory.POLICY_TYPE_HOME
        );
        RI_RMTestDataFactory.newProposedCarrier(home.Id, carrier.Id);
    }

    private static VRNA__Policy__c queryHome() {
        String type = RI_RMTestDataFactory.POLICY_TYPE_HOME;
        return [SELECT Id, VRNA__Account__c FROM VRNA__Policy__c WHERE VRNA__Policy_Type__c = :type LIMIT 1];
    }

    private static VRNA__Policy__c queryFlood() {
        String type = RI_RMTestDataFactory.POLICY_TYPE_FLOOD;
        return [
            SELECT
                Id,
                VRNA__Account__c,
                Risk_Address__Street__s,
                Risk_Address__City__s,
                Risk_Address__StateCode__s,
                Risk_Address__PostalCode__s
            FROM VRNA__Policy__c
            WHERE VRNA__Policy_Type__c = :type
            LIMIT 1
        ];
    }

    @IsTest
    static void queryPoliciesReturnsrecord() {
        VRNA__Policy__c home = queryHome();
        List<VRNA__Policy__c> result = RI_RatingMasterSelector.queryPolicies(new List<String>{ home.Id });
        System.assertEquals(1, result.size());
    }

    @IsTest
    static void queryPolicySingleandnull() {
        VRNA__Policy__c home = queryHome();
        System.assertNotEquals(null, RI_RatingMasterSelector.queryPolicy(home.Id));
        System.assertEquals(
            null,
            RI_RatingMasterSelector.queryPolicy(String.valueOf(RI_TestUtility.getFakeId(VRNA__Policy__c.SObjectType)))
        );
    }

    @IsTest
    static void queryPolicyForConfirmationReturnsrecord() {
        VRNA__Policy__c home = queryHome();
        VRNA__Policy__c result = RI_RatingMasterSelector.queryPolicyForConfirmation(home.Id);
        System.assertNotEquals(null, result);
    }

    @IsTest
    static void queryFloodPolicyByAccountAndAddressMatch() {
        VRNA__Policy__c flood = queryFlood();
        VRNA__Policy__c found = RI_RatingMasterSelector.queryFloodPolicyByAccountAndAddress(
            flood.VRNA__Account__c,
            flood.Risk_Address__Street__s,
            flood.Risk_Address__City__s,
            flood.Risk_Address__StateCode__s,
            flood.Risk_Address__PostalCode__s
        );
        System.assertNotEquals(null, found);
    }

    @IsTest
    static void queryFloodQuoteRequestsPairedWithHomesReturnslist() {
        VRNA__Policy__c home = queryHome();
        List<Quote_Request__c> qrs = RI_RatingMasterSelector.queryFloodQuoteRequestsPairedWithHomes(
            new List<Id>{ home.Id }
        );
        System.assertNotEquals(null, qrs);
    }

    @IsTest
    static void queryFloodQuoteRequestsPairedWithHomesEmptyinputReturnsempty() {
        List<Quote_Request__c> qrs = RI_RatingMasterSelector.queryFloodQuoteRequestsPairedWithHomes(null);
        System.assertEquals(0, qrs.size());
    }

    @IsTest
    static void queryRaterAndExploreCarriers() {
        List<Carrier_Attribute__c> rater = RI_RatingMasterSelector.queryRaterCarriers(
            TRAVELERS_SET,
            RI_RMTestDataFactory.DEFAULT_STATE,
            RI_RMTestDataFactory.POLICY_TYPE_HOME,
            'Personal'
        );
        System.assertNotEquals(null, rater);
        List<Carrier_Attribute__c> explore = RI_RatingMasterSelector.queryExploreCarriers(
            RI_RMTestDataFactory.DEFAULT_STATE,
            RI_RMTestDataFactory.POLICY_TYPE_HOME,
            'Personal'
        );
        System.assertNotEquals(null, explore);
    }

    @IsTest
    static void queryRaterCarriersNotInPhoenixReturnsRaterRowsOutsidePhoenix() {
        // Travelers carrier is seeded as Rater_Available__c = TRUE. When Phoenix does NOT
        // return its code, the carrier should appear in the not-in-Phoenix result so the
        // service can fall it down into the explore market table.
        List<Carrier_Attribute__c> outside = RI_RatingMasterSelector.queryRaterCarriersNotInPhoenix(
            new Set<String>{ 'SOMEONE_ELSE' },
            RI_RMTestDataFactory.DEFAULT_STATE,
            RI_RMTestDataFactory.POLICY_TYPE_HOME,
            'Personal'
        );
        System.assertEquals(1, outside.size(), 'Travelers should fall through when not in Phoenix codes');

        // When Phoenix DOES return Travelers, it must be excluded from this result so the
        // service does not double-count it in both rater and explore tables.
        List<Carrier_Attribute__c> insidePhoenix = RI_RatingMasterSelector.queryRaterCarriersNotInPhoenix(
            TRAVELERS_SET,
            RI_RMTestDataFactory.DEFAULT_STATE,
            RI_RMTestDataFactory.POLICY_TYPE_HOME,
            'Personal'
        );
        System.assertEquals(0, insidePhoenix.size(), 'Travelers must be excluded when Phoenix supports it');

        // Empty / null Phoenix set → every rater row falls through (correct when Phoenix
        // has no coverage at all for this state/LOB).
        List<Carrier_Attribute__c> emptyPhoenix = RI_RatingMasterSelector.queryRaterCarriersNotInPhoenix(
            new Set<String>(),
            RI_RMTestDataFactory.DEFAULT_STATE,
            RI_RMTestDataFactory.POLICY_TYPE_HOME,
            'Personal'
        );
        System.assertEquals(1, emptyPhoenix.size(), 'Empty Phoenix set should pass all rater rows through');
    }

    @IsTest
    static void hasAnyRaterCarrierTrueWhenSeededRowExists() {
        // Seeded Travelers Carrier_Attribute__c is Rater_Available__c=TRUE, Rating='Accepting'.
        Boolean result = RI_RatingMasterSelector.hasAnyRaterCarrier(
            RI_RMTestDataFactory.DEFAULT_STATE,
            RI_RMTestDataFactory.POLICY_TYPE_HOME,
            'Personal'
        );
        System.assertEquals(true, result, 'Seeded rater row should make this return true');
    }

    @IsTest
    static void hasAnyRaterCarrierFalseForMismatchedScope() {
        // No rater rows seeded for AUTO in this state — should return false.
        Boolean result = RI_RatingMasterSelector.hasAnyRaterCarrier(
            RI_RMTestDataFactory.DEFAULT_STATE,
            RI_RMTestDataFactory.POLICY_TYPE_AUTO,
            'Personal'
        );
        System.assertEquals(false, result, 'No AUTO rater rows seeded → false');
    }

    @IsTest
    static void hasAnyRaterCarrierFalseForBlankInputs() {
        System.assertEquals(false, RI_RatingMasterSelector.hasAnyRaterCarrier(null, 'Homeowners', 'Personal'));
        System.assertEquals(false, RI_RatingMasterSelector.hasAnyRaterCarrier('GA', null, 'Personal'));
        System.assertEquals(false, RI_RatingMasterSelector.hasAnyRaterCarrier('', '', ''));
    }

    @IsTest
    static void queryCredentialedCarrierCodesOverloads() {
        Set<String> all = RI_RatingMasterSelector.queryCredentialedCarrierCodes(UserInfo.getUserId(), TRAVELERS_SET);
        System.assertNotEquals(null, all);

        Set<String> scoped = RI_RatingMasterSelector.queryCredentialedCarrierCodes(
            UserInfo.getUserId(),
            RI_RMTestDataFactory.DEFAULT_STATE,
            RI_RMTestDataFactory.POLICY_TYPE_HOME,
            TRAVELERS_SET
        );
        System.assertNotEquals(null, scoped);
    }

    @IsTest
    static void queryCredentialedCarrierCodesBlankargsReturnsempty() {
        System.assertEquals(0, RI_RatingMasterSelector.queryCredentialedCarrierCodes(null, null, null, null).size());
    }

    @IsTest
    static void queryCredentialedCarrierCodesMatchesDefaultCredential() {
        // A default credential (saved for all states + all LOBs via Carrier Management) has
        // Is_Default__c = TRUE and null State__c / Policy_Type__c. The rater table must still
        // recognize it as credentialed (show "Manage", not "Set Login") under any scope.
        Agent_Carrier_Credential__c defaultCred = new Agent_Carrier_Credential__c(
            Agent__c = UserInfo.getUserId(),
            Carrier_Code__c = 'PROGRESSIVE',
            Name_Of_Carrier__c = 'Progressive',
            Username__c = 'testuser',
            Password__c = 'testpass',
            State__c = null,
            Policy_Type__c = null,
            Is_Default__c = true,
            Is_Deleted__c = false
        );
        insert defaultCred;

        Test.startTest();
        Set<String> codes = RI_RatingMasterSelector.queryCredentialedCarrierCodes(
            UserInfo.getUserId(),
            RI_RMTestDataFactory.DEFAULT_STATE,
            RI_RMTestDataFactory.POLICY_TYPE_AUTO,
            new Set<String>{ 'PROGRESSIVE' }
        );
        Test.stopTest();

        System.assert(
            codes.contains('PROGRESSIVE'),
            'Default (all-state/all-LOB) credential should match any scope and flip the row to "Manage"'
        );
    }

    @IsTest
    static void queryCredentialLabelsBlankReturnsempty() {
        System.assertEquals(0, RI_RatingMasterSelector.queryCredentialLabels(null).size());
        System.assertEquals(0, RI_RatingMasterSelector.queryCredentialLabels('').size());
    }

    @IsTest
    static void queryAgentCredentialsByCarrierEmptyargsReturnsempty() {
        System.assertEquals(0, RI_RatingMasterSelector.queryAgentCredentialsByCarrier(null, null, null, null).size());
        System.assertEquals(
            0,
            RI_RatingMasterSelector.queryAgentCredentialsByCarrier(
                    UserInfo.getUserId(),
                    null,
                    null,
                    new Set<String>()
                )
                .size()
        );
    }

    @IsTest
    static void queryAgentCredentialBlankargsReturnsnull() {
        System.assertEquals(null, RI_RatingMasterSelector.queryAgentCredential(null, null, null, null));
    }

    @IsTest
    static void queryAgentCredentialLookupexisting() {
        Agent_Carrier_Credential__c found = RI_RatingMasterSelector.queryAgentCredential(
            UserInfo.getUserId(),
            RI_RMTestDataFactory.CARRIER_CODE_TRAVELERS,
            RI_RMTestDataFactory.DEFAULT_STATE,
            RI_RMTestDataFactory.POLICY_TYPE_HOME
        );
        System.assertNotEquals(null, found);
    }

    @IsTest
    static void queryAppointmentsAndMarketShareEmptyinputs() {
        System.assertNotEquals(
            null,
            RI_RatingMasterSelector.queryAppointments(new Set<Id>(), RI_RMTestDataFactory.DEFAULT_STATE)
        );
        System.assertNotEquals(
            null,
            RI_RatingMasterSelector.queryMarketShare(
                new Set<Id>(),
                RI_RMTestDataFactory.POLICY_TYPE_HOME,
                RI_RMTestDataFactory.DEFAULT_STATE
            )
        );
    }

    @IsTest
    static void queryQuestionHeadersBothflagsDonotthrow() {
        System.assertNotEquals(null, RI_RatingMasterSelector.queryQuestionHeaders(RI_RMTestDataFactory.LOB_HOME, true));
        System.assertNotEquals(
            null,
            RI_RatingMasterSelector.queryQuestionHeaders(RI_RMTestDataFactory.LOB_HOME, false)
        );
    }

    @IsTest
    static void createAndQueryQuoteRequest() {
        VRNA__Policy__c home = queryHome();
        Quote_Request__c qr = RI_RatingMasterSelector.createQuoteRequest(
            home.Id,
            RI_RMTestDataFactory.LOB_HOME,
            RI_RMTestDataFactory.DEFAULT_STATE,
            RI_RMTestDataFactory.CARRIER_CODE_TRAVELERS,
            false
        );
        System.assertNotEquals(null, qr.Id);
        System.assertEquals(true, qr.Quick_Quote__c);
        Quote_Request__c reloaded = RI_RatingMasterSelector.queryQuoteRequest(qr.Id);
        System.assertEquals(qr.Id, reloaded.Id);
        System.assertEquals(
            null,
            RI_RatingMasterSelector.queryQuoteRequest(
                String.valueOf(RI_TestUtility.getFakeId(Quote_Request__c.SObjectType))
            )
        );
    }

    @IsTest
    static void queryLatestQuoteRequestForPolicyReturnslatest() {
        VRNA__Policy__c flood = queryFlood();
        Quote_Request__c found = RI_RatingMasterSelector.queryLatestQuoteRequestForPolicy(flood.Id);
        System.assertNotEquals(null, found);
    }

    @IsTest
    static void queryPolicyQuoteRequestStatusesReturnsactive() {
        VRNA__Policy__c flood = queryFlood();
        Map<Id, String> result = RI_RatingMasterSelector.queryPolicyQuoteRequestStatuses(new List<String>{ flood.Id });
        System.assert(result.containsKey(flood.Id));
    }

    @IsTest
    static void queryProposedCarriersForPolicyReturnslist() {
        VRNA__Policy__c home = queryHome();
        List<Proposed_Carrier__c> rows = RI_RatingMasterSelector.queryProposedCarriersForPolicy(home.Id);
        System.assertEquals(1, rows.size());
    }

    @IsTest
    static void queryCarrierAttributesByCodeMapping() {
        Map<String, Id> result = RI_RatingMasterSelector.queryCarrierAttributesByCode(
            TRAVELERS_SET,
            RI_RMTestDataFactory.DEFAULT_STATE,
            RI_RMTestDataFactory.POLICY_TYPE_HOME
        );
        System.assertNotEquals(null, result.get(RI_RMTestDataFactory.CARRIER_CODE_TRAVELERS));
    }
}
