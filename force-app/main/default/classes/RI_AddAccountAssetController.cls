@SuppressWarnings('PMD.NcssMethodCount,PMD.NcssConstructorCount, PMD.CognitiveComplexity, PMD.ExcessivePublicCount')
public with sharing class RI_AddAccountAssetController {
    @AuraEnabled
    public static List<AssetWrapper> getAssets(String policyId) {
        try {
            VRNA__Policy__c policy = RI_PolicySelector.getPolicyById(policyId)[0];
            //Gather all asset types
            List<SObject> allAssets = new List<SObject>();
            allAssets.addAll(RI_PropertySelector.getPropertiesForAccount(policy.VRNA__Account__c));
            allAssets.addAll(RI_VehicleSelector.getVehiclesForAccount(null, policy.VRNA__Account__c));
            allAssets.addAll(RI_DriverSelector.getDriversForAccount(null, policy.VRNA__Account__c));
            //One big loop for all the assets
            List<AssetWrapper> responseWrappers = new List<AssetWrapper>();
            for (SObject singleAsset : allAssets) {
                responseWrappers.add(new AssetWrapper(singleAsset));
            }
            return responseWrappers;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    @AuraEnabled
    public static void addAssets(String policyId, String assetsJson) {
        List<AssetWrapper> assetsToAdd = (List<AssetWrapper>) JSON.deserialize(assetsJson, List<AssetWrapper>.class);
        try {
            List<SObject> schedules = new List<SObject>();
            for (AssetWrapper wrapper : assetsToAdd) {
                SObject sched = wrapper.convertToSchedule();
                sched.put('VRNA__Policy__c', policyId);
                schedules.add(sched);
            }
            if (!schedules.isEmpty()) {
                insert schedules;
            }
        } catch (DmlException e) {
            Logger.error(e.getMessage(), e);
            Logger.saveLog();
            String userMessage = RI_ExceptionUtils.extractUserFriendlyMessage(e);
            RI_ExceptionUtils.throwAuraHandledException(userMessage);
        } catch (Exception e) {
            Logger.error(e.getMessage(), e);
            Logger.saveLog();
            RI_ExceptionUtils.throwAuraHandledException(e.getMessage());
        }
    }

    public class AssetWrapper {
        @AuraEnabled
        public Id assetId { get; set; }
        @AuraEnabled
        public String name { get; set; }
        @AuraEnabled
        public DateTime createdDate { get; set; }
        @AuraEnabled
        public Boolean covered { get; set; }
        @AuraEnabled
        public String assetType { get; set; }
        @AuraEnabled
        public String iconName { get; set; }
        @AuraEnabled
        public String buttonVariant { get; set; }
        @AuraEnabled
        public String data { get; set; } //Store the data now, save us a query later.

        public AssetWrapper(SObject sobj) {
            this.data = JSON.serialize(sobj);
            this.iconName = 'utility:add';
            this.buttonVariant = 'border';
            this.createdDate = (DateTime) sobj.get('CreatedDate');
            this.assetId = (Id) sobj.get('Id');
            this.covered = false;
            if (sobj instanceof Property__c) {
                Property__c propObj = (Property__c) sobj;
                this.name = propObj.Property_Street__c + ', ' + propObj.Property_Postal_Code__c;
                this.assetType = 'Property';
            } else if (sobj instanceof Driver__c) {
                Driver__c driverObj = (Driver__c) sobj;
                this.name = driverObj.Name;
                if (String.isNotBlank(driverObj.First_Name__c) && String.isNotBlank(driverObj.Last_Name__c)) {
                    this.name = driverObj.Last_Name__c + ', ' + driverObj.First_Name__c;
                }
                this.assetType = 'Driver';
            } else if (sobj instanceof Vehicle__c) {
                Vehicle__c vehObj = (Vehicle__c) sobj;
                this.name = vehObj.Name;
                if (String.isNotBlank(vehObj.VIN__c)) {
                    this.name = vehObj.VIN__c;
                } else if (String.isNotBlank(vehObj.Model__c)) {
                    this.name = vehObj.Year__c + ', ' + vehObj.Make__c + ', ' + vehObj.Model__c + '\n';
                }
                this.assetType = 'Vehicle';
            }
        }

        public SObject convertToSchedule() {
            SObject sobj = (SObject) JSON.deserialize(this.data, SObject.class);
            if (this.assetType == 'Vehicle') {
                return RI_VehicleHelper.createVehicleFromObjectWithType(this.assetType, sobj);
            }
            return RI_ScheduleHelper.createScheduleFromObjectWithType(this.assetType, sobj);
        }
    }
}
