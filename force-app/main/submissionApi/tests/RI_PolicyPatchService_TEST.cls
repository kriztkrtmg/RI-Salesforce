@IsTest
private class RI_PolicyPatchService_TEST {
    @TestSetup
    static void setup() {
        User admin = RI_CapApi_TestData.adminUser();
        System.runAs(admin) {
            Account a = new Account(
                Name = 'PP Test',
                Legacy_AccountId__c = 'acc-pp',
                VRNA__First_Name__c = 'PP',
                VRNA__Last_Name__c = 'User',
                VRNA__Email__c = 'pp@example.com',
                Phone = '5550002222'
            );
            insert a;
            VRNA__Policy__c p = new VRNA__Policy__c(
                Legacy_PolicyId__c = 'pol-pp-1',
                VRNA__Account__c = a.Id,
                VRNA__Status__c = 'Submission to Underwriters',
                VRNA__Effective_Date__c = Date.newInstance(2026, 1, 1),
                VRNA__Expiration_Date__c = Date.newInstance(2027, 1, 1)
            );
            insert p;
        }
    }

    @IsTest
    static void patchPolicyStatusAndNumber() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            RI_PolicyPatchDTO dto = new RI_PolicyPatchDTO();
            dto.policyNumber = 'POL-NEW-001';
            dto.status = 'Submission to Underwriters';
            Test.startTest();
            VRNA__Policy__c result = RI_PolicyPatchService.patch('pol-pp-1', dto);
            Test.stopTest();
            VRNA__Policy__c reloaded = [
                SELECT VRNA__Policy_Number__c, VRNA__Status__c
                FROM VRNA__Policy__c
                WHERE Id = :result.Id
            ];
            System.assertEquals('POL-NEW-001', reloaded.VRNA__Policy_Number__c);
        }
    }

    @IsTest
    static void patchCoveragesReplacesExistingSet() {
        // PATCH semantics: re-PATCHing the same coverage list keeps the
        // count at 1 (atomic delete-then-insert replace). Legacy_CoverageId__c
        // was retired; idempotency is now expressed via "policy owns its
        // coverage set" rather than per-row external id matching.
        System.runAs(RI_CapApi_TestData.adminUser()) {
            VRNA__Policy__c policy = [SELECT Id FROM VRNA__Policy__c WHERE Legacy_PolicyId__c = 'pol-pp-1' LIMIT 1];
            RI_PolicyPatchDTO.CoverageCollection dto = new RI_PolicyPatchDTO.CoverageCollection();
            dto.coverages = new List<RI_CapPolicyDTO.Coverage>();
            RI_CapPolicyDTO.Coverage c = new RI_CapPolicyDTO.Coverage();
            c.type = 'bodily_injury_liability';
            c.perOccurrenceLimit = 300000;
            dto.coverages.add(c);
            Test.startTest();
            List<RI_Coverage__c> saved = RI_PolicyPatchService.patchCoverages('pol-pp-1', dto);
            Test.stopTest();
            System.assertEquals(1, saved.size());
            System.assertEquals(1, [SELECT COUNT() FROM RI_Coverage__c WHERE Policy__c = :policy.Id]);

            RI_PolicyPatchService.patchCoverages('pol-pp-1', dto);
            System.assertEquals(
                1,
                [SELECT COUNT() FROM RI_Coverage__c WHERE Policy__c = :policy.Id],
                're-PATCH should replace the existing set, not duplicate'
            );
        }
    }

    @IsTest
    static void patchDriversUpsertsByLegacyId() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            RI_PolicyPatchDTO.DriverCollection dto = new RI_PolicyPatchDTO.DriverCollection();
            dto.drivers = new List<RI_CapPolicyDTO.Driver>();
            RI_CapPolicyDTO.Driver d = new RI_CapPolicyDTO.Driver();
            d.driverId = 'drv-pp-1';
            d.firstName = 'Jane';
            d.lastName = 'Driver';
            d.licenseNumber = 'CO-X';
            d.licenseState = 'CO';
            d.isPrimary = true;
            d.relationship = 'insured';
            dto.drivers.add(d);
            Test.startTest();
            RI_PolicyPatchService.patchDrivers('pol-pp-1', dto);
            Test.stopTest();
            System.assertEquals(1, [SELECT COUNT() FROM Driver__c WHERE Legacy_DriverId__c = 'drv-pp-1']);
        }
    }

    @IsTest
    static void patchVehiclesUpsertsByLegacyId() {
        System.runAs(RI_CapApi_TestData.adminUser()) {
            RI_PolicyPatchDTO.VehicleCollection dto = new RI_PolicyPatchDTO.VehicleCollection();
            dto.vehicles = new List<RI_CapPolicyDTO.Vehicle>();
            RI_CapPolicyDTO.Vehicle v = new RI_CapPolicyDTO.Vehicle();
            v.vehicleId = 'veh-pp-1';
            v.vin = '1HGCV1F34LA000001';
            v.year = 2024;
            v.make = 'Honda';
            v.model = 'Accord';
            v.usage = 'pleasure';
            v.ownershipType = 'owned';
            dto.vehicles.add(v);
            Test.startTest();
            RI_PolicyPatchService.patchVehicles('pol-pp-1', dto);
            Test.stopTest();
            System.assertEquals(1, [SELECT COUNT() FROM Vehicle__c WHERE Legacy_VehicleId__c = 'veh-pp-1']);
        }
    }

    @IsTest
    static void unknownPolicyThrowsConflict() {
        RI_PolicyPatchDTO dto = new RI_PolicyPatchDTO();
        dto.status = 'bound';
        try {
            RI_PolicyPatchService.patch('no-such-policy', dto);
            System.assert(false, 'expected RI_ConflictException');
        } catch (RI_ConflictException e) {
            System.assert(e.getMessage().contains('No Policy matches'), e.getMessage());
        }
    }
}
