/**
 * @description Controller class for managing account assets in Lightning components.
 * Provides functionality to retrieve and add various types of assets (properties, vehicles, drivers)
 * to policies. Handles asset data transformation and schedule creation.
 * 
 * @author            : Scott Huller
 * @group             : Asset Management
 * @last modified on  : 06-08-2025
 * @last modified by  : Arijeet
**/
@SuppressWarnings( 'PMD.NcssMethodCount,PMD.NcssConstructorCount, PMD.CognitiveComplexity, PMD.ExcessivePublicCount' )
public with sharing class RI_AddAccountAssetController {
    
    /**
     * @description Retrieves all assets (properties, vehicles, drivers) associated with an account
     * @param policyId The ID of the policy to get assets for
     * @return List<AssetWrapper> List of wrapped asset objects
     * @throws AuraHandledException If there's an error retrieving the assets
     */
    @AuraEnabled
    public static List<AssetWrapper> getAssets(String policyId){
        try {
            VRNA__Policy__c policy = RI_PolicySelector.getPolicyById(policyId)[0];
            //Gather all asset types
            List<SObject> allAssets = new List<SObject>();
            allAssets.addAll(RI_PropertySelector.getPropertiesForAccount(policy.VRNA__Account__c));
            allAssets.addAll(RI_VehicleSelector.getVehiclesForAccount(null, policy.VRNA__Account__c));
            allAssets.addAll(RI_DriverSelector.getDriversForAccount(null, policy.VRNA__Account__c));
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

    /**
     * @description Adds selected assets to a policy by creating corresponding schedule records
     * @param policyId The ID of the policy to add assets to
     * @param assetsJson JSON string containing the list of assets to add
     */
    @AuraEnabled
    public static void addAssets(String policyId, String assetsJson){
        List<AssetWrapper> assetsToAdd = (List<AssetWrapper>)JSON.deserialize(assetsJson, List<AssetWrapper>.class);
        try {
            List<SObject> schedules = new List<SObject>();
            for(AssetWrapper wrapper : assetsToAdd){
                SObject sched = wrapper.convertToSchedule();
                sched.put('VRNA__Policy__c', policyId);
                schedules.add(sched);
            }
            if(!schedules.isEmpty()){
                insert schedules;
            }
        } catch (Exception e) {
            Logger.error(e.getMessage(), e);
            Logger.saveLog();
        }
    }

    /**
     * @description Wrapper class for asset objects (Property, Vehicle, Driver)
     * Provides a unified interface for handling different asset types
     */
    public class AssetWrapper{
        /** @description The unique identifier of the asset */
        @AuraEnabled public Id assetId { get; set; }
        
        /** @description The display name of the asset */
        @AuraEnabled public String name { get; set; }
        
        /** @description The creation date of the asset */
        @AuraEnabled public DateTime createdDate { get; set; }
        
        /** @description Whether the asset is covered by a policy */
        @AuraEnabled public Boolean covered { get; set; }
        
        /** @description The type of asset (Property, Vehicle, or Driver) */
        @AuraEnabled public String assetType { get; set; }
        
        /** @description The Lightning icon name to display */
        @AuraEnabled public String iconName { get; set; }
        
        /** @description The variant of the button to display */
        @AuraEnabled public String buttonVariant { get; set; }
        
        /** @description Serialized asset data for later use */
        @AuraEnabled public String data { get; set; }

        /**
         * @description Constructor for AssetWrapper
         * @param sobj The SObject to wrap (Property__c, Vehicle__c, or Driver__c)
         */
        public AssetWrapper(SObject sobj){
            this.data = JSON.serialize(sobj);
            this.iconName = 'utility:add';
            this.buttonVariant = 'border';
            this.createdDate = (DateTime)sobj.get('CreatedDate');
            this.assetId = (Id)sobj.get('Id');
            this.covered = false;
            if(sobj instanceof Property__c){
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

        /**
         * @description Converts the wrapped asset to a schedule record
         * @return SObject The created schedule record
         */
        public SObject convertToSchedule(){
            SObject sobj = (SObject)JSON.deserialize(this.data, SObject.class);
            if(this.assetType == 'Vehicle'){
                return RI_VehicleHelper.createVehicleFromObjectWithType(this.assetType, sobj);
            }
            return RI_ScheduleHelper.createScheduleFromObjectWithType(this.assetType, sobj);
        }
    }
}