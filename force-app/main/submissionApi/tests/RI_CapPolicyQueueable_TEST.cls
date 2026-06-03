@IsTest
private class RI_CapPolicyQueueable_TEST {
    @TestSetup
    static void setup() {
        RI_CapApi_TestData.adminUser();
    }

    @IsTest
    static void upsertsPolicyAndChildren() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Account a = new Account(
                Name = 'Test',
                Legacy_AccountId__c = 'acc-pq-1',
                VRNA__First_Name__c = 'T',
                VRNA__Last_Name__c = 'User',
                VRNA__Email__c = 't@example.com',
                Phone = '5555550000'
            );
            insert a;
            Submission__c envelope = new Submission__c(
                Natural_Key_Hash__c = 'sub-pq-1',
                Status__c = 'processing',
                Policy_Outcomes_JSON__c = '[]',
                Account__c = a.Id
            );
            insert envelope;

            RI_CapPolicyDTO.PolicyDTO policy = RI_CapApi_TestData.buildPersonalAutoPolicy('acc-pq-1');

            Test.startTest();
            System.enqueueJob(new RI_CapPolicyQueueable(policy, 0, 1, a.Id, envelope.Id, 'sub-pq-1', true));
            Test.stopTest();

            // CAP queueable does not write Legacy_PolicyId__c (server owns
            // identity); find the inserted policy via the parent account.
            List<VRNA__Policy__c> policies = [
                SELECT Id, VRNA__Account__c, VRNA__Policy_Type__c
                FROM VRNA__Policy__c
                WHERE VRNA__Account__c = :a.Id
                ORDER BY CreatedDate DESC
            ];
            System.assertEquals(1, policies.size(), 'policy should be upserted');
            System.assertEquals(a.Id, policies[0].VRNA__Account__c);

            Id policyId = policies[0].Id;
            System.assertEquals(1, [SELECT COUNT() FROM Driver__c WHERE Policy__c = :policyId]);
            System.assertEquals(1, [SELECT COUNT() FROM Vehicle__c WHERE Policy__c = :policyId]);
            System.assertEquals(1, [SELECT COUNT() FROM RI_Coverage__c WHERE Policy__c = :policyId]);

            Submission__c finalEnv = [
                SELECT Status__c, Policy_Outcomes_JSON__c
                FROM Submission__c
                WHERE Id = :envelope.Id
            ];
            System.assertEquals('completed', finalEnv.Status__c);
            System.assert(finalEnv.Policy_Outcomes_JSON__c.contains('"status":"ok"'), finalEnv.Policy_Outcomes_JSON__c);
        }
    }

    @IsTest
    static void vehicleMapsToDriverByLicense() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Account a = new Account(
                Name = 'Test2',
                Legacy_AccountId__c = 'acc-pq-2',
                VRNA__First_Name__c = 'T',
                VRNA__Last_Name__c = 'U',
                VRNA__Email__c = 't2@example.com',
                Phone = '5555550001'
            );
            insert a;
            Submission__c envelope = new Submission__c(
                Natural_Key_Hash__c = 'sub-pq-2',
                Status__c = 'processing',
                Policy_Outcomes_JSON__c = '[]',
                Account__c = a.Id
            );
            insert envelope;

            RI_CapPolicyDTO.PolicyDTO policy = RI_CapApi_TestData.buildPersonalAutoPolicy('acc-pq-2');

            Test.startTest();
            System.enqueueJob(new RI_CapPolicyQueueable(policy, 0, 1, a.Id, envelope.Id, 'sub-pq-2', true));
            Test.stopTest();

            List<Vehicle__c> vs = [
                SELECT Primary_Driver__c
                FROM Vehicle__c
                WHERE Policy__r.VRNA__Account__c = :a.Id
            ];
            System.assertEquals(1, vs.size());
            System.assertNotEquals(null, vs[0].Primary_Driver__c, 'Primary driver should resolve from licenseNumber');
        }
    }

    @IsTest
    static void homeownersPolicyWithPropertyAndMortgagee() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Account a = new Account(
                Name = 'H',
                Legacy_AccountId__c = 'acc-ho',
                VRNA__First_Name__c = 'H',
                VRNA__Last_Name__c = 'O',
                VRNA__Email__c = 'ho@example.com',
                Phone = '5550009999'
            );
            insert a;
            Submission__c env = new Submission__c(
                Natural_Key_Hash__c = 'sub-ho',
                Status__c = 'processing',
                Policy_Outcomes_JSON__c = '[]',
                Account__c = a.Id
            );
            insert env;

            RI_CapPolicyDTO.PolicyDTO p = RI_CapApi_TestData.buildPersonalAutoPolicy('acc-ho');
            p.policyId = 'pol-ho-1';
            p.lineOfBusiness = 'homeowners';
            p.drivers = null;
            p.vehicles = null;
            p.property = new RI_CapPolicyDTO.Property();
            p.property.dwellingType = 'single_family';
            p.property.yearBuilt = 1998;
            p.property.squareFeet = 2200;
            p.property.address = RI_CapApi_TestData.buildAddress();
            p.property.valuation = new RI_CapPolicyDTO.PropertyValuation();
            p.property.valuation.replacementCost = 385000;
            // mortgagee nests under property now
            p.property.mortgagee = new RI_CapPolicyDTO.Mortgagee();
            p.property.mortgagee.name = 'Wells Fargo';

            Test.startTest();
            System.enqueueJob(new RI_CapPolicyQueueable(p, 0, 1, a.Id, env.Id, 'sub-ho', true));
            Test.stopTest();

            System.assertEquals(1, [SELECT COUNT() FROM VRNA__Policy__c WHERE VRNA__Account__c = :a.Id]);
            System.assertEquals(1, [SELECT COUNT() FROM Property__c WHERE Mortgagee_Full_Name__c = 'Wells Fargo']);
        }
    }

    @IsTest
    static void bopPolicyWithLocations() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Account a = new Account(
                Name = 'B',
                Legacy_AccountId__c = 'acc-bp',
                VRNA__First_Name__c = 'B',
                VRNA__Last_Name__c = 'P',
                VRNA__Email__c = 'bp@example.com',
                Phone = '5550007777'
            );
            insert a;
            Submission__c env = new Submission__c(
                Natural_Key_Hash__c = 'sub-bp',
                Status__c = 'processing',
                Policy_Outcomes_JSON__c = '[]',
                Account__c = a.Id
            );
            insert env;

            RI_CapPolicyDTO.PolicyDTO p = RI_CapApi_TestData.buildPersonalAutoPolicy('acc-bp');
            p.policyId = 'pol-bp-1';
            p.lineOfBusiness = 'bop';
            p.drivers = null;
            p.vehicles = null;
            p.locations = new List<RI_CapPolicyDTO.Location>();
            RI_CapPolicyDTO.Location loc = new RI_CapPolicyDTO.Location();
            loc.locationId = 'loc-bp-1';
            loc.isPrimary = true;
            loc.address = RI_CapApi_TestData.buildAddress();
            loc.buildingOwnership = 'owned';
            loc.yearBuilt = 2005;
            loc.squareFeet = 5000;
            loc.buildingLimit = 1500000;
            p.locations.add(loc);

            Test.startTest();
            System.enqueueJob(new RI_CapPolicyQueueable(p, 0, 1, a.Id, env.Id, 'sub-bp', true));
            Test.stopTest();

            System.assertEquals(1, [SELECT COUNT() FROM RI_Location__c WHERE Policy__r.VRNA__Account__c = :a.Id]);
        }
    }

    @IsTest
    static void policyFailureMarksEnvelopeFailed() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Account a = new Account(
                Name = 'FF',
                Legacy_AccountId__c = 'acc-ff',
                VRNA__First_Name__c = 'F',
                VRNA__Last_Name__c = 'F',
                VRNA__Email__c = 'ff@example.com',
                Phone = '5550006666'
            );
            insert a;
            Submission__c env = new Submission__c(
                Natural_Key_Hash__c = 'sub-ff',
                Status__c = 'processing',
                Policy_Outcomes_JSON__c = '[]',
                Account__c = a.Id
            );
            insert env;

            Test.startTest();
            System.enqueueJob(new RI_CapPolicyQueueable(null, 0, 1, a.Id, env.Id, 'sub-ff', true));
            Test.stopTest();

            env = [SELECT Status__c, Policy_Outcomes_JSON__c FROM Submission__c WHERE Id = :env.Id];
            System.assertEquals('failed', env.Status__c);
            System.assert(env.Policy_Outcomes_JSON__c.contains('"status":"failed"'), env.Policy_Outcomes_JSON__c);
        }
    }

    // ==== Phase 2: property sub-objects map to Property__c columns ====

    @IsTest
    static void propertySubObjectsWriteToColumns() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Account a = new Account(
                Name = 'PropSub',
                Legacy_AccountId__c = 'acc-psub',
                VRNA__First_Name__c = 'P',
                VRNA__Last_Name__c = 'S',
                VRNA__Email__c = 'psub@example.com',
                Phone = '5550005555'
            );
            insert a;
            Submission__c env = new Submission__c(
                Natural_Key_Hash__c = 'sub-psub',
                Status__c = 'processing',
                Policy_Outcomes_JSON__c = '[]',
                Account__c = a.Id
            );
            insert env;

            RI_CapPolicyDTO.PolicyDTO p = RI_CapApi_TestData.buildPersonalAutoPolicy('acc-psub');
            p.policyId = 'pol-psub';
            p.lineOfBusiness = 'homeowners';
            p.drivers = null;
            p.vehicles = null;
            p.property = new RI_CapPolicyDTO.Property();
            p.property.address = RI_CapApi_TestData.buildAddress();
            p.property.dwellingType = 'single_family';
            p.property.yearBuilt = 1998;
            p.property.squareFeet = 2200;
            p.property.valuation = new RI_CapPolicyDTO.PropertyValuation();
            p.property.valuation.replacementCost = 385000;

            // Phase 2 sub-objects
            p.property.basement = new RI_CapPolicyDTO.PropertyBasement();
            p.property.basement.present = true;
            p.property.fireProtection = new RI_CapPolicyDTO.PropertyFireProtection();
            p.property.fireProtection.distanceToHydrantFt = 500;
            p.property.fireProtection.distanceToStationMiles = 2.5;
            p.property.exposures = new RI_CapPolicyDTO.PropertyExposures();
            p.property.exposures.businessOnPremises = true;

            Test.startTest();
            System.enqueueJob(new RI_CapPolicyQueueable(p, 0, 1, a.Id, env.Id, 'sub-psub', true));
            Test.stopTest();

            List<Property__c> props = [
                SELECT Basement__c, Distance_To_Fire_Hydrant__c, Distance_To_Fire_Station__c, Business_On_Premises__c
                FROM Property__c
                WHERE Account__c = :a.Id
            ];
            System.assertEquals(1, props.size(), 'expected one Property__c');
            System.assertEquals(true, props[0].Basement__c, 'basement.present should map to Basement__c');
            System.assertEquals(500, props[0].Distance_To_Fire_Hydrant__c, 'fireProtection.distanceToHydrantFt');
            System.assertEquals(2.5, props[0].Distance_To_Fire_Station__c, 'fireProtection.distanceToStationMiles');
            System.assertEquals(true, props[0].Business_On_Premises__c, 'exposures.businessOnPremises');
        }
    }

    // ==== Phase 2: beneficiaries write to RI_Beneficiary__c ====

    @IsTest
    static void lifePolicyBeneficiariesWriteToObject() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Account a = new Account(
                Name = 'L',
                Legacy_AccountId__c = 'acc-lif',
                VRNA__First_Name__c = 'L',
                VRNA__Last_Name__c = 'F',
                VRNA__Email__c = 'lif@example.com',
                Phone = '5550006666'
            );
            insert a;
            Submission__c env = new Submission__c(
                Natural_Key_Hash__c = 'sub-lif',
                Status__c = 'processing',
                Policy_Outcomes_JSON__c = '[]',
                Account__c = a.Id
            );
            insert env;

            RI_CapPolicyDTO.PolicyDTO p = RI_CapApi_TestData.buildPersonalAutoPolicy('acc-lif');
            p.policyId = 'pol-lif';
            p.lineOfBusiness = 'life';
            p.drivers = null;
            p.vehicles = null;

            RI_CapPolicyDTO.Beneficiary b1 = new RI_CapPolicyDTO.Beneficiary();
            b1.beneficiaryId = 'ben-1';
            b1.firstName = 'Sarah';
            b1.lastName = 'Richardson';
            b1.relationship = 'spouse';
            b1.percentage = 100;
            b1.type = 'primary';
            b1.dateOfBirth = '1987-03-22';
            p.beneficiaries = new List<RI_CapPolicyDTO.Beneficiary>{ b1 };

            Test.startTest();
            System.enqueueJob(new RI_CapPolicyQueueable(p, 0, 1, a.Id, env.Id, 'sub-lif', true));
            Test.stopTest();

            List<RI_Beneficiary__c> benefs = [
                SELECT First_Name__c, Last_Name__c, Relationship__c, Percentage__c, Type__c, Policy__c
                FROM RI_Beneficiary__c
                WHERE Policy__r.VRNA__Account__c = :a.Id
            ];
            System.assertEquals(1, benefs.size(), 'expected one beneficiary record');
            System.assertEquals('Sarah', benefs[0].First_Name__c);
            System.assertEquals(100, benefs[0].Percentage__c);
        }
    }

    // ==== Phase 2: Per_Disablement_Limit__c on RI_Coverage__c ====

    @IsTest
    static void coveragePerDisablementLimitIsWritten() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Account a = new Account(
                Name = 'PDL',
                Legacy_AccountId__c = 'acc-pdl',
                VRNA__First_Name__c = 'P',
                VRNA__Last_Name__c = 'L',
                VRNA__Email__c = 'pdl@example.com',
                Phone = '5550007777'
            );
            insert a;
            Submission__c env = new Submission__c(
                Natural_Key_Hash__c = 'sub-pdl',
                Status__c = 'processing',
                Policy_Outcomes_JSON__c = '[]',
                Account__c = a.Id
            );
            insert env;

            RI_CapPolicyDTO.PolicyDTO p = RI_CapApi_TestData.buildPersonalAutoPolicy('acc-pdl');
            p.policyId = 'pol-pdl';
            RI_CapPolicyDTO.Coverage cov = new RI_CapPolicyDTO.Coverage();
            cov.coverageId = 'cov-roadside';
            cov.type = 'roadside_assistance';
            cov.perDisablementLimit = 100;
            cov.dailyLimit = 50;
            cov.maxDays = 30;
            cov.appliesTo = 'all_vehicles';
            p.coverages.add(cov);

            Test.startTest();
            System.enqueueJob(new RI_CapPolicyQueueable(p, 0, 1, a.Id, env.Id, 'sub-pdl', true));
            Test.stopTest();

            List<RI_Coverage__c> covs = [
                SELECT Per_Disablement_Limit__c, Coverage_Type__c
                FROM RI_Coverage__c
                WHERE Policy__r.VRNA__Account__c = :a.Id AND Coverage_Type__c = 'roadside_assistance'
            ];
            System.assertEquals(1, covs.size());
            System.assertEquals(100, covs[0].Per_Disablement_Limit__c);
            System.assertEquals('roadside_assistance', covs[0].Coverage_Type__c);
        }
    }

    // ==== CAP: policies are reached via Account, not via a Policy.Submission__c lookup ====

    @IsTest
    static void policyIsLinkedToParentAccountAndCarriesSubmissionIdGrouper() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Account a = new Account(
                Name = 'Lookup',
                Legacy_AccountId__c = 'acc-lk',
                VRNA__First_Name__c = 'L',
                VRNA__Last_Name__c = 'K',
                VRNA__Email__c = 'lk@example.com',
                Phone = '5550008888'
            );
            insert a;
            Submission__c env = new Submission__c(
                Natural_Key_Hash__c = 'sub-lk',
                Status__c = 'processing',
                Policy_Outcomes_JSON__c = '[]',
                Account__c = a.Id
            );
            insert env;

            RI_CapPolicyDTO.PolicyDTO p = RI_CapApi_TestData.buildPersonalAutoPolicy('acc-lk');
            p.policyId = 'pol-lk';

            Test.startTest();
            System.enqueueJob(new RI_CapPolicyQueueable(p, 0, 1, a.Id, env.Id, 'sub-lk', true));
            Test.stopTest();

            List<VRNA__Policy__c> policies = [
                SELECT VRNA__Account__c
                FROM VRNA__Policy__c
                WHERE VRNA__Account__c = :a.Id
            ];
            System.assertEquals(1, policies.size());
            System.assertEquals(a.Id, policies[0].VRNA__Account__c, 'policy should link to the account');
        }
    }

    @IsTest
    static void truckerDriverAndVehicleColumnsRoundTrip() {
        // Step 1b wire-up: drivers[].licenseClass -> Driver__c.License_Class__c;
        // vehicles[].gvwr -> Vehicle__c.GVWR__c; vehicles[].vehicleClass ->
        // Vehicle__c.Vehicle_Class__c. Validator already requires these on POST
        // for trucker LOB; this test confirms they actually persist.
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Account a = new Account(
                Name = 'Trucker Test',
                Legacy_AccountId__c = 'acc-trk-1',
                VRNA__First_Name__c = 'Trucker',
                VRNA__Last_Name__c = 'Test',
                VRNA__Email__c = 'trucker@example.com',
                Phone = '5555550100'
            );
            insert a;
            Submission__c envelope = new Submission__c(
                Natural_Key_Hash__c = 'sub-trk-1',
                Status__c = 'processing',
                Policy_Outcomes_JSON__c = '[]',
                Account__c = a.Id
            );
            insert envelope;

            RI_CapPolicyDTO.PolicyDTO policy = buildTruckerPolicy();

            Test.startTest();
            System.enqueueJob(new RI_CapPolicyQueueable(policy, 0, 1, a.Id, envelope.Id, 'sub-trk-1', true));
            Test.stopTest();

            Id policyId = [SELECT Id FROM VRNA__Policy__c WHERE VRNA__Account__c = :a.Id LIMIT 1].Id;

            Driver__c d = [SELECT License_Class__c FROM Driver__c WHERE Policy__c = :policyId LIMIT 1];
            System.assertEquals('A', d.License_Class__c, 'licenseClass wired to Driver__c.License_Class__c');

            Vehicle__c v = [SELECT GVWR__c, Vehicle_Class__c FROM Vehicle__c WHERE Policy__c = :policyId LIMIT 1];
            System.assertEquals(80000, v.GVWR__c, 'gvwr wired to Vehicle__c.GVWR__c');
            System.assertEquals('class_8', v.Vehicle_Class__c, 'vehicleClass wired to Vehicle__c.Vehicle_Class__c');
        }
    }

    @IsTest
    static void additionalInsuredsAndClassificationCodesPersist() {
        // Step 1c wire-up: policies[].additionalInsureds[] -> RI_Additional_Insured__c;
        // policies[].classificationCodes[] -> RI_Classification_Code__c. Both
        // were validator-enforced sub-required when supplied, but the ingest
        // layer was dropping all of it. This confirms they actually persist.
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Account a = new Account(
                Name = 'Co-Insured Test',
                Legacy_AccountId__c = 'acc-ai-1',
                VRNA__First_Name__c = 'Co',
                VRNA__Last_Name__c = 'Insured',
                VRNA__Email__c = 'coinsured@example.com',
                Phone = '5555550200'
            );
            insert a;
            Submission__c envelope = new Submission__c(
                Natural_Key_Hash__c = 'sub-ai-1',
                Status__c = 'processing',
                Policy_Outcomes_JSON__c = '[]',
                Account__c = a.Id
            );
            insert envelope;

            RI_CapPolicyDTO.PolicyDTO policy = buildGlWithAddInsuredAndClassCodes();

            Test.startTest();
            System.enqueueJob(new RI_CapPolicyQueueable(policy, 0, 1, a.Id, envelope.Id, 'sub-ai-1', true));
            Test.stopTest();

            Id policyId = [SELECT Id FROM VRNA__Policy__c WHERE VRNA__Account__c = :a.Id LIMIT 1].Id;

            List<RI_Additional_Insured__c> ais = [
                SELECT Insured_Name__c, Street__c, City__c, State__c, Postal_Code__c
                FROM RI_Additional_Insured__c
                WHERE Policy__c = :policyId
                ORDER BY Insured_Name__c
            ];
            System.assertEquals(2, ais.size(), 'both additional insureds persist');
            System.assertEquals('ACME Holdings LLC', ais[0].Insured_Name__c);
            System.assertEquals('100 Lender Way', ais[0].Street__c, 'address sub-fields persist');
            System.assertEquals('Denver', ais[0].City__c);
            System.assertEquals('CO', ais[0].State__c);
            System.assertEquals('80202', ais[0].Postal_Code__c);
            System.assertEquals('Bank of Example', ais[1].Insured_Name__c, 'name-only entry persists too');
            System.assertEquals(null, ais[1].Street__c, 'no address sub-fields when omitted');

            List<RI_Classification_Code__c> ccs = [
                SELECT Code__c, Description__c, Payroll__c, Rate__c
                FROM RI_Classification_Code__c
                WHERE Policy__c = :policyId
                ORDER BY Code__c
            ];
            System.assertEquals(2, ccs.size(), 'both classification codes persist');
            System.assertEquals('8810', ccs[0].Code__c);
            System.assertEquals('Clerical Office Employees NOC', ccs[0].Description__c);
            System.assertEquals(500000.00, ccs[0].Payroll__c);
            System.assertEquals(0.5500, ccs[0].Rate__c);
            System.assertEquals('9015', ccs[1].Code__c);
            System.assertEquals(1500000.00, ccs[1].Payroll__c);
        }
    }

    private static RI_CapPolicyDTO.PolicyDTO buildGlWithAddInsuredAndClassCodes() {
        RI_CapPolicyDTO.PolicyDTO p = new RI_CapPolicyDTO.PolicyDTO();
        p.lineOfBusiness = 'general_liability';
        p.department = 'commercial';
        p.effectiveDate = '2026-07-01';
        p.expirationDate = '2027-07-01';
        p.riskAddress = RI_CapApi_TestData.buildAddress();

        RI_CapPolicyDTO.AdditionalInsured ai1 = new RI_CapPolicyDTO.AdditionalInsured();
        ai1.name = 'ACME Holdings LLC';
        ai1.address = new RI_CapDTO.Address();
        ai1.address.street = '100 Lender Way';
        ai1.address.city = 'Denver';
        ai1.address.state = 'CO';
        ai1.address.postalCode = '80202';

        RI_CapPolicyDTO.AdditionalInsured ai2 = new RI_CapPolicyDTO.AdditionalInsured();
        ai2.name = 'Bank of Example';
        // Name-only — no address block.

        p.additionalInsureds = new List<RI_CapPolicyDTO.AdditionalInsured>{ ai1, ai2 };

        RI_CapPolicyDTO.ClassificationCode cc1 = new RI_CapPolicyDTO.ClassificationCode();
        cc1.code = '8810';
        cc1.description = 'Clerical Office Employees NOC';
        cc1.payroll = 500000.00;
        cc1.rate = 0.5500;

        RI_CapPolicyDTO.ClassificationCode cc2 = new RI_CapPolicyDTO.ClassificationCode();
        cc2.code = '9015';
        cc2.payroll = 1500000.00;
        // description + rate omitted; only code + payroll are required when block supplied.

        p.classificationCodes = new List<RI_CapPolicyDTO.ClassificationCode>{ cc1, cc2 };

        return p;
    }

    private static RI_CapPolicyDTO.PolicyDTO buildTruckerPolicy() {
        RI_CapPolicyDTO.PolicyDTO p = new RI_CapPolicyDTO.PolicyDTO();
        p.lineOfBusiness = 'trucker';
        p.department = 'trucking';
        p.effectiveDate = '2026-04-15';
        p.expirationDate = '2027-04-15';
        p.riskAddress = RI_CapApi_TestData.buildAddress();

        RI_CapPolicyDTO.Driver d = new RI_CapPolicyDTO.Driver();
        d.firstName = 'Sam';
        d.lastName = 'Hauler';
        d.dateOfBirth = '1980-01-01';
        d.licenseNumber = 'CO-CDL-001';
        d.licenseState = 'CO';
        d.isPrimary = true;
        d.licenseClass = 'A';
        p.drivers = new List<RI_CapPolicyDTO.Driver>{ d };

        RI_CapPolicyDTO.Vehicle v = new RI_CapPolicyDTO.Vehicle();
        v.vin = '1FUJA6CV37LX12345';
        v.year = 2022;
        v.make = 'Freightliner';
        v.model = 'Cascadia';
        v.usage = 'commercial';
        v.ownershipType = 'owned';
        v.primaryDriverRef = 'CO-CDL-001';
        v.gvwr = 80000;
        v.vehicleClass = 'class_8';
        p.vehicles = new List<RI_CapPolicyDTO.Vehicle>{ v };

        return p;
    }

    @IsTest
    static void finalizeEnvelopeInvokesCallbackEnqueueWithRegisteredCallback() {
        // Exercises RI_CapPolicyQueueable.finalizeEnvelope's new call to
        // RI_CallbackService.enqueueForParent when the parent has a callback
        // linked. Previously-uncovered branch: the parent record carries a
        // non-null Callback_Name__c so enqueueForParent finds the row and
        // delegates to the dispatcher (which is a no-op in test context).
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Account a = new Account(
                Name = 'Coverage',
                Legacy_AccountId__c = 'acc-cov',
                VRNA__First_Name__c = 'C',
                VRNA__Last_Name__c = 'O',
                VRNA__Email__c = 'cov@example.com',
                Phone = '5555550999'
            );
            insert a;

            RI_Callback__c cb = new RI_Callback__c(
                Event_Type__c = RI_CallbackEvents.SUBMISSION_CREATED,
                URL__c = 'https://example.com/webhook',
                Status__c = 'pending',
                Attempt_Number__c = 1
            );
            insert cb;
            cb = [SELECT Id, Name FROM RI_Callback__c WHERE Id = :cb.Id];

            Submission__c envelope = new Submission__c(
                Natural_Key_Hash__c = 'sub-cov',
                Status__c = 'processing',
                Policy_Outcomes_JSON__c = '[]',
                Account__c = a.Id,
                Callback_Name__c = cb.Name
            );
            insert envelope;

            RI_CapPolicyDTO.PolicyDTO policy = RI_CapApi_TestData.buildPersonalAutoPolicy('acc-cov');

            Test.startTest();
            System.enqueueJob(new RI_CapPolicyQueueable(policy, 0, 1, a.Id, envelope.Id, 'sub-cov', true));
            Test.stopTest();

            // Queueable + finalize ran. Callback row is still pending —
            // RI_CallbackDispatcher.enqueue is a no-op in test mode (matches
            // legacy behavior).
            Submission__c reloaded = [SELECT Status__c FROM Submission__c WHERE Id = :envelope.Id];
            System.assertNotEquals('processing', reloaded.Status__c, 'finalizeEnvelope should advance status');
            RI_Callback__c reloadedCb = [SELECT Status__c FROM RI_Callback__c WHERE Id = :cb.Id];
            System.assertEquals('pending', reloadedCb.Status__c);
        }
    }

    @IsTest
    static void optionalSchemaV2PolicyFieldsAreExercised() {
        // Coverage-focused test: existing tests build a minimal PolicyDTO and
        // never populate the optional schema-v2 fields (policyNumber, isActive,
        // boundDate, cancellationDate, oldProducer, billing.payMode, flags.*,
        // lookup-key refs). This test populates every optional branch so the
        // mapping code at lines ~151-271 of RI_CapPolicyQueueable executes.
        // Picklist-guarded assignments may not stick if the supplied value
        // isn't an active picklist member — that's fine; we still cover the
        // String.isNotBlank gate and isActivePicklistValue call.
        System.runAs(RI_CapApi_TestData.adminUser()) {
            Account a = new Account(
                Name = 'Optional Fields',
                Legacy_AccountId__c = 'acc-opt-1',
                VRNA__First_Name__c = 'O',
                VRNA__Last_Name__c = 'F',
                VRNA__Email__c = 'opt@example.com',
                Phone = '5555550010'
            );
            insert a;
            Submission__c envelope = new Submission__c(
                Natural_Key_Hash__c = 'sub-opt-1',
                Status__c = 'processing',
                Policy_Outcomes_JSON__c = '[]',
                Account__c = a.Id
            );
            insert envelope;

            RI_CapPolicyDTO.PolicyDTO p = RI_CapApi_TestData.buildPersonalAutoPolicy('acc-opt-1');
            // Optional schema-v2 fields the base builder leaves null.
            p.policyNumber = 'POL-OPT-001';
            p.recordType = 'Prospective_PL_LOB';
            p.isActive = true;
            p.boundDate = '2026-03-15';
            p.cancellationDate = '2026-09-15';
            p.agency = 'Agency-X';
            p.branch = 'Branch-X';
            p.paymentType = 'Credit Card';
            p.policyIssuingState = 'CO';
            p.limitCategory = 'Standard';
            p.oldProducer = 'old-producer-handle';
            p.billing.payMode = 'monthly';
            p.flags = new RI_CapPolicyDTO.Flags();
            p.flags.billedViaBroker = true;
            p.flags.isCCV = false;

            // Lookup-key refs — the resolution SOQL returns empty, but the
            // not-blank guards still execute and add the keys to the lookup
            // sets at lines 252-271.
            p.primaryProducer = new RI_PolicyReadDTO.UserRef();
            p.primaryProducer.username = 'pp@example.com';
            p.customerServiceRep = new RI_PolicyReadDTO.UserRef();
            p.customerServiceRep.username = 'csr@example.com';
            p.accountManager = new RI_PolicyReadDTO.UserRef();
            p.accountManager.username = 'am@example.com';
            p.subProducer = new RI_PolicyReadDTO.AccountRef();
            p.subProducer.accountId = 'sub-acc-1';
            p.billingCompany = new RI_PolicyReadDTO.AccountRef();
            p.billingCompany.accountId = 'bill-co-1';
            p.priorExpiredPolicy = new RI_PolicyReadDTO.PolicyRef();
            p.priorExpiredPolicy.policyId = 'prior-pol-1';
            p.supersededBy = new RI_PolicyReadDTO.PolicyRef();
            p.supersededBy.policyId = 'super-pol-1';
            p.issuingCarrier = new RI_PolicyReadDTO.CarrierRef();
            p.issuingCarrier.code = 'PROG';

            Test.startTest();
            System.enqueueJob(new RI_CapPolicyQueueable(p, 0, 1, a.Id, envelope.Id, 'sub-opt-1', true));
            Test.stopTest();

            // Just confirm the queueable wrote a policy — coverage is the goal.
            List<VRNA__Policy__c> policies = [
                SELECT Id, VRNA__Policy_Number__c
                FROM VRNA__Policy__c
                WHERE VRNA__Account__c = :a.Id
            ];
            System.assertEquals(1, policies.size(), 'policy should be upserted');
            System.assertEquals('POL-OPT-001', policies[0].VRNA__Policy_Number__c);
        }
    }
}
