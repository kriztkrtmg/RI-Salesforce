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

    public static Vehicle__c createAssetFromVehicle(VRNA__PL_Vehicle__c vehicle){
        List<Field_Pairing__mdt> fieldPairings = filterPairingsForVehicle(RI_FieldPairingSelector.getFieldPairingsForAssetType('Vehicle'));
        List<String> fields = new List<String>();
        for(Field_Pairing__mdt pairing : fieldPairings){
            fields.add(pairing.Field_1__c);
        }
        VRNA__PL_Vehicle__c fullVehicle = RI_VehicleSelector
                                            .addFields(fields)
                                            .getVehicleForId(vehicle.Id)[0];
        Vehicle__c newAsset = new Vehicle__c();
        for(Field_Pairing__mdt pairing : fieldPairings){
            Object val = fullVehicle.get(pairing.Field_2__c);
            newAsset.put(pairing.Field_1__c, convertValue(val, pairing));
        }
        return newAsset;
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
            return Integer.valueOf((String)val);
        }else if(pairing.Format__c == 'Date'){
            return Date.valueOf((String)val);
        }else if(pairing.Format__c == 'Date_Time'){
            return DateTime.valueOf((String)val);
        }else if(pairing.Format__c == 'Boolean'){
            return Boolean.valueOf((String)val);
        }
        return val;
    }
}