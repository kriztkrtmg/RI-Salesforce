public without sharing class RI_ScheduleHelper {
    static final String PL_SCHEDULE_TYPE = 'PL_Schedule';
    static final String PL_VEHICLE_TYPE = 'PL_Vehicle';
    
    public static VRNA__PL_Schedule__c createScheduleFromObjectWithType(String assetType, SObject sobj){
        List<Field_Pairing__mdt> fieldPairings = filterPairingsForSchedule(RI_FieldPairingSelector.getFieldPairingsForAssetType(assetType));
        VRNA__PL_Schedule__c newSchedule = new VRNA__PL_Schedule__c();
        for(Field_Pairing__mdt pairing : fieldPairings){
            Object val = sobj.get(pairing.Field_1__c);
            newSchedule.put(pairing.Field_2__c, convertValue(val, pairing));
        }
        return newSchedule;
    }

    //TODO: move to vehicle helper
    public static VRNA__PL_Vehicle__c createVehicleFromObjectWithType(String assetType, SObject sobj){
        List<Field_Pairing__mdt> fieldPairings = filterPairingsForSchedule(RI_FieldPairingSelector.getFieldPairingsForAssetType(assetType));
        VRNA__PL_Vehicle__c newVehicle = new VRNA__PL_Vehicle__c();
        for(Field_Pairing__mdt pairing : fieldPairings){
            Object val = sobj.get(pairing.Field_1__c);
            newVehicle.put(pairing.Field_2__c, convertValue(val, pairing));
        }
        return newVehicle;
    }

    public static List<Field_Pairing__mdt> filterPairingsForSchedule(List<Field_Pairing__mdt> pairings){
        for(Integer i = pairings.size() - 1; i >= 0; i--){
            Field_Pairing__mdt p = pairings[i];
            if(p.Object_2__c != PL_SCHEDULE_TYPE){
                pairings.remove(i);
            }
        }
        return pairings;
    }

    //TODO: Move to vehicle helper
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
            return Integer.valueOf((String) val);
        }else if(pairing.Format__c == 'Date'){
            return Date.valueOf((String) val);
        }else if(pairing.Format__c == 'Date_Time'){
            return DateTime.valueOf((String) val);
        }else if(pairing.Format__c == 'Boolean'){
            return Boolean.valueOf((String) val);
        }
        return val;
    }
}