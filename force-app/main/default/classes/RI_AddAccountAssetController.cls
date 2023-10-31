public with sharing class RI_AddAccountAssetController {
   

    @AuraEnabled
    public static List<AssetWrapper> getAssets(String accountId){
        try {
            //Gather all asset types
            List<SObject> allAssets = new List<SObject>();
            allAssets.addAll(RI_AssetSelector.getAssetsForAccountId(accountId));
            allAssets.addAll(RI_PropertySelector.getPropertiesForAccount(accountId));
            allAssets.addAll(RI_VehicleSelector.getVehiclesForAccount(null, accountId));
            allAssets.addAll(RI_DriverSelector.getDriversForAccount(null, accountId));
            List<VRNA__PL_Schedule__c> existingSchedules = RI_ScheduleSelector.getSchedulesForAccount(accountId);
            //One big loop for all the assets
            List<AssetWrapper> responseWrappers = new List<AssetWrapper>();
            for(SObject singleAsset : allAssets){
                responseWrappers.add(new AssetWrapper(singleAsset));
            }
            return responseWrappers;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    @AuraEnabled
    public static void addAssetsAsSchedule(String assetsJson){
        List<AssetWrapper> assetsToAdd = (List<AssetWrapper>)JSON.deserialize(assetsJson, List<AssetWrapper>.class);
        try {
            List<VRNA__PL_Schedule__c> schedules = new List<VRNA__PL_Schedule__c>();
            // for(AssetWrapper wrapper : assetsToAdd){
            //     schedules.add(wrapper.convertToSchedule());
            // }
            if(!schedules.isEmpty()){
                insert schedules;
            }
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }


    class AssetWrapper{
        @AuraEnabled public Id assetId { get; set; }
        @AuraEnabled public String name { get; set; }
        @AuraEnabled public DateTime createdDate { get; set; }
        @AuraEnabled public Boolean covered { get; set; }
        @AuraEnabled public String assetType { get; set; }
        @AuraEnabled public String iconName { get; set; }
        @AuraEnabled public String buttonVariant { get; set; }
        @AuraEnabled public String data { get; set; } //Store the data now, save us a query later.

        public AssetWrapper(SObject sobj){
            this.data = JSON.serialize(sobj);
            this.iconName = 'utility:add';
            this.buttonVariant = 'border';
            this.createdDate = (DateTime)sobj.get('CreatedDate');
            this.assetId = (Id)sobj.get('Id');
            this.covered = false;
            if(sobj instanceof Asset){
                Asset assetObj = (Asset)sobj;
                this.name = assetObj.Name;
                this.assetType = 'Asset';
            }else if(sobj instanceof Property__c){
                Property__c propObj = (Property__c)sobj;
                this.name = propObj.Property_Street__c + ', ' + propObj.Property_Postal_Code__c;
                this.assetType = 'Property';
            }else if(sobj instanceof Driver__c){
                Driver__c driverObj = (Driver__c)sobj;
                this.name = driverObj.Name;
                if(String.isNotBlank(driverObj.First_Name__c) && String.isNotBlank(driverObj.Last_Name__c)){
                    this.name = driverObj.Last_Name__c +', '+ driverObj.First_Name__c;
                }
                this.assetType = 'Driver';
            }else if(sobj instanceof Vehicle__c){
                Vehicle__c vehObj = (Vehicle__c)sobj;
                this.name = vehObj.Name;
                if(String.isNotBlank(vehObj.VIN__c)){
                    this.name = vehObj.VIN__c;
                }else if(String.isNotBlank(vehObj.Model__c)){
                    this.name = vehObj.Year__c + ', ' + vehObj.Make__c + ', ' + vehObj.Model__c +'\n';
                }
                this.assetType = 'Vehicle';
            }
        }

        // public VRNA__PL_Schedule__c convertToSchedule(){
        //     SObject sobj = (SObject)JSON.deserialize(this.data, SObject.class);
        //     return RI_ScheduleHelper.createScheduleFromObjectWithType(this.assetType, sobj);
        // }
    }
}