/**
 * @description Mirrors policy asset records (Driver__c, Vehicle__c, Property__c)
 *              into the underwriting schedule tables (VRNA__PL_Schedule__c for
 *              drivers + locations, VRNA__PL_Vehicle__c for vehicles).
 *
 *              Each schedule record carries the `PL_*_Assets__c` back-pointer
 *              to its source asset so the BeforeInsert trigger does not create
 *              a duplicate asset.
 *
 *              All methods are idempotent: assets already mirrored to a
 *              schedule (identified by the back-pointer) are skipped. Safe to
 *              call multiple times for the same policy — used by the submission
 *              ingest queueable, POST /api/v2/policies, and PATCH drivers/vehicles.
 */
@SuppressWarnings('PMD.ApexCRUDViolation, PMD.CognitiveComplexity, PMD.CyclomaticComplexity')
public without sharing class RI_PolicyScheduleService {
    /**
     * @description Mirrors every Driver__c attached to the policy into
     *              VRNA__PL_Schedule__c. Skips drivers already mirrored.
     */
    public static void mirrorDrivers(Id policyId) {
        if (policyId == null) {
            return;
        }
        try {
            List<Driver__c> drivers = [
                SELECT
                    Id,
                    Driver_License__c,
                    First_Name__c,
                    Middle_Name__c,
                    Last_Name__c,
                    Date_of_Birth__c,
                    Date_First_Licensed__c,
                    State__c,
                    Occupation__c
                FROM Driver__c
                WHERE Policy__c = :policyId
            ];
            if (drivers.isEmpty()) {
                return;
            }
            Set<Id> mirrored = new Set<Id>();
            for (VRNA__PL_Schedule__c s : [
                SELECT PL_Driver_Assets__c
                FROM VRNA__PL_Schedule__c
                WHERE VRNA__Policy__c = :policyId AND PL_Driver_Assets__c != NULL
            ]) {
                mirrored.add(s.PL_Driver_Assets__c);
            }
            List<VRNA__PL_Schedule__c> toInsert = new List<VRNA__PL_Schedule__c>();
            for (Driver__c d : drivers) {
                if (mirrored.contains(d.Id)) {
                    continue;
                }
                try {
                    VRNA__PL_Schedule__c sched = RI_ScheduleHelper.createScheduleFromObjectWithType('Driver', d);
                    sched.VRNA__Policy__c = policyId;
                    sched.PL_Driver_Assets__c = d.Id;
                    toInsert.add(sched);
                } catch (Exception e) {
                    Logger.warn('Skipping driver schedule for ' + d.Driver_License__c + ': ' + e.getMessage());
                }
            }
            if (!toInsert.isEmpty()) {
                Database.insert(toInsert, false);
            }
        } catch (Exception e) {
            Logger.error('mirrorDrivers failed for policy ' + policyId + ': ' + e.getMessage());
        }
    }

    /**
     * @description Mirrors every Vehicle__c attached to the policy into
     *              VRNA__PL_Vehicle__c. Skips vehicles already mirrored.
     */
    public static void mirrorVehicles(Id policyId) {
        if (policyId == null) {
            return;
        }
        try {
            List<Vehicle__c> vehicles = [
                SELECT Id, VIN__c, Year__c, Make__c, Model__c, Annual_Mileage__c, Vehicle_Usage_Code__c
                FROM Vehicle__c
                WHERE Policy__c = :policyId
            ];
            if (vehicles.isEmpty()) {
                return;
            }
            Set<Id> mirrored = new Set<Id>();
            for (VRNA__PL_Vehicle__c v : [
                SELECT PL_Vehicle_Assets__c
                FROM VRNA__PL_Vehicle__c
                WHERE VRNA__Policy__c = :policyId AND PL_Vehicle_Assets__c != NULL
            ]) {
                mirrored.add(v.PL_Vehicle_Assets__c);
            }
            List<VRNA__PL_Vehicle__c> toInsert = new List<VRNA__PL_Vehicle__c>();
            for (Vehicle__c v : vehicles) {
                if (mirrored.contains(v.Id)) {
                    continue;
                }
                try {
                    VRNA__PL_Vehicle__c plVeh = buildPlVehicle(v, policyId);
                    if (plVeh != null) {
                        toInsert.add(plVeh);
                    }
                } catch (Exception e) {
                    Logger.warn('Skipping vehicle schedule for ' + v.VIN__c + ': ' + e.getMessage());
                }
            }
            if (!toInsert.isEmpty()) {
                Database.insert(toInsert, false);
            }
        } catch (Exception e) {
            Logger.error('mirrorVehicles failed for policy ' + policyId + ': ' + e.getMessage());
        }
    }

    /**
     * @description Mirrors a Property__c into VRNA__PL_Schedule__c (Locations
     *              record type). Skips when a schedule for this property
     *              already exists.
     */
    public static void mirrorProperty(Id policyId, Id propertyId) {
        if (policyId == null || propertyId == null) {
            return;
        }
        try {
            List<VRNA__PL_Schedule__c> existing = [
                SELECT Id
                FROM VRNA__PL_Schedule__c
                WHERE VRNA__Policy__c = :policyId AND PL_Property_Assets__c = :propertyId
                LIMIT 1
            ];
            if (!existing.isEmpty()) {
                return;
            }
            List<Property__c> rows = [
                SELECT
                    Id,
                    Year_Built__c,
                    Square_Footage__c,
                    Property_Street__c,
                    Property_City__c,
                    Property_State__c,
                    Property_Postal_Code__c
                FROM Property__c
                WHERE Id = :propertyId
                LIMIT 1
            ];
            if (rows.isEmpty()) {
                return;
            }
            VRNA__PL_Schedule__c sched = RI_ScheduleHelper.createScheduleFromObjectWithType('Property', rows[0]);
            sched.VRNA__Policy__c = policyId;
            sched.PL_Property_Assets__c = rows[0].Id;
            Database.insert(sched, false);
        } catch (Exception e) {
            Logger.warn('Skipping property schedule for policy ' + policyId + ': ' + e.getMessage());
        }
    }

    /**
     * @description Convenience method: mirrors drivers, vehicles, and property
     *              for a policy in one call. Each block is independently
     *              idempotent so re-calls are safe.
     */
    public static void mirrorAll(Id policyId, Id propertyId) {
        mirrorDrivers(policyId);
        mirrorVehicles(policyId);
        mirrorProperty(policyId, propertyId);
    }

    private static VRNA__PL_Vehicle__c buildPlVehicle(Vehicle__c sfVehicle, Id policyId) {
        VRNA__PL_Vehicle__c plVeh = new VRNA__PL_Vehicle__c();
        plVeh.PL_Vehicle_Assets__c = sfVehicle.Id;
        List<Field_Pairing__mdt> pairings = RI_ScheduleHelper.filterPairings(
            RI_FieldPairingSelector.getFieldPairingsForAssetType('Vehicle'),
            'PL_Vehicle'
        );
        for (Field_Pairing__mdt p : pairings) {
            Object val = sfVehicle.get(p.Field_1__c);
            if (val == null) {
                continue;
            }
            try {
                plVeh.put(p.Field_2__c, RI_ScheduleHelper.convertValue(val, p));
            } catch (Exception e) {
                // skip unmappable
            }
        }
        try {
            plVeh.put('VRNA__Policy__c', policyId);
        } catch (Exception ignored) {
            // Some managed-package versions don't expose VRNA__Policy__c on
            // VRNA__PL_Vehicle__c; the Vehicle__c.Policy__c back-pointer is
            // the authoritative link in that case.
        }
        return plVeh;
    }
}
