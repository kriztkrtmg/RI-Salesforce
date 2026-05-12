@IsTest
private class RI_SubmissionPolicyQueueable_TEST {
    @TestSetup
    static void setup() {
        RI_SubmissionApi_TestData.adminUser();
    }

    @IsTest
    static void upsertsPolicyAndChildren() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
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
                Submission_External_Id__c = 'sub-pq-1',
                Ingest_Status__c = 'processing',
                Policy_Outcomes_JSON__c = '[]',
                Account__c = a.Id
            );
            insert envelope;

            RI_SubmissionPolicyDTO.PolicyDTO policy = RI_SubmissionApi_TestData.buildPersonalAutoPolicy('acc-pq-1');

            Test.startTest();
            System.enqueueJob(new RI_SubmissionPolicyQueueable(policy, 0, 1, a.Id, envelope.Id, 'sub-pq-1', true));
            Test.stopTest();

            List<VRNA__Policy__c> policies = [
                SELECT Id, Legacy_PolicyId__c, VRNA__Account__c, Submission_Id__c, VRNA__Policy_Type__c
                FROM VRNA__Policy__c
                WHERE Legacy_PolicyId__c = :policy.policyId
            ];
            System.assertEquals(1, policies.size(), 'policy should be upserted');
            System.assertEquals(a.Id, policies[0].VRNA__Account__c);
            System.assertEquals('sub-pq-1', policies[0].Submission_Id__c);

            Id policyId = policies[0].Id;
            System.assertEquals(1, [SELECT COUNT() FROM Driver__c WHERE Policy__c = :policyId]);
            System.assertEquals(1, [SELECT COUNT() FROM Vehicle__c WHERE Policy__c = :policyId]);
            System.assertEquals(1, [SELECT COUNT() FROM RI_Coverage__c WHERE Policy__c = :policyId]);

            Submission__c finalEnv = [
                SELECT Ingest_Status__c, Policy_Outcomes_JSON__c
                FROM Submission__c
                WHERE Id = :envelope.Id
            ];
            System.assertEquals('completed', finalEnv.Ingest_Status__c);
            System.assert(finalEnv.Policy_Outcomes_JSON__c.contains('"status":"ok"'), finalEnv.Policy_Outcomes_JSON__c);
        }
    }

    @IsTest
    static void vehicleMapsToDriverByLicense() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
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
                Submission_External_Id__c = 'sub-pq-2',
                Ingest_Status__c = 'processing',
                Policy_Outcomes_JSON__c = '[]',
                Account__c = a.Id
            );
            insert envelope;

            RI_SubmissionPolicyDTO.PolicyDTO policy = RI_SubmissionApi_TestData.buildPersonalAutoPolicy('acc-pq-2');

            Test.startTest();
            System.enqueueJob(new RI_SubmissionPolicyQueueable(policy, 0, 1, a.Id, envelope.Id, 'sub-pq-2', true));
            Test.stopTest();

            List<Vehicle__c> vs = [SELECT Primary_Driver__c FROM Vehicle__c WHERE Legacy_VehicleId__c = 'veh-1'];
            System.assertEquals(1, vs.size());
            System.assertNotEquals(null, vs[0].Primary_Driver__c, 'Primary driver should resolve from licenseNumber');
        }
    }

    @IsTest
    static void homeownersPolicyWithPropertyAndMortgagee() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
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
                Submission_External_Id__c = 'sub-ho',
                Ingest_Status__c = 'processing',
                Policy_Outcomes_JSON__c = '[]',
                Account__c = a.Id
            );
            insert env;

            RI_SubmissionPolicyDTO.PolicyDTO p = RI_SubmissionApi_TestData.buildPersonalAutoPolicy('acc-ho');
            p.policyId = 'pol-ho-1';
            p.lineOfBusiness = 'homeowners';
            p.drivers = null;
            p.vehicles = null;
            p.property = new RI_SubmissionPolicyDTO.Property();
            p.property.dwellingType = 'single_family';
            p.property.yearBuilt = 1998;
            p.property.squareFeet = 2200;
            p.property.address = RI_SubmissionApi_TestData.buildAddress();
            p.property.valuation = new RI_SubmissionPolicyDTO.PropertyValuation();
            p.property.valuation.replacementCost = 385000;
            p.mortgagee = new RI_SubmissionPolicyDTO.Mortgagee();
            p.mortgagee.name = 'Wells Fargo';

            Test.startTest();
            System.enqueueJob(new RI_SubmissionPolicyQueueable(p, 0, 1, a.Id, env.Id, 'sub-ho', true));
            Test.stopTest();

            System.assertEquals(1, [SELECT COUNT() FROM VRNA__Policy__c WHERE Legacy_PolicyId__c = 'pol-ho-1']);
            System.assertEquals(1, [SELECT COUNT() FROM Property__c WHERE Mortgagee_Full_Name__c = 'Wells Fargo']);
        }
    }

    @IsTest
    static void bopPolicyWithLocations() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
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
                Submission_External_Id__c = 'sub-bp',
                Ingest_Status__c = 'processing',
                Policy_Outcomes_JSON__c = '[]',
                Account__c = a.Id
            );
            insert env;

            RI_SubmissionPolicyDTO.PolicyDTO p = RI_SubmissionApi_TestData.buildPersonalAutoPolicy('acc-bp');
            p.policyId = 'pol-bp-1';
            p.lineOfBusiness = 'bop';
            p.drivers = null;
            p.vehicles = null;
            p.locations = new List<RI_SubmissionPolicyDTO.Location>();
            RI_SubmissionPolicyDTO.Location loc = new RI_SubmissionPolicyDTO.Location();
            loc.locationId = 'loc-bp-1';
            loc.isPrimary = true;
            loc.address = RI_SubmissionApi_TestData.buildAddress();
            loc.buildingOwnership = 'owned';
            loc.yearBuilt = 2005;
            loc.squareFeet = 5000;
            loc.buildingLimit = 1500000;
            p.locations.add(loc);

            Test.startTest();
            System.enqueueJob(new RI_SubmissionPolicyQueueable(p, 0, 1, a.Id, env.Id, 'sub-bp', true));
            Test.stopTest();

            System.assertEquals(1, [SELECT COUNT() FROM RI_Location__c WHERE Legacy_LocationId__c = 'loc-bp-1']);
        }
    }

    @IsTest
    static void lifePolicyStagesDetailsJson() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
            Account a = new Account(
                Name = 'L',
                Legacy_AccountId__c = 'acc-lf',
                VRNA__First_Name__c = 'L',
                VRNA__Last_Name__c = 'F',
                VRNA__Email__c = 'lf@example.com',
                Phone = '5550008888'
            );
            insert a;
            Submission__c env = new Submission__c(
                Submission_External_Id__c = 'sub-lf',
                Ingest_Status__c = 'processing',
                Policy_Outcomes_JSON__c = '[]',
                Account__c = a.Id
            );
            insert env;

            RI_SubmissionPolicyDTO.PolicyDTO p = RI_SubmissionApi_TestData.buildPersonalAutoPolicy('acc-lf');
            p.policyId = 'pol-lf-1';
            p.lineOfBusiness = 'life';
            p.drivers = null;
            p.vehicles = null;
            p.lifeInsured = new RI_SubmissionPolicyDTO.LifeInsured();
            p.lifeInsured.firstName = 'James';
            p.lifeInsured.lastName = 'R';
            p.beneficiaries = new List<RI_SubmissionPolicyDTO.Beneficiary>();
            RI_SubmissionPolicyDTO.Beneficiary b = new RI_SubmissionPolicyDTO.Beneficiary();
            b.firstName = 'Sarah';
            b.lastName = 'R';
            b.relationship = 'spouse';
            b.percentage = 100;
            b.type = 'primary';
            p.beneficiaries.add(b);

            Test.startTest();
            System.enqueueJob(new RI_SubmissionPolicyQueueable(p, 0, 1, a.Id, env.Id, 'sub-lf', true));
            Test.stopTest();

            VRNA__Policy__c policy = [
                SELECT Policy_Details_JSON__c
                FROM VRNA__Policy__c
                WHERE Legacy_PolicyId__c = 'pol-lf-1'
                LIMIT 1
            ];
            System.assert(policy.Policy_Details_JSON__c.contains('lifeInsured'), policy.Policy_Details_JSON__c);
            System.assert(policy.Policy_Details_JSON__c.contains('beneficiaries'), policy.Policy_Details_JSON__c);
        }
    }

    @IsTest
    static void policyFailureMarksEnvelopeFailed() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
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
                Submission_External_Id__c = 'sub-ff',
                Ingest_Status__c = 'processing',
                Policy_Outcomes_JSON__c = '[]',
                Account__c = a.Id
            );
            insert env;

            Test.startTest();
            System.enqueueJob(new RI_SubmissionPolicyQueueable(null, 0, 1, a.Id, env.Id, 'sub-ff', true));
            Test.stopTest();

            env = [SELECT Ingest_Status__c, Policy_Outcomes_JSON__c FROM Submission__c WHERE Id = :env.Id];
            System.assertEquals('failed', env.Ingest_Status__c);
            System.assert(env.Policy_Outcomes_JSON__c.contains('"status":"failed"'), env.Policy_Outcomes_JSON__c);
        }
    }

    // ==== Phase 2: property sub-objects map to Property__c columns ====

    @IsTest
    static void propertySubObjectsWriteToColumns() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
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
                Submission_External_Id__c = 'sub-psub',
                Ingest_Status__c = 'processing',
                Policy_Outcomes_JSON__c = '[]',
                Account__c = a.Id
            );
            insert env;

            RI_SubmissionPolicyDTO.PolicyDTO p = RI_SubmissionApi_TestData.buildPersonalAutoPolicy('acc-psub');
            p.policyId = 'pol-psub';
            p.lineOfBusiness = 'homeowners';
            p.drivers = null;
            p.vehicles = null;
            p.property = new RI_SubmissionPolicyDTO.Property();
            p.property.address = RI_SubmissionApi_TestData.buildAddress();
            p.property.dwellingType = 'single_family';
            p.property.yearBuilt = 1998;
            p.property.squareFeet = 2200;
            p.property.valuation = new RI_SubmissionPolicyDTO.PropertyValuation();
            p.property.valuation.replacementCost = 385000;

            // Phase 2 sub-objects
            p.property.basement = new RI_SubmissionPolicyDTO.PropertyBasement();
            p.property.basement.present = true;
            p.property.fireProtection = new RI_SubmissionPolicyDTO.PropertyFireProtection();
            p.property.fireProtection.distanceToHydrantFt = 500;
            p.property.fireProtection.distanceToStationMiles = 2.5;
            p.property.exposures = new RI_SubmissionPolicyDTO.PropertyExposures();
            p.property.exposures.businessOnPremises = true;

            Test.startTest();
            System.enqueueJob(new RI_SubmissionPolicyQueueable(p, 0, 1, a.Id, env.Id, 'sub-psub', true));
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
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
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
                Submission_External_Id__c = 'sub-lif',
                Ingest_Status__c = 'processing',
                Policy_Outcomes_JSON__c = '[]',
                Account__c = a.Id
            );
            insert env;

            RI_SubmissionPolicyDTO.PolicyDTO p = RI_SubmissionApi_TestData.buildPersonalAutoPolicy('acc-lif');
            p.policyId = 'pol-lif';
            p.lineOfBusiness = 'life';
            p.drivers = null;
            p.vehicles = null;

            RI_SubmissionPolicyDTO.Beneficiary b1 = new RI_SubmissionPolicyDTO.Beneficiary();
            b1.beneficiaryId = 'ben-1';
            b1.firstName = 'Sarah';
            b1.lastName = 'Richardson';
            b1.relationship = 'spouse';
            b1.percentage = 100;
            b1.type = 'primary';
            b1.dateOfBirth = '1987-03-22';
            p.beneficiaries = new List<RI_SubmissionPolicyDTO.Beneficiary>{ b1 };

            Test.startTest();
            System.enqueueJob(new RI_SubmissionPolicyQueueable(p, 0, 1, a.Id, env.Id, 'sub-lif', true));
            Test.stopTest();

            List<RI_Beneficiary__c> benefs = [
                SELECT
                    Legacy_BeneficiaryId__c,
                    First_Name__c,
                    Last_Name__c,
                    Relationship__c,
                    Percentage__c,
                    Type__c,
                    Policy__c
                FROM RI_Beneficiary__c
                WHERE Policy__r.Legacy_PolicyId__c = 'pol-lif'
            ];
            System.assertEquals(1, benefs.size(), 'expected one beneficiary record');
            System.assertEquals('ben-1', benefs[0].Legacy_BeneficiaryId__c);
            System.assertEquals('Sarah', benefs[0].First_Name__c);
            System.assertEquals(100, benefs[0].Percentage__c);
        }
    }

    // ==== Phase 2: Per_Disablement_Limit__c on RI_Coverage__c ====

    @IsTest
    static void coveragePerDisablementLimitIsWritten() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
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
                Submission_External_Id__c = 'sub-pdl',
                Ingest_Status__c = 'processing',
                Policy_Outcomes_JSON__c = '[]',
                Account__c = a.Id
            );
            insert env;

            RI_SubmissionPolicyDTO.PolicyDTO p = RI_SubmissionApi_TestData.buildPersonalAutoPolicy('acc-pdl');
            p.policyId = 'pol-pdl';
            RI_SubmissionPolicyDTO.Coverage cov = new RI_SubmissionPolicyDTO.Coverage();
            cov.coverageId = 'cov-roadside';
            cov.type = 'roadside_assistance';
            cov.perDisablementLimit = 100;
            cov.dailyLimit = 50;
            cov.maxDays = 30;
            cov.appliesTo = 'all_vehicles';
            p.coverages.add(cov);

            Test.startTest();
            System.enqueueJob(new RI_SubmissionPolicyQueueable(p, 0, 1, a.Id, env.Id, 'sub-pdl', true));
            Test.stopTest();

            List<RI_Coverage__c> covs = [
                SELECT Per_Disablement_Limit__c, Coverage_Type__c
                FROM RI_Coverage__c
                WHERE Legacy_CoverageId__c = 'cov-roadside'
            ];
            System.assertEquals(1, covs.size());
            System.assertEquals(100, covs[0].Per_Disablement_Limit__c);
            System.assertEquals('roadside_assistance', covs[0].Coverage_Type__c);
        }
    }

    // ==== CAP: policies are reached via Account, not via a Policy.Submission__c lookup ====

    @IsTest
    static void policyIsLinkedToParentAccountAndCarriesSubmissionIdGrouper() {
        System.runAs(RI_SubmissionApi_TestData.adminUser()) {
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
                Submission_External_Id__c = 'sub-lk',
                Ingest_Status__c = 'processing',
                Policy_Outcomes_JSON__c = '[]',
                Account__c = a.Id
            );
            insert env;

            RI_SubmissionPolicyDTO.PolicyDTO p = RI_SubmissionApi_TestData.buildPersonalAutoPolicy('acc-lk');
            p.policyId = 'pol-lk';

            Test.startTest();
            System.enqueueJob(new RI_SubmissionPolicyQueueable(p, 0, 1, a.Id, env.Id, 'sub-lk', true));
            Test.stopTest();

            List<VRNA__Policy__c> policies = [
                SELECT VRNA__Account__c, Submission_Id__c
                FROM VRNA__Policy__c
                WHERE Legacy_PolicyId__c = 'pol-lk'
            ];
            System.assertEquals(1, policies.size());
            System.assertEquals(a.Id, policies[0].VRNA__Account__c, 'policy should link to the account');
            System.assertEquals(
                'sub-lk',
                policies[0].Submission_Id__c,
                'denormalized text grouper should still be populated'
            );
        }
    }
}
