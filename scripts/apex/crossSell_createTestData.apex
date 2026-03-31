/**
 * Anonymous Apex — Cross-Sell Recommendations Test Data Setup
 * VRNA-10627 | Renegade Insurance / Veruna AMS
 *
 * Creates 5 representative Account + Policy combinations to exercise
 * every major path through RI_CrossSellService.getRecommendations()
 *
 * Run with:
 *   sf apex run --file scripts/apex/crossSell_createTestData.apex --target-org <alias>
 *
 * After running, note the Account IDs printed to the debug log and pass
 * them to the manual verification script (crossSell_verifyRecommendations.apex).
 */

// ── Record Type IDs ───────────────────────────────────────────────────────────
Id indAccRT = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
    .get('Individual_Account_Suspect_Prospect').getRecordTypeId();
Id policyPersonalRT = Schema.SObjectType.VRNA__Policy__c.getRecordTypeInfosByDeveloperName()
    .get('Prospective_PL').getRecordTypeId();

// ── Helper: build a minimal Account ──────────────────────────────────────────
Account buildAccount(String firstName, String lastName, String state, String stateCode, String zip) {
    Account a = new Account();
    a.RecordTypeId = indAccRT;
    a.VRNA__First_Name__c = firstName;
    a.VRNA__Last_Name__c  = lastName;
    a.Name                = firstName + ' ' + lastName;
    a.BillingStreet       = '100 Test Street';
    a.BillingCity         = 'Test City';
    a.BillingState        = state;
    a.BillingStateCode    = stateCode;
    a.BillingPostalCode   = zip;
    a.VRNA__Email__c      = (firstName + '.' + lastName + '@crossselltest.invalid').toLowerCase();
    a.Phone               = '8005550100';
    a.Creation_Source__c  = 'Manual';
    return a;
}

// ── Helper: build a minimal Policy ───────────────────────────────────────────
VRNA__Policy__c buildPolicy(Id accountId, String status, String policyType, Id rtId) {
    VRNA__Policy__c p = new VRNA__Policy__c();
    p.RecordTypeId                       = rtId;
    p.VRNA__Account__c                   = accountId;
    p.VRNA__Status__c                    = status;
    p.VRNA__Policy_Type__c               = policyType;
    p.VRNA__Effective_Date__c            = System.today();
    p.VRNA__Expiration_Date__c           = System.today().addYears(1);
    p.VRNA__Target_Premium__c            = 1200;
    p.VRNA__Annualized_Premium__c        = 1200;
    p.VRNA__Initial_Premium_Amount__c    = 1200;
    p.Risk_Address__Street__s            = '100 Test Street';
    p.Risk_Address__City__s              = 'Miami';
    p.Risk_Address__PostalCode__s        = '33101';
    p.Risk_Address__StateCode__s         = 'FL';
    p.VRNA__Policy_Issuing_State_picklist__c = 'FL';
    return p;
}

// ══════════════════════════════════════════════════════════════════════════════
// SCENARIO 1 — FL Homeowners only  (prime cross-sell: Flood + Auto expected)
// ══════════════════════════════════════════════════════════════════════════════
Account acc1 = buildAccount('Alice', 'FloodCandidate', 'Florida', 'FL', '33101');
insert acc1;
VRNA__Policy__c p1 = buildPolicy(acc1.Id, 'Active', 'Homeowners', policyPersonalRT);
insert p1;
System.debug('SCENARIO 1 — FL Homeowners only   | Account.Id = ' + acc1.Id);

// ══════════════════════════════════════════════════════════════════════════════
// SCENARIO 2 — FL Homeowners + Personal Auto (both Active)
//              Fewer cross-sell gaps; Flood still likely
// ══════════════════════════════════════════════════════════════════════════════
Account acc2 = buildAccount('Bob', 'BundledCustomer', 'Florida', 'FL', '33101');
insert acc2;
List<VRNA__Policy__c> acc2Policies = new List<VRNA__Policy__c>{
    buildPolicy(acc2.Id, 'Active', 'Homeowners',    policyPersonalRT),
    buildPolicy(acc2.Id, 'Active', 'Personal Auto', policyPersonalRT)
};
insert acc2Policies;
System.debug('SCENARIO 2 — FL Home + Auto (both Active)  | Account.Id = ' + acc2.Id);

// ══════════════════════════════════════════════════════════════════════════════
// SCENARIO 3 — FL Homeowners (Active) + Personal Auto (Cancelled)
//              Cancelled policy must be EXCLUDED from existing_policies
//              Expected: service treats customer as Home-only → same as Scenario 1
// ══════════════════════════════════════════════════════════════════════════════
Account acc3 = buildAccount('Carol', 'CancelledAuto', 'Florida', 'FL', '33101');
insert acc3;
List<VRNA__Policy__c> acc3Policies = new List<VRNA__Policy__c>{
    buildPolicy(acc3.Id, 'Active',    'Homeowners',    policyPersonalRT),
    buildPolicy(acc3.Id, 'Cancelled', 'Personal Auto', policyPersonalRT)
};
insert acc3Policies;
System.debug('SCENARIO 3 — Home Active + Auto Cancelled  | Account.Id = ' + acc3.Id);

// ══════════════════════════════════════════════════════════════════════════════
// SCENARIO 4 — TX account, no policies (new prospect)
//              existing_policies should be empty []
//              API should return broadest recommendation set
// ══════════════════════════════════════════════════════════════════════════════
Account acc4 = buildAccount('Dave', 'NewProspect', 'Texas', 'TX', '75001');
insert acc4;
// Intentionally no policies
System.debug('SCENARIO 4 — TX no policies (new prospect) | Account.Id = ' + acc4.Id);

// ══════════════════════════════════════════════════════════════════════════════
// SCENARIO 5 — FL account with TWO Active Homeowners policies
//              Deduplication test: existing_policies must contain "Homeowners" once
// ══════════════════════════════════════════════════════════════════════════════
Account acc5 = buildAccount('Eve', 'DuplicatePolicy', 'Florida', 'FL', '33101');
insert acc5;
List<VRNA__Policy__c> acc5Policies = new List<VRNA__Policy__c>{
    buildPolicy(acc5.Id, 'Active', 'Homeowners', policyPersonalRT),
    buildPolicy(acc5.Id, 'Active', 'Homeowners', policyPersonalRT)
};
insert acc5Policies;
System.debug('SCENARIO 5 — Duplicate Homeowners policies | Account.Id = ' + acc5.Id);

// ── Summary ───────────────────────────────────────────────────────────────────
System.debug('');
System.debug('=== Cross-Sell Test Data Created ===');
System.debug('Scenario 1 (FL, Homeowners only):           ' + acc1.Id);
System.debug('Scenario 2 (FL, Home + Auto both active):   ' + acc2.Id);
System.debug('Scenario 3 (FL, Home active / Auto cancelled): ' + acc3.Id);
System.debug('Scenario 4 (TX, no policies):               ' + acc4.Id);
System.debug('Scenario 5 (FL, duplicate Homeowners):      ' + acc5.Id);
System.debug('Copy the IDs above into crossSell_verifyRecommendations.apex');
