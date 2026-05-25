@IsTest
private class RI_ServiceRelatedRiskFlaggingHelper_TEST {
    @IsTest
    static void emptyScope_returnsMapUntouched() {
        Map<Id, VRNA__Policy__c> map1 = new Map<Id, VRNA__Policy__c>();
        Map<Id, VRNA__Policy__c> result = RI_ServiceRelatedRiskFlaggingHelper.processServiceRelatedRiskFlags(
            null,
            map1
        );
        System.assertEquals(0, result.size(), 'Null scope should return map unchanged');

        result = RI_ServiceRelatedRiskFlaggingHelper.processServiceRelatedRiskFlags(new List<VRNA__Policy__c>(), map1);
        System.assertEquals(0, result.size(), 'Empty scope should return map unchanged');
    }

    @IsTest
    static void evaluateFlags_noActivity_setsFlag() {
        VRNA__Policy__c policy = new VRNA__Policy__c();
        Set<String> flags = RI_ServiceRelatedRiskFlaggingHelper.evaluateFlags(policy, false, false, false, false);
        System.assert(flags.contains('No_Endorsement_Or_Claim_This_Term'), 'Flag should be set when no activity');
    }

    @IsTest
    static void evaluateFlags_withEndorsement_clearsFlag() {
        VRNA__Policy__c policy = new VRNA__Policy__c(Service_Related_Risks__c = 'No_Endorsement_Or_Claim_This_Term');
        Set<String> flags = RI_ServiceRelatedRiskFlaggingHelper.evaluateFlags(policy, true, false, false, false);
        System.assert(
            !flags.contains('No_Endorsement_Or_Claim_This_Term'),
            'Flag should be cleared when endorsement exists'
        );
    }

    @IsTest
    static void evaluateFlags_withClaim_clearsFlag() {
        VRNA__Policy__c policy = new VRNA__Policy__c(Service_Related_Risks__c = 'No_Endorsement_Or_Claim_This_Term');
        Set<String> flags = RI_ServiceRelatedRiskFlaggingHelper.evaluateFlags(policy, false, true, false, false);
        System.assert(!flags.contains('No_Endorsement_Or_Claim_This_Term'), 'Flag should be cleared when claim exists');
    }

    @IsTest
    static void evaluateFlags_preservesOtherFlags() {
        VRNA__Policy__c policy = new VRNA__Policy__c(
            Service_Related_Risks__c = 'Endorsements_This_Term;Open_Service_Requests'
        );
        // Pass hasOpenServiceRequest=true so the toggle keeps the flag set
        Set<String> flags = RI_ServiceRelatedRiskFlaggingHelper.evaluateFlags(policy, false, false, false, true);
        System.assert(flags.contains('Open_Service_Requests'), 'Existing flags should be preserved');
        System.assert(flags.contains('Endorsements_This_Term'), 'Existing flags should be preserved');
        System.assert(flags.contains('No_Endorsement_Or_Claim_This_Term'), 'New flag should be added');
    }

    @IsTest
    static void evaluateFlags_nullPolicy_returnsEmpty() {
        Set<String> flags = RI_ServiceRelatedRiskFlaggingHelper.evaluateFlags(null, false, false, false, false);
        System.assertEquals(0, flags.size(), 'Null policy should produce empty set');
    }

    @IsTest
    static void evaluateFlags_endorsementThisTerm_setsFlag() {
        VRNA__Policy__c policy = new VRNA__Policy__c();
        Set<String> flags = RI_ServiceRelatedRiskFlaggingHelper.evaluateFlags(policy, false, false, true, false);
        System.assert(
            flags.contains('Endorsements_This_Term'),
            'Endorsements_This_Term should be set when in-term endorsement exists'
        );
    }

    @IsTest
    static void evaluateFlags_endorsementThisTerm_isNeverRemoved() {
        VRNA__Policy__c policy = new VRNA__Policy__c(Service_Related_Risks__c = 'Endorsements_This_Term');
        Set<String> flags = RI_ServiceRelatedRiskFlaggingHelper.evaluateFlags(policy, false, false, false, false);
        System.assert(
            flags.contains('Endorsements_This_Term'),
            'Endorsements_This_Term should persist even when no in-term endorsement currently detected (factual record of term activity)'
        );
    }

    @IsTest
    static void evaluateFlags_openServiceRequest_setsFlag() {
        VRNA__Policy__c policy = new VRNA__Policy__c();
        Set<String> flags = RI_ServiceRelatedRiskFlaggingHelper.evaluateFlags(policy, false, false, false, true);
        System.assert(
            flags.contains('Open_Service_Requests'),
            'Open_Service_Requests should be set when an open SR Task exists'
        );
    }

    @IsTest
    static void evaluateFlags_openServiceRequest_clearsFlagWhenNoneOpen() {
        VRNA__Policy__c policy = new VRNA__Policy__c(Service_Related_Risks__c = 'Open_Service_Requests');
        Set<String> flags = RI_ServiceRelatedRiskFlaggingHelper.evaluateFlags(policy, false, false, false, false);
        System.assert(
            !flags.contains('Open_Service_Requests'),
            'Open_Service_Requests should be cleared when no open SR Task exists'
        );
    }
}
