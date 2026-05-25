/**
 * @description Unit tests for RI_LOBTaggingService.applyTagsOnInsert.
 *              Service is invoked directly because TF_PolicyTriggerHandler.beforeInsert is bypassed
 *              in test context by design. Tests mutate in-memory records, then assert tag values.
 */
@IsTest
private class RI_LOBTaggingService_TEST {
    @TestSetup
    static void setup() {
        Account acc = RI_TestUtility.createAccount('LOB Tag Test Account');
        insert acc;
    }

    private static Account getTestAccount() {
        return [SELECT Id FROM Account LIMIT 1];
    }

    private static VRNA__Policy__c buildPLPolicy(Id acctId, String policyType, Decimal premium) {
        VRNA__Policy__c p = RI_TestUtility.createPolicy(acctId, 'Pre-Qualification', false);
        p.VRNA__Policy_Type__c = policyType;
        p.VRNA__Annualized_Premium__c = premium;
        return p;
    }

    private static VRNA__Policy__c buildCLPolicy(Id acctId, String policyType, Decimal premium) {
        VRNA__Policy__c p = RI_TestUtility.createPolicyCL(acctId, 'Pre-Qualification', false);
        p.VRNA__Policy_Type__c = policyType;
        p.VRNA__Annualized_Premium__c = premium;
        return p;
    }

    @IsTest
    static void singlePLPolicyOnFreshAccountIsAnchor() {
        Account acc = getTestAccount();
        VRNA__Policy__c p = buildPLPolicy(acc.Id, 'Personal Auto', 1200);

        Test.startTest();
        RI_LOBTaggingService.applyTagsOnInsert(new List<VRNA__Policy__c>{ p });
        Test.stopTest();

        System.assertEquals('Anchor', p.Policy_Identifier_Tag__c, 'First policy on fresh account should be Anchor');
    }

    @IsTest
    static void singleCLPolicyOnFreshAccountIsAnchor() {
        Account acc = getTestAccount();
        VRNA__Policy__c p = buildCLPolicy(acc.Id, 'BOP Liability', 5000);

        Test.startTest();
        RI_LOBTaggingService.applyTagsOnInsert(new List<VRNA__Policy__c>{ p });
        Test.stopTest();

        System.assertEquals('Anchor', p.Policy_Identifier_Tag__c, 'First CL policy on fresh account should be Anchor');
    }

    @IsTest
    static void plBundleHomeAndAutoHomeIsAnchorAutoIsCrossSell() {
        Account acc = getTestAccount();
        VRNA__Policy__c home = buildPLPolicy(acc.Id, 'Homeowners', 1500);
        VRNA__Policy__c auto = buildPLPolicy(acc.Id, 'Personal Auto', 1200);

        Test.startTest();
        RI_LOBTaggingService.applyTagsOnInsert(new List<VRNA__Policy__c>{ auto, home });
        Test.stopTest();

        System.assertEquals('Anchor', home.Policy_Identifier_Tag__c, 'Home outranks Auto in PL priority');
        System.assertEquals('Cross-Sell', auto.Policy_Identifier_Tag__c);
    }

    @IsTest
    static void plBundleAutoRentersCondoAutoIsAnchor() {
        Account acc = getTestAccount();
        VRNA__Policy__c auto = buildPLPolicy(acc.Id, 'Personal Auto', 1200);
        VRNA__Policy__c renters = buildPLPolicy(acc.Id, 'Renters', 400);
        VRNA__Policy__c condo = buildPLPolicy(acc.Id, 'Condominium', 800);

        Test.startTest();
        RI_LOBTaggingService.applyTagsOnInsert(new List<VRNA__Policy__c>{ renters, condo, auto });
        Test.stopTest();

        System.assertEquals('Anchor', auto.Policy_Identifier_Tag__c, 'Auto highest priority among the three (no Home)');
        System.assertEquals('Cross-Sell', renters.Policy_Identifier_Tag__c);
        System.assertEquals('Cross-Sell', condo.Policy_Identifier_Tag__c);
    }

    @IsTest
    static void clBundleBopAndGlBopIsAnchor() {
        Account acc = getTestAccount();
        VRNA__Policy__c bop = buildCLPolicy(acc.Id, 'BOP Liability', 5000);
        VRNA__Policy__c gl = buildCLPolicy(acc.Id, 'General Liability', 3000);

        Test.startTest();
        RI_LOBTaggingService.applyTagsOnInsert(new List<VRNA__Policy__c>{ gl, bop });
        Test.stopTest();

        System.assertEquals('Anchor', bop.Policy_Identifier_Tag__c, 'BOP Liability outranks GL in CL priority');
        System.assertEquals('Cross-Sell', gl.Policy_Identifier_Tag__c);
    }

    @IsTest
    static void singleSpecialtyOnFreshAccountIsAnchor() {
        Account acc = getTestAccount();
        VRNA__Policy__c accident = buildPLPolicy(acc.Id, 'Accident', 200);

        Test.startTest();
        RI_LOBTaggingService.applyTagsOnInsert(new List<VRNA__Policy__c>{ accident });
        Test.stopTest();

        System.assertEquals(
            'Anchor',
            accident.Policy_Identifier_Tag__c,
            'Single specialty policy on fresh account becomes Anchor via alphabetical fallback'
        );
    }

    @IsTest
    static void specialtyOnlyBundleAlphabeticalAnchor() {
        Account acc = getTestAccount();
        VRNA__Policy__c animalLiab = buildPLPolicy(acc.Id, 'Animal Liability', 200);
        VRNA__Policy__c travel = buildPLPolicy(acc.Id, 'Travel', 100);

        Test.startTest();
        RI_LOBTaggingService.applyTagsOnInsert(new List<VRNA__Policy__c>{ travel, animalLiab });
        Test.stopTest();

        System.assertEquals(
            'Anchor',
            animalLiab.Policy_Identifier_Tag__c,
            'Animal Liability sorts before Travel alphabetically -> Anchor'
        );
        System.assertEquals('Cross-Sell', travel.Policy_Identifier_Tag__c, 'Lower-ranked specialty becomes CrossSell');
    }

    @IsTest
    static void mixedBundleAndSpecialtyBundlePriorityWins() {
        Account acc = getTestAccount();
        VRNA__Policy__c accident = buildPLPolicy(acc.Id, 'Accident', 200);
        VRNA__Policy__c home = buildPLPolicy(acc.Id, 'Homeowners', 1500);

        Test.startTest();
        RI_LOBTaggingService.applyTagsOnInsert(new List<VRNA__Policy__c>{ accident, home });
        Test.stopTest();

        System.assertEquals(
            'Anchor',
            home.Policy_Identifier_Tag__c,
            'Bundle priority beats alphabetical fallback when a PL/CL LOB is present'
        );
        System.assertEquals('Cross-Sell', accident.Policy_Identifier_Tag__c);
    }

    @IsTest
    static void existingPolicyAccountNewInsertGetsCrossSell() {
        Account acc = getTestAccount();
        VRNA__Policy__c existing = buildPLPolicy(acc.Id, 'Homeowners', 1500);
        insert existing;

        VRNA__Policy__c newPolicy = buildPLPolicy(acc.Id, 'Personal Auto', 1200);

        Test.startTest();
        RI_LOBTaggingService.applyTagsOnInsert(new List<VRNA__Policy__c>{ newPolicy });
        Test.stopTest();

        System.assertEquals(
            'Cross-Sell',
            newPolicy.Policy_Identifier_Tag__c,
            'Non-fresh account -> new policy gets CrossSell'
        );
    }

    @IsTest
    static void existingPolicyAccountNewBundleAllGetCrossSell() {
        Account acc = getTestAccount();
        VRNA__Policy__c existing = buildPLPolicy(acc.Id, 'Homeowners', 1500);
        insert existing;

        VRNA__Policy__c auto = buildPLPolicy(acc.Id, 'Personal Auto', 1200);
        VRNA__Policy__c renters = buildPLPolicy(acc.Id, 'Renters', 400);

        Test.startTest();
        RI_LOBTaggingService.applyTagsOnInsert(new List<VRNA__Policy__c>{ auto, renters });
        Test.stopTest();

        System.assertEquals('Cross-Sell', auto.Policy_Identifier_Tag__c);
        System.assertEquals('Cross-Sell', renters.Policy_Identifier_Tag__c);
    }

    @IsTest
    static void renewalSameLOBInheritsAnchor() {
        Account acc = getTestAccount();
        VRNA__Policy__c original = buildPLPolicy(acc.Id, 'Homeowners', 1500);
        original.Policy_Identifier_Tag__c = 'Anchor';
        insert original;

        VRNA__Policy__c renewal = buildPLPolicy(acc.Id, 'Homeowners', 1600);
        renewal.VRNA__Prior_Expired_Policy__c = original.Id;

        Test.startTest();
        RI_LOBTaggingService.applyTagsOnInsert(new List<VRNA__Policy__c>{ renewal });
        Test.stopTest();

        System.assertEquals('Anchor', renewal.Policy_Identifier_Tag__c, 'Same-LOB renewal carries Anchor');
    }

    @IsTest
    static void renewalSameLOBInheritsCrossSell() {
        Account acc = getTestAccount();
        VRNA__Policy__c anchor = buildPLPolicy(acc.Id, 'Homeowners', 1500);
        anchor.Policy_Identifier_Tag__c = 'Anchor';
        insert anchor;

        VRNA__Policy__c originalCrossSell = buildPLPolicy(acc.Id, 'Personal Auto', 1200);
        originalCrossSell.Policy_Identifier_Tag__c = 'Cross-Sell';
        insert originalCrossSell;

        VRNA__Policy__c renewal = buildPLPolicy(acc.Id, 'Personal Auto', 1300);
        renewal.VRNA__Prior_Expired_Policy__c = originalCrossSell.Id;

        Test.startTest();
        RI_LOBTaggingService.applyTagsOnInsert(new List<VRNA__Policy__c>{ renewal });
        Test.stopTest();

        System.assertEquals('Cross-Sell', renewal.Policy_Identifier_Tag__c, 'Same-LOB renewal carries CrossSell');
    }

    @IsTest
    static void renewalSameLOBInheritsWinback() {
        Account acc = getTestAccount();
        VRNA__Policy__c winbackOriginal = buildPLPolicy(acc.Id, 'Homeowners', 1500);
        winbackOriginal.Policy_Identifier_Tag__c = 'Winback';
        insert winbackOriginal;

        VRNA__Policy__c renewal = buildPLPolicy(acc.Id, 'Homeowners', 1600);
        renewal.VRNA__Prior_Expired_Policy__c = winbackOriginal.Id;

        Test.startTest();
        RI_LOBTaggingService.applyTagsOnInsert(new List<VRNA__Policy__c>{ renewal });
        Test.stopTest();

        System.assertEquals('Winback', renewal.Policy_Identifier_Tag__c, 'Same-LOB renewal carries Winback');
    }

    @IsTest
    static void renewalDifferentLOBBreaksLineageGetsCrossSell() {
        Account acc = getTestAccount();
        VRNA__Policy__c original = buildPLPolicy(acc.Id, 'Renters', 400);
        original.Policy_Identifier_Tag__c = 'Anchor';
        insert original;

        VRNA__Policy__c newTerm = buildPLPolicy(acc.Id, 'Homeowners', 1500);
        newTerm.VRNA__Prior_Expired_Policy__c = original.Id;

        Test.startTest();
        RI_LOBTaggingService.applyTagsOnInsert(new List<VRNA__Policy__c>{ newTerm });
        Test.stopTest();

        System.assertEquals(
            'Cross-Sell',
            newTerm.Policy_Identifier_Tag__c,
            'LOB type change breaks lineage; non-fresh account -> CrossSell'
        );
    }

    @IsTest
    static void winbackPreSetIsNotOverwritten() {
        Account acc = getTestAccount();
        VRNA__Policy__c winback = buildPLPolicy(acc.Id, 'Homeowners', 1500);
        winback.Policy_Identifier_Tag__c = 'Winback';

        Test.startTest();
        RI_LOBTaggingService.applyTagsOnInsert(new List<VRNA__Policy__c>{ winback });
        Test.stopTest();

        System.assertEquals('Winback', winback.Policy_Identifier_Tag__c, 'Pre-set Winback must be preserved');
    }

    @IsTest
    static void emptyAndNullInputsAreSafe() {
        Test.startTest();
        RI_LOBTaggingService.applyTagsOnInsert(null);
        RI_LOBTaggingService.applyTagsOnInsert(new List<VRNA__Policy__c>());
        Test.stopTest();
    }

    @IsTest
    static void nullAccountIdIsSkipped() {
        VRNA__Policy__c p = new VRNA__Policy__c();
        p.VRNA__Policy_Type__c = 'Homeowners';

        Test.startTest();
        RI_LOBTaggingService.applyTagsOnInsert(new List<VRNA__Policy__c>{ p });
        Test.stopTest();

        System.assertEquals(null, p.Policy_Identifier_Tag__c, 'Null Account -> skipped, no tag');
    }

    @IsTest
    static void bulkInsertAcrossManyAccountsCorrectAndEfficient() {
        List<Account> accts = new List<Account>();
        for (Integer i = 0; i < 50; i++) {
            accts.add(RI_TestUtility.createAccount('Bulk Acct ' + i));
        }
        insert accts;

        List<VRNA__Policy__c> bulkPolicies = new List<VRNA__Policy__c>();
        for (Account a : accts) {
            bulkPolicies.add(buildPLPolicy(a.Id, 'Homeowners', 1500));
            bulkPolicies.add(buildPLPolicy(a.Id, 'Personal Auto', 1200));
            bulkPolicies.add(buildPLPolicy(a.Id, 'Renters', 400));
            bulkPolicies.add(buildPLPolicy(a.Id, 'Condominium', 800));
        }

        Test.startTest();
        Integer queriesBefore = Limits.getQueries();
        RI_LOBTaggingService.applyTagsOnInsert(bulkPolicies);
        Integer queriesAfter = Limits.getQueries();
        Test.stopTest();

        System.assert(queriesAfter - queriesBefore <= 1, 'At most 1 SOQL when no lineage involved');

        for (VRNA__Policy__c p : bulkPolicies) {
            String tag = p.Policy_Identifier_Tag__c;
            if (p.VRNA__Policy_Type__c == 'Homeowners') {
                System.assertEquals('Anchor', tag);
            } else {
                System.assertEquals('Cross-Sell', tag);
            }
        }
    }
}
