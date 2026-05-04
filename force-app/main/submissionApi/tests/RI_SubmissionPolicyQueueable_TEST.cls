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
            Quote_Request__c envelope = new Quote_Request__c(
                Submission_Id__c = 'sub-pq-1',
                Ingest_Status__c = 'processing',
                Ingest_Result_JSON__c = '[]',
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
                WHERE Legacy_PolicyId__c = :policy.legacyPolicyId
            ];
            System.assertEquals(1, policies.size(), 'policy should be upserted');
            System.assertEquals(a.Id, policies[0].VRNA__Account__c);
            System.assertEquals('sub-pq-1', policies[0].Submission_Id__c);

            Id policyId = policies[0].Id;
            System.assertEquals(1, [SELECT COUNT() FROM Driver__c WHERE Policy__c = :policyId]);
            System.assertEquals(1, [SELECT COUNT() FROM Vehicle__c WHERE Policy__c = :policyId]);
            System.assertEquals(1, [SELECT COUNT() FROM RI_Coverage__c WHERE Policy__c = :policyId]);

            Quote_Request__c finalEnv = [
                SELECT Ingest_Status__c, Ingest_Result_JSON__c
                FROM Quote_Request__c
                WHERE Id = :envelope.Id
            ];
            System.assertEquals('completed', finalEnv.Ingest_Status__c);
            System.assert(finalEnv.Ingest_Result_JSON__c.contains('"status":"ok"'), finalEnv.Ingest_Result_JSON__c);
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
            Quote_Request__c envelope = new Quote_Request__c(
                Submission_Id__c = 'sub-pq-2',
                Ingest_Status__c = 'processing',
                Ingest_Result_JSON__c = '[]',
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
            Quote_Request__c env = new Quote_Request__c(
                Submission_Id__c = 'sub-ho',
                Ingest_Status__c = 'processing',
                Ingest_Result_JSON__c = '[]',
                Account__c = a.Id
            );
            insert env;

            RI_SubmissionPolicyDTO.PolicyDTO p = RI_SubmissionApi_TestData.buildPersonalAutoPolicy('acc-ho');
            p.legacyPolicyId = 'pol-ho-1';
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
            Quote_Request__c env = new Quote_Request__c(
                Submission_Id__c = 'sub-bp',
                Ingest_Status__c = 'processing',
                Ingest_Result_JSON__c = '[]',
                Account__c = a.Id
            );
            insert env;

            RI_SubmissionPolicyDTO.PolicyDTO p = RI_SubmissionApi_TestData.buildPersonalAutoPolicy('acc-bp');
            p.legacyPolicyId = 'pol-bp-1';
            p.lineOfBusiness = 'bop';
            p.drivers = null;
            p.vehicles = null;
            p.locations = new List<RI_SubmissionPolicyDTO.Location>();
            RI_SubmissionPolicyDTO.Location loc = new RI_SubmissionPolicyDTO.Location();
            loc.legacyLocationId = 'loc-bp-1';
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
            Quote_Request__c env = new Quote_Request__c(
                Submission_Id__c = 'sub-lf',
                Ingest_Status__c = 'processing',
                Ingest_Result_JSON__c = '[]',
                Account__c = a.Id
            );
            insert env;

            RI_SubmissionPolicyDTO.PolicyDTO p = RI_SubmissionApi_TestData.buildPersonalAutoPolicy('acc-lf');
            p.legacyPolicyId = 'pol-lf-1';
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
            Quote_Request__c env = new Quote_Request__c(
                Submission_Id__c = 'sub-ff',
                Ingest_Status__c = 'processing',
                Ingest_Result_JSON__c = '[]',
                Account__c = a.Id
            );
            insert env;

            Test.startTest();
            System.enqueueJob(new RI_SubmissionPolicyQueueable(null, 0, 1, a.Id, env.Id, 'sub-ff', true));
            Test.stopTest();

            env = [SELECT Ingest_Status__c, Ingest_Result_JSON__c FROM Quote_Request__c WHERE Id = :env.Id];
            System.assertEquals('failed', env.Ingest_Status__c);
            System.assert(env.Ingest_Result_JSON__c.contains('"status":"failed"'), env.Ingest_Result_JSON__c);
        }
    }
}
