@SuppressWarnings( 'PMD.CognitiveComplexity' )
public without sharing class RI_VehicleHelper {
    
    static final String PL_VEHICLE_TYPE = 'PL_Vehicle';

    public static VRNA__PL_Vehicle__c createVehicleFromObjectWithType(String assetType, SObject sobj){
        List<Field_Pairing__mdt> fieldPairings = filterPairingsForVehicle(RI_FieldPairingSelector.getFieldPairingsForAssetType(assetType));
        VRNA__PL_Vehicle__c newVehicle = new VRNA__PL_Vehicle__c();
        for(Field_Pairing__mdt pairing : fieldPairings){
            Object val = sobj.get(pairing.Field_1__c);
            if(val != null){
                newVehicle.put(pairing.Field_2__c, convertValue(val, pairing));
            }
        }
        return newVehicle;
    }

    public static void createAssetsForVehicles(VRNA__PL_Vehicle__c[] vehicles){
        //Filter the vehicles that already have drivers. 
        for(Integer i = vehicles.size() -1; i >= 0; i--){
            if(vehicles[i].PL_Vehicle_Assets__c != null){
                vehicles.remove(i);
            }
        }
        Map<Id, VRNA__PL_Vehicle__c> vehicleMap = new Map<Id, VRNA__PL_Vehicle__c>(vehicles);
        List<Field_Pairing__mdt> fieldPairings = filterPairingsForVehicle(RI_FieldPairingSelector.getFieldPairingsForAssetType('Vehicle'));
        List<String> fields = new List<String>();
        for(Field_Pairing__mdt pairing : fieldPairings){
            fields.add(pairing.Field_2__c);
        }
        VRNA__PL_Vehicle__c[] allVehicles = RI_PLVehicleSelector.getVehiclesByIds(fields, vehicleMap.keySet());
        List<Vehicle__c> newAssets = new List<Vehicle__c>();
        if(!fieldPairings.isEmpty()){
            for(VRNA__PL_Vehicle__c curVehicle : allVehicles){
                Vehicle__c newAsset = new Vehicle__c();
                for(Field_Pairing__mdt pairing : fieldPairings){
                    Object val = curVehicle.get(pairing.Field_2__c);
                    if(val != null){
                        newAsset.put(pairing.Field_1__c, convertValue(val, pairing));
                    }
                }
                newAsset.put('Account__c', curVehicle.VRNA__Policy__r.VRNA__Account__c);
                newAssets.add(newAsset);
            }
        }
        if(!newAssets.isEmpty()){
            try {
                insert newAssets;
            } catch (Exception e) {
                Logger.error(e.getMessage(), e);
                Logger.saveLog();
            }
        }
    }

    public static List<Field_Pairing__mdt> filterPairingsForVehicle(List<Field_Pairing__mdt> pairings){
        for(Integer i = pairings.size() - 1; i >= 0; i--){
            Field_Pairing__mdt p = pairings[i];
            if(p.Object_2__c != PL_VEHICLE_TYPE){
                pairings.remove(i);
            }
        }
        return pairings;
    }

    static Object convertValue(Object val, Field_Pairing__mdt pairing){
        if(pairing.Format__c == 'Number'){
            return Integer.valueOf(val);
        }else if(pairing.Format__c == 'Date'){
            return Date.valueOf(val);
        }else if(pairing.Format__c == 'Date_Time'){
            return DateTime.valueOf(val);
        }else if(pairing.Format__c == 'Boolean'){
            return Boolean.valueOf(val);
        }
        return val;
    }
}