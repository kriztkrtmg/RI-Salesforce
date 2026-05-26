/**
 * @description DB-level tests for RI_LOBTaggingService.
 *              Mirrors RI_LOBTaggingService_TEST but verifies tags survive an actual
 *              INSERT and SOQL re-query.  Each test calls applyTagsOnInsert() to set
 *              the tag in memory, inserts the records, then re-queries to confirm the
 *              tag is persisted in the database.
 */
@IsTest
private class RI_LOBTaggingServiceDB_TEST {
    @TestSetup
    static void setup() {
        Account acc = RI_TestUtility.createAccount('LOB DB Tag Test Account');
        insert acc;
    }

    private static Account getTestAccount() {
        return [SELECT Id FROM Account LIMIT 1];
    }

    private static VRNA__Policy__c buildPL(Id acctId, String policyType, Decimal premium) {
        VRNA__Policy__c p = RI_TestUtility.createPolicy(acctId, 'Pre-Qualification', false);
        p.VRNA__Policy_Type__c = policyType;
        p.VRNA__Annualized_Premium__c = premium;
        return p;
    }

    private static VRNA__Policy__c buildCL(Id acctId, String policyType, Decimal premium) {
        VRNA__Policy__c p = RI_TestUtility.createPolicyCL(acctId, 'Pre-Qualification', false);
        p.VRNA__Policy_Type__c = policyType;
        p.VRNA__Annualized_Premium__c = premium;
        return p;
    }

    private static Map<Id, VRNA__Policy__c> requery(List<VRNA__Policy__c> policies) {
        return new Map<Id, VRNA__Policy__c>(
            [SELECT Id, VRNA__Policy_Type__c, Policy_Identifier_Tag__c FROM VRNA__Policy__c WHERE Id IN :policies]
        );
    }

    // ─── PL Bundle ────────────────────────────────────────────────────────────

    @IsTest
    static void plBundleHomeAutoTagsPersistedToDB() {
        Account acc = getTestAccount();
        VRNA__Policy__c home = buildPL(acc.Id, 'Homeowners', 1500);
        VRNA__Policy__c auto = buildPL(acc.Id, 'Personal Auto', 1200);
        List<VRNA__Policy__c> bundle = new List<VRNA__Policy__c>{ auto, home };

        Test.startTest();
        RI_LOBTaggingService.applyTagsOnInsert(bundle);
        insert bundle;
        Test.stopTest();

        Map<Id, VRNA__Policy__c> db = requery(bundle);
        System.assertEquals('Anchor', db.get(home.Id).Policy_Identifier_Tag__c, 'Homeowners = Anchor (PL priority 1)');
        System.assertEquals(
            'Cross-Sell',
            db.get(auto.Id).Policy_Identifier_Tag__c,
            'Personal Auto = CrossSell (bundle sibling)'
        );
    }

    @IsTest
    static void plBundleAutoRentersCondoTagsPersistedToDB() {
        Account acc = getTestAccount();
        VRNA__Policy__c auto = buildPL(acc.Id, 'Personal Auto', 1200);
        VRNA__Policy__c renters = buildPL(acc.Id, 'Renters', 400);
        VRNA__Policy__c condo = buildPL(acc.Id, 'Condominium', 800);
        List<VRNA__Policy__c> bundle = new List<VRNA__Policy__c>{ renters, condo, auto };

        Test.startTest();
        RI_LOBTaggingService.applyTagsOnInsert(bundle);
        insert bundle;
        Test.stopTest();

        Map<Id, VRNA__Policy__c> db = requery(bundle);
        System.assertEquals(
            'Anchor',
            db.get(auto.Id).Policy_Identifier_Tag__c,
            'Auto = Anchor (highest PL rank among the three)'
        );
        System.assertEquals('Cross-Sell', db.get(renters.Id).Policy_Identifier_Tag__c, 'Renters = CrossSell');
        System.assertEquals('Cross-Sell', db.get(condo.Id).Policy_Identifier_Tag__c, 'Condo = CrossSell');
    }

    @IsTest
    static void plBundleAllFivePriorityTypesTagsPersistedToDB() {
        Account acc = getTestAccount();
        VRNA__Policy__c home = buildPL(acc.Id, 'Homeowners', 1500);
        VRNA__Policy__c auto = buildPL(acc.Id, 'Personal Auto', 1200);
        VRNA__Policy__c renters = buildPL(acc.Id, 'Renters', 400);
        VRNA__Policy__c condo = buildPL(acc.Id, 'Condominium', 800);
        VRNA__Policy__c umbrella = buildPL(acc.Id, 'Personal Umbrella', 600);
        List<VRNA__Policy__c> bundle = new List<VRNA__Policy__c>{ umbrella, condo, renters, auto, home };

        Test.startTest();
        RI_LOBTaggingService.applyTagsOnInsert(bundle);
        insert bundle;
        Test.stopTest();

        Map<Id, VRNA__Policy__c> db = requery(bundle);
        System.assertEquals('Anchor', db.get(home.Id).Policy_Identifier_Tag__c, 'Homeowners = Anchor (PL priority 1)');
        System.assertEquals('Cross-Sell', db.get(auto.Id).Policy_Identifier_Tag__c, 'Auto = CrossSell');
        System.assertEquals('Cross-Sell', db.get(renters.Id).Policy_Identifier_Tag__c, 'Renters = CrossSell');
        System.assertEquals('Cross-Sell', db.get(condo.Id).Policy_Identifier_Tag__c, 'Condo = CrossSell');
        System.assertEquals('Cross-Sell', db.get(umbrella.Id).Policy_Identifier_Tag__c, 'Umbrella = CrossSell');
    }

    // ─── CL Bundle ────────────────────────────────────────────────────────────

    @IsTest
    static void clBundleBopGlTagsPersistedToDB() {
        Account acc = getTestAccount();
        VRNA__Policy__c bop = buildCL(acc.Id, 'BOP Liability', 5000);
        VRNA__Policy__c gl = buildCL(acc.Id, 'General Liability', 3000);
        List<VRNA__Policy__c> bundle = new List<VRNA__Policy__c>{ gl, bop };

        Test.startTest();
        RI_LOBTaggingService.applyTagsOnInsert(bundle);
        insert bundle;
        Test.stopTest();

        Map<Id, VRNA__Policy__c> db = requery(bundle);
        System.assertEquals(
            'Anchor',
            db.get(bop.Id).Policy_Identifier_Tag__c,
            'BOP Liability = Anchor (CL priority 1)'
        );
        System.assertEquals('Cross-Sell', db.get(gl.Id).Policy_Identifier_Tag__c, 'General Liability = CrossSell');
    }

    @IsTest
    static void clBundleBopPropertyBusinessAutoGlTagsPersistedToDB() {
        Account acc = getTestAccount();
        VRNA__Policy__c bopProp = buildCL(acc.Id, 'BOP Property', 4000);
        VRNA__Policy__c bizAuto = buildCL(acc.Id, 'Business Automobile', 3500);
        VRNA__Policy__c gl = buildCL(acc.Id, 'General Liability', 3000);
        List<VRNA__Policy__c> bundle = new List<VRNA__Policy__c>{ gl, bizAuto, bopProp };

        Test.startTest();
        RI_LOBTaggingService.applyTagsOnInsert(bundle);
        insert bundle;
        Test.stopTest();

        Map<Id, VRNA__Policy__c> db = requery(bundle);
        System.assertEquals(
            'Anchor',
            db.get(bopProp.Id).Policy_Identifier_Tag__c,
            'BOP Property = Anchor (CL priority 2, highest present)'
        );
        System.assertEquals(
            'Cross-Sell',
            db.get(bizAuto.Id).Policy_Identifier_Tag__c,
            'Business Automobile = CrossSell'
        );
        System.assertEquals('Cross-Sell', db.get(gl.Id).Policy_Identifier_Tag__c, 'General Liability = CrossSell');
    }

    @IsTest
    static void clBundleAllSixPriorityTypesTagsPersistedToDB() {
        Account acc = getTestAccount();
        VRNA__Policy__c bopLiab = buildCL(acc.Id, 'BOP Liability', 5000);
        VRNA__Policy__c bopProp = buildCL(acc.Id, 'BOP Property', 4000);
        VRNA__Policy__c bizAuto = buildCL(acc.Id, 'Business Automobile', 3500);
        VRNA__Policy__c gl = buildCL(acc.Id, 'General Liability', 3000);
        VRNA__Policy__c wc = buildCL(acc.Id, 'Worker\'s Compensation', 2500);
        VRNA__Policy__c cyber = buildCL(acc.Id, 'Commercial Cyber And Privacy Liability', 2000);
        List<VRNA__Policy__c> bundle = new List<VRNA__Policy__c>{ cyber, wc, gl, bizAuto, bopProp, bopLiab };

        Test.startTest();
        RI_LOBTaggingService.applyTagsOnInsert(bundle);
        insert bundle;
        Test.stopTest();

        Map<Id, VRNA__Policy__c> db = requery(bundle);
        System.assertEquals(
            'Anchor',
            db.get(bopLiab.Id).Policy_Identifier_Tag__c,
            'BOP Liability = Anchor (CL priority 1)'
        );
        System.assertEquals('Cross-Sell', db.get(bopProp.Id).Policy_Identifier_Tag__c, 'BOP Property = CrossSell');
        System.assertEquals(
            'Cross-Sell',
            db.get(bizAuto.Id).Policy_Identifier_Tag__c,
            'Business Automobile = CrossSell'
        );
        System.assertEquals('Cross-Sell', db.get(gl.Id).Policy_Identifier_Tag__c, 'General Liability = CrossSell');
        System.assertEquals('Cross-Sell', db.get(wc.Id).Policy_Identifier_Tag__c, 'WC = CrossSell');
        System.assertEquals('Cross-Sell', db.get(cyber.Id).Policy_Identifier_Tag__c, 'Cyber = CrossSell');
    }

    // ─── Mixed PL + CL Bundle ─────────────────────────────────────────────────

    @IsTest
    static void mixedPlClBundlePlPriorityWinsTagsPersistedToDB() {
        Account acc = getTestAccount();
        VRNA__Policy__c home = buildPL(acc.Id, 'Homeowners', 1500);
        VRNA__Policy__c bop = buildCL(acc.Id, 'BOP Liability', 5000);
        List<VRNA__Policy__c> bundle = new List<VRNA__Policy__c>{ bop, home };

        Test.startTest();
        RI_LOBTaggingService.applyTagsOnInsert(bundle);
        insert bundle;
        Test.stopTest();

        Map<Id, VRNA__Policy__c> db = requery(bundle);
        System.assertEquals(
            'Anchor',
            db.get(home.Id).Policy_Identifier_Tag__c,
            'PL priority is checked first — Homeowners wins Anchor over BOP'
        );
        System.assertEquals(
            'Cross-Sell',
            db.get(bop.Id).Policy_Identifier_Tag__c,
            'BOP Liability = CrossSell when PL type present in same bundle'
        );
    }

    @IsTest
    static void mixedPlClBundleCLOnlyTypesCLAnchorTagsPersistedToDB() {
        Account acc = getTestAccount();
        VRNA__Policy__c bop = buildCL(acc.Id, 'BOP Liability', 5000);
        VRNA__Policy__c gl = buildCL(acc.Id, 'General Liability', 3000);
        VRNA__Policy__c accident = buildPL(acc.Id, 'Accident', 200);
        List<VRNA__Policy__c> bundle = new List<VRNA__Policy__c>{ accident, gl, bop };

        Test.startTest();
        RI_LOBTaggingService.applyTagsOnInsert(bundle);
        insert bundle;
        Test.stopTest();

        Map<Id, VRNA__Policy__c> db = requery(bundle);
        System.assertEquals(
            'Anchor',
            db.get(bop.Id).Policy_Identifier_Tag__c,
            'BOP Liability = Anchor (CL priority wins; Accident is specialty with no PL priority rank)'
        );
        System.assertEquals('Cross-Sell', db.get(gl.Id).Policy_Identifier_Tag__c, 'GL = CrossSell');
        System.assertEquals(
            'Cross-Sell',
            db.get(accident.Id).Policy_Identifier_Tag__c,
            'Accident = CrossSell (specialty sibling)'
        );
    }

    // ─── Non-fresh account ────────────────────────────────────────────────────

    @IsTest
    static void plBundleOnNonFreshAccountAllCrossSellTagsPersistedToDB() {
        Account acc = getTestAccount();
        VRNA__Policy__c existing = buildPL(acc.Id, 'Homeowners', 1500);
        insert existing;

        VRNA__Policy__c auto = buildPL(acc.Id, 'Personal Auto', 1200);
        VRNA__Policy__c renters = buildPL(acc.Id, 'Renters', 400);
        List<VRNA__Policy__c> bundle = new List<VRNA__Policy__c>{ auto, renters };

        Test.startTest();
        RI_LOBTaggingService.applyTagsOnInsert(bundle);
        insert bundle;
        Test.stopTest();

        Map<Id, VRNA__Policy__c> db = requery(bundle);
        System.assertEquals(
            'Cross-Sell',
            db.get(auto.Id).Policy_Identifier_Tag__c,
            'Non-fresh account: Auto = CrossSell'
        );
        System.assertEquals(
            'Cross-Sell',
            db.get(renters.Id).Policy_Identifier_Tag__c,
            'Non-fresh account: Renters = CrossSell'
        );
    }

    @IsTest
    static void clBundleOnNonFreshAccountAllCrossSellTagsPersistedToDB() {
        Account acc = getTestAccount();
        VRNA__Policy__c existing = buildCL(acc.Id, 'BOP Liability', 5000);
        insert existing;

        VRNA__Policy__c gl = buildCL(acc.Id, 'General Liability', 3000);
        VRNA__Policy__c wc = buildCL(acc.Id, 'Worker\'s Compensation', 2500);
        List<VRNA__Policy__c> bundle = new List<VRNA__Policy__c>{ gl, wc };

        Test.startTest();
        RI_LOBTaggingService.applyTagsOnInsert(bundle);
        insert bundle;
        Test.stopTest();

        Map<Id, VRNA__Policy__c> db = requery(bundle);
        System.assertEquals('Cross-Sell', db.get(gl.Id).Policy_Identifier_Tag__c, 'Non-fresh account: GL = CrossSell');
        System.assertEquals('Cross-Sell', db.get(wc.Id).Policy_Identifier_Tag__c, 'Non-fresh account: WC = CrossSell');
    }

    // ─── Renewal lineage carries through DB round-trip ───────────────────────

    @IsTest
    static void plRenewalAnchorLineagePersistedToDB() {
        Account acc = getTestAccount();
        VRNA__Policy__c prior = buildPL(acc.Id, 'Homeowners', 1500);
        prior.Policy_Identifier_Tag__c = 'Anchor';
        insert prior;

        VRNA__Policy__c renewal = buildPL(acc.Id, 'Homeowners', 1600);
        renewal.VRNA__Prior_Expired_Policy__c = prior.Id;

        Test.startTest();
        RI_LOBTaggingService.applyTagsOnInsert(new List<VRNA__Policy__c>{ renewal });
        insert renewal;
        Test.stopTest();

        VRNA__Policy__c db = [SELECT Policy_Identifier_Tag__c FROM VRNA__Policy__c WHERE Id = :renewal.Id];
        System.assertEquals(
            'Anchor',
            db.Policy_Identifier_Tag__c,
            'Renewal inherits Anchor from prior — persisted to DB'
        );
    }

    @IsTest
    static void clRenewalCrossSellLineagePersistedToDB() {
        Account acc = getTestAccount();
        VRNA__Policy__c anchor = buildCL(acc.Id, 'BOP Liability', 5000);
        anchor.Policy_Identifier_Tag__c = 'Anchor';
        insert anchor;

        VRNA__Policy__c priorGl = buildCL(acc.Id, 'General Liability', 3000);
        priorGl.Policy_Identifier_Tag__c = 'Cross-Sell';
        insert priorGl;

        VRNA__Policy__c renewal = buildCL(acc.Id, 'General Liability', 3200);
        renewal.VRNA__Prior_Expired_Policy__c = priorGl.Id;

        Test.startTest();
        RI_LOBTaggingService.applyTagsOnInsert(new List<VRNA__Policy__c>{ renewal });
        insert renewal;
        Test.stopTest();

        VRNA__Policy__c db = [SELECT Policy_Identifier_Tag__c FROM VRNA__Policy__c WHERE Id = :renewal.Id];
        System.assertEquals(
            'Cross-Sell',
            db.Policy_Identifier_Tag__c,
            'CL renewal inherits CrossSell from prior GL — persisted to DB'
        );
    }
}
