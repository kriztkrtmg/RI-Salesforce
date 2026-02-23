/**
 * @description Test class for RI_AssetRelatedListController.
 *              Validates asset retrieval, null handling, and edge cases.
 * @author Ranjan Koirala
 */
@SuppressWarnings('PMD.ApexUnitTestClassShouldHaveRunAs')
@IsTest
private class RI_AssetRelatedListController_TEST {
    /**
     * @description Clear mocked data in selectors to use real database queries
     */
    private static void clearMockedData() {
        RI_PropertySelector.mockedData = null;
        RI_VehicleSelector.mockedData = null;
        RI_DriverSelector.mockedData = null;
    }

    /**
     * @description Given a policy with assets, when getAssetsForPolicy is called, then return all asset types
     */
    @IsTest
    static void givenPolicyWithAssetsWhenGetAssetsForPolicyThenReturnAllAssetTypes() {
        // ARRANGE
        clearMockedData();

        Account account = RI_TestUtility.createAccount('Asset Test Account ' + System.currentTimeMillis());
        account.Id = null;
        insert account;

        Vehicle__c vehicle = RI_TestUtility.createVehicle(account.Id);
        vehicle.VIN__c = '1HGBH41JXMN109186';
        insert vehicle;

        Driver__c driver = RI_TestUtility.createDriver(account.Id);
        driver.First_Name__c = 'Jane';
        driver.Last_Name__c = 'Doe';
        driver.Gender__c = 'FEMALE';
        insert driver;

        Property__c property = RI_TestUtility.createProperty(account.Id);
        property.Purchase_Amount__c = 250000;
        property.Property_Street__c = '123 Main St';
        property.Property_City__c = 'Atlanta';
        property.Property_Postal_Code__c = '30301';
        insert property;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
        insert policy;

        // ACT
        RI_AssetRelatedListController.AssetRelatedListResult result = RI_AssetRelatedListController.getAssetsForPolicy(
            policy.Id
        );

        // ASSERT
        System.assertNotEquals(null, result, 'Result should not be null.');
        System.assertEquals(account.Id, result.accountId, 'AccountId should match the policy account.');
        System.assertEquals(
            3,
            result.assets.size(),
            'Should return one of each asset type (property, vehicle, driver).'
        );

        // Verify asset types present and field mappings
        Set<String> types = new Set<String>();
        for (RI_AssetRelatedListController.AssetDisplayDTO dto : result.assets) {
            types.add(dto.assetType);

            if (dto.assetType == 'Property') {
                System.assertEquals(property.Id, dto.assetId, 'Property assetId should match.');
                System.assertNotEquals(null, dto.name, 'Property should have a name.');
                System.assertEquals('standard:home', dto.iconName, 'Property should have home icon.');
                System.assertEquals('123 Main St', dto.detail1, 'detail1 should map to Property Street.');
                System.assertEquals('Atlanta', dto.detail2, 'detail2 should map to Property City.');
                System.assertEquals('30301', dto.detail3, 'detail3 should map to Property Postal Code.');
                System.assert(
                    dto.detail4 != null && dto.detail4.contains('250000'),
                    'detail4 should contain Purchase Amount.'
                );
                System.assertNotEquals(null, dto.createdDate, 'Property should have createdDate.');
            } else if (dto.assetType == 'Vehicle') {
                System.assertEquals(vehicle.Id, dto.assetId, 'Vehicle assetId should match.');
                System.assertNotEquals(null, dto.name, 'Vehicle should have a name.');
                System.assertEquals('standard:vehicle', dto.iconName, 'Vehicle should have vehicle icon.');
                System.assertEquals('1HGBH41JXMN109186', dto.detail1, 'detail1 should map to VIN.');
                System.assertNotEquals(null, dto.createdDate, 'Vehicle should have createdDate.');
            } else if (dto.assetType == 'Driver') {
                System.assertEquals(driver.Id, dto.assetId, 'Driver assetId should match.');
                System.assertNotEquals(null, dto.name, 'Driver should have a name.');
                System.assertEquals('standard:people', dto.iconName, 'Driver should have people icon.');
                System.assertEquals('Jane', dto.detail1, 'detail1 should map to First Name.');
                System.assertEquals('Doe', dto.detail2, 'detail2 should map to Last Name.');
                System.assertEquals('FEMALE', dto.detail4, 'detail4 should map to Gender.');
                System.assertNotEquals(null, dto.createdDate, 'Driver should have createdDate.');
            }
        }
        System.assert(types.contains('Property'), 'Should contain a Property asset.');
        System.assert(types.contains('Vehicle'), 'Should contain a Vehicle asset.');
        System.assert(types.contains('Driver'), 'Should contain a Driver asset.');
    }

    /**
     * @description Given a policy with no assets, when getAssetsForPolicy is called, then return empty list
     */
    @IsTest
    static void givenPolicyWithNoAssetsWhenGetAssetsForPolicyThenReturnEmptyList() {
        // ARRANGE
        clearMockedData();

        Account account = RI_TestUtility.createAccount('EmptyAsset' + System.currentTimeMillis());
        account.Id = null;
        insert account;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
        insert policy;

        // ACT
        RI_AssetRelatedListController.AssetRelatedListResult result = RI_AssetRelatedListController.getAssetsForPolicy(
            policy.Id
        );

        // ASSERT
        System.assertNotEquals(null, result, 'Result should not be null even with no assets.');
        System.assertEquals(account.Id, result.accountId, 'AccountId should still be returned.');
        System.assertEquals(0, result.assets.size(), 'Assets list should be empty.');
    }

    /**
     * @description Given a null policy id, when getAssetsForPolicy is called, then throw exception
     */
    @IsTest
    static void givenNullPolicyIdWhenGetAssetsForPolicyThenThrowException() {
        // ACT & ASSERT
        Boolean exceptionThrown = false;
        try {
            RI_AssetRelatedListController.getAssetsForPolicy(null);
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }
        System.assert(exceptionThrown, 'An AuraHandledException should be thrown for null policyId.');
    }

    /**
     * @description Given an invalid policy id, when getAssetsForPolicy is called, then throw exception
     */
    @IsTest
    static void givenInvalidPolicyIdWhenGetAssetsForPolicyThenThrowException() {
        // ARRANGE - create a fake policy Id that doesn't exist
        Id fakePolicyId = VRNA__Policy__c.SObjectType.getDescribe().getKeyPrefix() + '000000000001AAA';

        // ACT & ASSERT
        Boolean exceptionThrown = false;
        try {
            RI_AssetRelatedListController.getAssetsForPolicy(fakePolicyId);
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }
        System.assert(exceptionThrown, 'An AuraHandledException should be thrown for invalid policyId.');
    }

    /**
     * @description Given multiple vehicles, when getAssetsForPolicy is called, then return all vehicles
     */
    @IsTest
    static void givenMultipleVehiclesWhenGetAssetsForPolicyThenReturnAllVehicles() {
        // ARRANGE
        clearMockedData();

        Account account = RI_TestUtility.createAccount('MultiVeh' + System.currentTimeMillis());
        account.Id = null;
        insert account;

        Vehicle__c vehicle1 = RI_TestUtility.createVehicle(account.Id);
        vehicle1.VIN__c = '5J8TB1H58BA002459';
        insert vehicle1;

        Vehicle__c vehicle2 = RI_TestUtility.createVehicle(account.Id);
        vehicle2.VIN__c = '5J8TB1H58BA002460';
        vehicle2.Model__c = 'Civic';
        insert vehicle2;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
        insert policy;

        // ACT
        RI_AssetRelatedListController.AssetRelatedListResult result = RI_AssetRelatedListController.getAssetsForPolicy(
            policy.Id
        );

        // ASSERT
        Integer vehicleCount = 0;
        Set<Id> vehicleIds = new Set<Id>();
        for (RI_AssetRelatedListController.AssetDisplayDTO dto : result.assets) {
            if (dto.assetType == 'Vehicle') {
                vehicleCount++;
                vehicleIds.add(dto.assetId);
            }
        }
        System.assertEquals(2, vehicleCount, 'Should return both vehicles.');
        System.assert(vehicleIds.contains(vehicle1.Id), 'Should contain first vehicle.');
        System.assert(vehicleIds.contains(vehicle2.Id), 'Should contain second vehicle.');
    }

    /**
     * @description Given property without purchase amount, when getAssetsForPolicy is called, then detail4 is null
     */
    @IsTest
    static void givenPropertyWithoutPurchaseAmountWhenGetAssetsForPolicyThenDetail4IsNull() {
        // ARRANGE
        clearMockedData();

        Account account = RI_TestUtility.createAccount('PropNoAmt' + System.currentTimeMillis());
        account.Id = null;
        insert account;

        Property__c property = RI_TestUtility.createProperty(account.Id);
        // Don't set Purchase_Amount__c to test the null branch
        insert property;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
        insert policy;

        // ACT
        RI_AssetRelatedListController.AssetRelatedListResult result = RI_AssetRelatedListController.getAssetsForPolicy(
            policy.Id
        );

        // ASSERT
        Boolean found = false;
        for (RI_AssetRelatedListController.AssetDisplayDTO dto : result.assets) {
            if (dto.assetType == 'Property' && dto.assetId == property.Id) {
                System.assertEquals(null, dto.detail4, 'detail4 should be null when Purchase_Amount__c is not set.');
                found = true;
            }
        }
        System.assert(found, 'Property asset should be present in results.');
    }

    /**
     * @description Given driver with date of birth, when getAssetsForPolicy is called, then detail3 maps correctly
     */
    @IsTest
    static void givenDriverWithDOBWhenGetAssetsForPolicyThenDetail3MapsCorrectly() {
        // ARRANGE
        clearMockedData();

        Account account = RI_TestUtility.createAccount('DrvDOB' + System.currentTimeMillis());
        account.Id = null;
        insert account;

        Driver__c driver = RI_TestUtility.createDriver(account.Id);
        driver.First_Name__c = 'John';
        driver.Last_Name__c = 'Smith';
        driver.Date_of_Birth__c = Date.newInstance(1990, 5, 15);
        insert driver;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
        insert policy;

        // ACT
        RI_AssetRelatedListController.AssetRelatedListResult result = RI_AssetRelatedListController.getAssetsForPolicy(
            policy.Id
        );

        // ASSERT
        Boolean found = false;
        for (RI_AssetRelatedListController.AssetDisplayDTO dto : result.assets) {
            if (dto.assetType == 'Driver' && dto.assetId == driver.Id) {
                System.assertEquals('John', dto.detail1, 'detail1 should map to First Name.');
                System.assertEquals('Smith', dto.detail2, 'detail2 should map to Last Name.');
                // Date.valueOf() returns 'YYYY-MM-DD' format
                System.assert(
                    dto.detail3 != null && dto.detail3.contains('1990-05-15'),
                    'detail3 should contain Date of Birth.'
                );
                found = true;
            }
        }
        System.assert(found, 'Driver asset should be present in results.');
    }

    /**
     * @description Given vehicle with all fields, when getAssetsForPolicy is called, then all details map correctly
     */
    @IsTest
    static void givenVehicleWithAllFieldsWhenGetAssetsForPolicyThenAllDetailsMapCorrectly() {
        // ARRANGE
        clearMockedData();

        Account account = RI_TestUtility.createAccount('VehDet' + System.currentTimeMillis());
        account.Id = null;
        insert account;

        Vehicle__c vehicle = RI_TestUtility.createVehicle(account.Id);
        vehicle.VIN__c = 'WVWZZZ3CZWE123456';
        vehicle.Year__c = '2023';
        vehicle.Make__c = 'Volkswagen';
        vehicle.Model__c = 'Golf';
        insert vehicle;

        VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
        insert policy;

        // ACT
        RI_AssetRelatedListController.AssetRelatedListResult result = RI_AssetRelatedListController.getAssetsForPolicy(
            policy.Id
        );

        // ASSERT
        Boolean found = false;
        for (RI_AssetRelatedListController.AssetDisplayDTO dto : result.assets) {
            if (dto.assetType == 'Vehicle' && dto.assetId == vehicle.Id) {
                System.assertEquals('WVWZZZ3CZWE123456', dto.detail1, 'detail1 should map to VIN.');
                System.assertEquals('2023', dto.detail2, 'detail2 should map to Year.');
                System.assertEquals('Volkswagen', dto.detail3, 'detail3 should map to Make.');
                System.assertEquals('Golf', dto.detail4, 'detail4 should map to Model.');
                found = true;
            }
        }
        System.assert(found, 'Vehicle asset should be present in results.');
    }

    /**
     * @description Test to cover DTO updatedDate property
     */
    @IsTest
    static void givenAssetDisplayDTOWhenSetUpdatedDateThenGetUpdatedDate() {
        // ARRANGE & ACT
        RI_AssetRelatedListController.AssetDisplayDTO dto = new RI_AssetRelatedListController.AssetDisplayDTO();
        DateTime testDate = DateTime.now();
        dto.updatedDate = testDate;

        // ASSERT
        System.assertEquals(testDate, dto.updatedDate, 'updatedDate should be set and retrieved correctly.');
    }

    /**
     * @description Given a policy with null account, when getAssetsForPolicy is called, then throw exception
     */
    @IsTest
    static void givenPolicyWithNullAccountWhenGetAssetsForPolicyThenThrowException() {
        // ARRANGE - Create a policy record directly without account (bypassing normal process)
        VRNA__Policy__c policy = new VRNA__Policy__c();
        // Set required fields but leave VRNA__Account__c as null
        insert policy;

        // Clear any account that might have been set by triggers
        policy.VRNA__Account__c = null;
        update policy;

        // ACT & ASSERT
        Boolean exceptionThrown = false;
        try {
            RI_AssetRelatedListController.getAssetsForPolicy(policy.Id);
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }
        System.assert(exceptionThrown, 'An AuraHandledException should be thrown for policy without account.');
    }
}
