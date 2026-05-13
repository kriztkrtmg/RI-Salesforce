@IsTest
private class RI_PriorTermClaimsHelper_TEST {
    @TestSetup
    static void setup() {
        Account acc = RI_TestUtility.createAccount('PriorTermClaims TestAcct');
        insert acc;
    }

    private static Account getAcct() {
        return [SELECT Id FROM Account LIMIT 1];
    }

    @IsTest
    static void nullAndEmptyInputsReturnUnchangedMap() {
        Map<Id, VRNA__Policy__c> map1 = new Map<Id, VRNA__Policy__c>();
        Test.startTest();
        RI_PriorTermClaimsHelper.processPriorTermClaims(null, map1);
        RI_PriorTermClaimsHelper.processPriorTermClaims(new List<VRNA__Policy__c>(), map1);
        Test.stopTest();
        System.assertEquals(0, map1.size(), 'Empty input should not modify the map');
    }

    @IsTest
    static void policyWithoutPriorExpiredIsSkipped() {
        Account acc = getAcct();
        VRNA__Policy__c p = RI_TestUtility.createPolicy(acc.Id, 'Pre-Qualification', false);
        p.Prior_Term_Claims_Related_Risk__c = null;
        insert p;

        Map<Id, VRNA__Policy__c> updateMap = new Map<Id, VRNA__Policy__c>();

        Test.startTest();
        RI_PriorTermClaimsHelper.processPriorTermClaims(new List<VRNA__Policy__c>{ p }, updateMap);
        Test.stopTest();

        System.assertEquals(0, updateMap.size(), 'No prior expired policy — nothing to update');
    }

    @IsTest
    static void recentClaimsOnPriorSetsFlagOnCurrent() {
        Account acc = getAcct();

        VRNA__Policy__c prior = RI_TestUtility.createPolicy(acc.Id, 'Pre-Qualification', false);
        prior.Claims_Related_Risk__c = 'Recent_Claims_Filed';
        insert prior;

        VRNA__Policy__c current = RI_TestUtility.createPolicy(acc.Id, 'Pre-Qualification', false);
        current.VRNA__Prior_Expired_Policy__c = prior.Id;
        current.Prior_Term_Claims_Related_Risk__c = null;
        insert current;

        // Re-query to get ID and fields populated
        current = [
            SELECT Id, Prior_Term_Claims_Related_Risk__c, VRNA__Prior_Expired_Policy__c
            FROM VRNA__Policy__c
            WHERE Id = :current.Id
        ];

        Map<Id, VRNA__Policy__c> updateMap = new Map<Id, VRNA__Policy__c>();

        Test.startTest();
        RI_PriorTermClaimsHelper.processPriorTermClaims(new List<VRNA__Policy__c>{ current }, updateMap);
        Test.stopTest();

        System.assert(updateMap.containsKey(current.Id), 'Policy should be in the update map');
        System.assert(
            updateMap.get(current.Id).Prior_Term_Claims_Related_Risk__c.contains('Prior_Term_Recent_Claims'),
            'Prior_Term_Recent_Claims should be set when prior had Recent_Claims_Filed'
        );
    }

    @IsTest
    static void multipleClaimsOnPriorSetsFlagOnCurrent() {
        Account acc = getAcct();

        VRNA__Policy__c prior = RI_TestUtility.createPolicy(acc.Id, 'Pre-Qualification', false);
        prior.Claims_Related_Risk__c = 'Multiple_Claims';
        insert prior;

        VRNA__Policy__c current = RI_TestUtility.createPolicy(acc.Id, 'Pre-Qualification', false);
        current.VRNA__Prior_Expired_Policy__c = prior.Id;
        current.Prior_Term_Claims_Related_Risk__c = null;
        insert current;

        current = [
            SELECT Id, Prior_Term_Claims_Related_Risk__c, VRNA__Prior_Expired_Policy__c
            FROM VRNA__Policy__c
            WHERE Id = :current.Id
        ];

        Map<Id, VRNA__Policy__c> updateMap = new Map<Id, VRNA__Policy__c>();

        Test.startTest();
        RI_PriorTermClaimsHelper.processPriorTermClaims(new List<VRNA__Policy__c>{ current }, updateMap);
        Test.stopTest();

        System.assert(updateMap.containsKey(current.Id), 'Policy should be in the update map');
        System.assert(
            updateMap.get(current.Id).Prior_Term_Claims_Related_Risk__c.contains('Prior_Term_Multiple_Claims'),
            'Prior_Term_Multiple_Claims should be set when prior had Multiple_Claims'
        );
    }

    @IsTest
    static void existingUserDrivenFlagsArePreserved() {
        Account acc = getAcct();

        VRNA__Policy__c prior = RI_TestUtility.createPolicy(acc.Id, 'Pre-Qualification', false);
        prior.Claims_Related_Risk__c = 'Recent_Claims_Filed';
        insert prior;

        VRNA__Policy__c current = RI_TestUtility.createPolicy(acc.Id, 'Pre-Qualification', false);
        current.VRNA__Prior_Expired_Policy__c = prior.Id;
        current.Prior_Term_Claims_Related_Risk__c = 'Prior_Term_High_Severity';
        insert current;

        current = [
            SELECT Id, Prior_Term_Claims_Related_Risk__c, VRNA__Prior_Expired_Policy__c
            FROM VRNA__Policy__c
            WHERE Id = :current.Id
        ];

        Map<Id, VRNA__Policy__c> updateMap = new Map<Id, VRNA__Policy__c>();

        Test.startTest();
        RI_PriorTermClaimsHelper.processPriorTermClaims(new List<VRNA__Policy__c>{ current }, updateMap);
        Test.stopTest();

        System.assert(updateMap.containsKey(current.Id));
        String resultFlags = updateMap.get(current.Id).Prior_Term_Claims_Related_Risk__c;
        System.assert(
            resultFlags.contains('Prior_Term_High_Severity'),
            'User-driven High_Severity flag must be preserved'
        );
        System.assert(resultFlags.contains('Prior_Term_Recent_Claims'), 'Automated Recent_Claims flag must be added');
    }

    @IsTest
    static void priorWithNoClaimsFlagsDoesNotUpdate() {
        Account acc = getAcct();

        VRNA__Policy__c prior = RI_TestUtility.createPolicy(acc.Id, 'Pre-Qualification', false);
        prior.Claims_Related_Risk__c = null;
        insert prior;

        VRNA__Policy__c current = RI_TestUtility.createPolicy(acc.Id, 'Pre-Qualification', false);
        current.VRNA__Prior_Expired_Policy__c = prior.Id;
        current.Prior_Term_Claims_Related_Risk__c = null;
        insert current;

        current = [
            SELECT Id, Prior_Term_Claims_Related_Risk__c, VRNA__Prior_Expired_Policy__c
            FROM VRNA__Policy__c
            WHERE Id = :current.Id
        ];

        Map<Id, VRNA__Policy__c> updateMap = new Map<Id, VRNA__Policy__c>();

        Test.startTest();
        RI_PriorTermClaimsHelper.processPriorTermClaims(new List<VRNA__Policy__c>{ current }, updateMap);
        Test.stopTest();

        System.assertEquals(0, updateMap.size(), 'No qualifying flags on prior — nothing to update');
    }
}
