@SuppressWarnings( 'PMD.MethodNamingConventions' )
@isTest
public class RI_AddAccountAssetController_TEST {
    
    private static final String VEHICLE_ASSET_JSON = '[{"assetId":"a4zD5000001YuVZIA0","assetType":"Vehicle","buttonVariant":"brand","covered":false,"createdDate":"2023-11-16T14:20:08.000Z","data":"{\\"attributes\\":{\\"type\\":\\"Vehicle__c\\",\\"url\\":\\"/services/data/v59.0/sobjects/Vehicle__c/a4zD5000001YuVZIA0\\"},\\"Id\\":\\"a4zD5000001YuVZIA0\\",\\"Make__c\\":\\"CHEVROLET\\",\\"Model__c\\":\\"4500XD\\",\\"Year__c\\":\\"2020\\",\\"Anti_Lock_Brakes__c\\":false,\\"Prior_Damage__c\\":false,\\"Transportation_Network_Company__c\\":false,\\"Daytime_Running_Lights__c\\":false,\\"Parking_Garage__c\\":false,\\"Used_For_Delivery__c\\":false,\\"Annual_Mileage__c\\":13476,\\"Purchase_Date__c\\":\\"2023-11-06\\",\\"Vehicle_Usage_Code__c\\":\\"COMMUTE\\",\\"Vehicle_Telematics__c\\":false,\\"Ride_Share_Indicator__c\\":false,\\"New_Vehicle_Indicator__c\\":false,\\"Unique_Key__c\\":\\"a4zD5000001YuVZIA0\\",\\"One_Way_Distance__c\\":3123,\\"Model_Code__c\\":\\"STRAIGHT TRUCK 2 Rear 5.2L L4 DOHC 16V Diesel  |54DCDW161L1111111\\",\\"Name\\":\\"VATN-2913\\",\\"CreatedDate\\":\\"2023-11-16T14:20:08.000+0000\\",\\"Multi_car_Discount__c\\":false}","iconName":"utility:check","name":"2020, CHEVROLET, 4500XD\\n"}]';
    private static final String PROPERTY_ASSET_JSON = '[{"assetId":"a4rD50000002DRqIAM","assetType":"Property","buttonVariant":"brand","covered":false,"createdDate":"2023-11-17T04:22:48.000Z","data":"{\\"attributes\\":{\\"type\\":\\"Property__c\\",\\"url\\":\\"/services/data/v59.0/sobjects/Property__c/a4rD50000002DRqIAM\\"},\\"Id\\":\\"a4rD50000002DRqIAM\\",\\"Property_Street__c\\":\\"1212 Musgrave Street\\",\\"Property_State__c\\":\\"GA\\",\\"Property_Postal_Code__c\\":\\"30305\\",\\"Property_Country__c\\":\\"USA\\",\\"Property_City__c\\":\\"Atlanta\\",\\"Property_County__c\\":\\"Fulton\\",\\"Latitude_Longitude__c\\":null,\\"Account__c\\":\\"001D500001MicX9IAJ\\",\\"CreatedDate\\":\\"2023-11-17T04:22:48.000+0000\\"}","iconName":"utility:check","name":"1212 Musgrave Street, 30305"}]';

    @isTest
    public static void givenAssetsForAccount_WhengetAssetsMethodCalled_ThenReturnListOfAssetWrappers(){
        
        //ARRANGE: Create Accounts, Policies and Assets
        Account account = RI_TestUtility.createAccount('Account A');
        account.Id = null;
        insert account;
        
        Vehicle__c vehicle1 = RI_TestUtility.createVehicle(account.Id);
        vehicle1.VIN__c = '5J8TB1H58BA002459';
        insert vehicle1;
        
        Vehicle__c vehicle2 = RI_TestUtility.createVehicle(account.Id);
        vehicle2.Model__c = 'ABC';
        insert vehicle2;
        
        Driver__c driver = RI_TestUtility.createDriver(account.Id);
        driver.First_Name__c = 'John';
        driver.Last_Name__c = 'Wick';
        insert driver;
        
        Property__c property = RI_TestUtility.createProperty(account.Id);
        insert property;
        
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
        insert policy;
        
        //ACT: Call method getAssets
        List<RI_AddAccountAssetController.AssetWrapper> assetWrappersList = RI_AddAccountAssetController.getAssets(policy.Id);
        
        //ASSERT: The size of the asset wrappers should be 4
        System.assertEquals(4, assetWrappersList.size(), 'The list of asset should be 4.');
    }
    
    @isTest
    public static void givenVehicleAssetsForAccount_WhenaddAssetsMethodCalled_ThenInsertPLVehiclesObjects(){
        
        //ARRANGE: Create Accounts, Policies and Assets
        Account account = RI_TestUtility.createAccount('Account A');
        account.Id = null;
        insert account;
        
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
        insert policy;
        
        //ACT: Call method addAssets
        RI_AddAccountAssetController.addAssets(policy.Id, VEHICLE_ASSET_JSON);
        
        List<VRNA__PL_Vehicle__c> plVehiclesList = [SELECT VRNA__Policy__c FROM VRNA__PL_Vehicle__c];
        
        //ASSERT: A PL Vehicle record should be inserted and linked to the correct policy record.
        System.assertEquals(1, plVehiclesList.size(), 'The size of the vehicles should be 1');
        System.assertEquals(policy.Id, plVehiclesList[0].VRNA__Policy__c, 'The vehicle should be linked to the correct Policy.');
    }
    
    @isTest
    public static void givenPropertyAssetsForAccount_WhenaddAssetsMethodCalled_ThenInsertPropertyScheduleObjects(){
        
        //ARRANGE: Create Accounts, Policies and Assets
        Account account = RI_TestUtility.createAccount('Account A');
        account.Id = null;
        insert account;
        
        VRNA__Policy__c policy = RI_TestUtility.createPolicy(account.Id, null, false);
        insert policy;
        
        //ACT: Call method addAssets
        RI_AddAccountAssetController.addAssets(policy.Id, PROPERTY_ASSET_JSON);
        
        List<VRNA__PL_Schedule__c> plSchedulesList = [SELECT VRNA__Policy__c FROM VRNA__PL_Schedule__c];
        
        //ASSERT: A PL Schedule record should be inserted and linked to the correct policy record.
        System.assertEquals(1, plSchedulesList.size(), 'The size of the pl schedules should be 1');
        System.assertEquals(policy.Id, plSchedulesList[0].VRNA__Policy__c, 'The schddules should be linked to the correct Policy.');
    }
    
    @isTest
    public static void givenPropertyAssetsForAccount_WhenaddAssetsMethodCalledWithoutPolicyId_ThenDoNotInsertPropertyScheduleObjects(){
        
        //ACT: Call method addAssets
        RI_AddAccountAssetController.addAssets(null, PROPERTY_ASSET_JSON);
        
        List<VRNA__PL_Schedule__c> plSchedulesList = [SELECT VRNA__Policy__c FROM VRNA__PL_Schedule__c];
        
        //ASSERT: No PL Schedule record should be inserted
        System.assertEquals(0, plSchedulesList.size(), 'The size of the pl schedules should be 1');
    }
}