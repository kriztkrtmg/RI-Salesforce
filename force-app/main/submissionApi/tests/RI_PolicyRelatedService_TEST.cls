@IsTest
private class RI_PolicyRelatedService_TEST {
    @TestSetup
    static void setup() {
        Account acct = new Account(
            Name = 'Pol Related Test Acct',
            Legacy_AccountId__c = 'acc-rel-1',
            VRNA__First_Name__c = 'Rel',
            VRNA__Last_Name__c = 'Test'
        );
        insert acct;

        VRNA__Policy__c policy = new VRNA__Policy__c(
            VRNA__Account__c = acct.Id,
            Legacy_PolicyId__c = 'pol-rel-1',
            VRNA__Status__c = 'Submission to Underwriters'
        );
        insert policy;

        // Proposed_Carrier__c quote. Carrier_Name__c is a filtered Account lookup
        // (requires record type + flag) — skip it in the fixture and rely on the
        // Quoting_Carrier_Code__c picklist fallback in the service's code projection.
        Proposed_Carrier__c q = new Proposed_Carrier__c(
            Policy__c = policy.Id,
            Quoting_Carrier_Code__c = 'AIG',
            Premium__c = 1200.50,
            Status__c = 'Received from Carrier'
        );
        insert q;
    }

    @IsTest
    static void readQuotesReturnsListAttachedToPolicy() {
        Test.startTest();
        List<RI_PolicyRelatedDTO.QuoteRef> quotes = RI_PolicyRelatedService.readQuotes('pol-rel-1');
        Test.stopTest();
        System.assertEquals(1, quotes.size());
        // Carrier_Name__c lookup is unset in this fixture; code falls back to the
        // local picklist value on the quote.
        System.assertEquals('AIG', quotes[0].code);
        System.assertEquals(1200.50, quotes[0].premium);
        System.assertEquals('Received from Carrier', quotes[0].status);
    }

    @IsTest
    static void readDocumentsAndChangesAreSafeWhenEmpty() {
        // No Document_Item__c or VRNA__Change_Request_Endorsement__c records exist;
        // the service should silently return an empty list, not throw.
        Test.startTest();
        List<RI_PolicyRelatedDTO.DocumentRef> docs = RI_PolicyRelatedService.readDocuments('pol-rel-1');
        List<RI_PolicyRelatedDTO.ChangeRef> changes = RI_PolicyRelatedService.readChanges('pol-rel-1');
        Test.stopTest();
        System.assertNotEquals(null, docs);
        System.assertNotEquals(null, changes);
        System.assertEquals(0, docs.size());
        System.assertEquals(0, changes.size());
    }

    @IsTest
    static void unknownPolicyThrowsConflict() {
        try {
            RI_PolicyRelatedService.readQuotes('does-not-exist');
            System.assert(false, 'expected RI_ConflictException');
        } catch (RI_ConflictException e) {
            System.assert(e.getMessage().contains('No Policy matches'));
        }
    }

    @IsTest
    static void blankPolicyThrowsMissingParam() {
        try {
            RI_PolicyRelatedService.readQuotes('');
            System.assert(false, 'expected RI_MissingParamException');
        } catch (RI_MissingParamException e) {
            System.assert(e.getMessage().contains('policyId'));
        }
    }
}
