/**
 * @description Test class for RI_FieldPairingSelector.
 *              Covers getFieldPairingsForAssetType which delegates to
 *              RI_TestUtility.mockFieldPairingData when running in test context.
 * @author      Senior Salesforce Engineer
 **/
@isTest
private class RI_FieldPairingSelector_TEST {
    @isTest
    static void testGetFieldPairingsForVehicleAssetType() {
        Test.startTest();
        List<Field_Pairing__mdt> result = RI_FieldPairingSelector.getFieldPairingsForAssetType('Vehicle');
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
    }

    @isTest
    static void testGetFieldPairingsForDriverAssetType() {
        Test.startTest();
        List<Field_Pairing__mdt> result = RI_FieldPairingSelector.getFieldPairingsForAssetType('Driver');
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null for Driver object type');
    }

    @isTest
    static void testGetFieldPairingsForPropertyAssetType() {
        Test.startTest();
        List<Field_Pairing__mdt> result = RI_FieldPairingSelector.getFieldPairingsForAssetType('Property');
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null for Property object type');
    }

    @isTest
    static void testGetFieldPairingsForUnknownAssetType() {
        Test.startTest();
        List<Field_Pairing__mdt> result = RI_FieldPairingSelector.getFieldPairingsForAssetType('Unknown');
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null even for unknown object type');
    }

    @isTest
    static void testGetFieldPairingsForNullAssetType() {
        Test.startTest();
        List<Field_Pairing__mdt> result = RI_FieldPairingSelector.getFieldPairingsForAssetType(null);
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null for null object type');
    }
}
