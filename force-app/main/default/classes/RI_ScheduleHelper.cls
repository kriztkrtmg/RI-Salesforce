public without sharing class RI_ScheduleHelper {
    static final String PL_SCHEDULE_TYPE = 'PL_Schedule';

    private static final Id DRIVER_RECORDTYPE_ID = Schema.SObjectType.VRNA__PL_Schedule__c.getRecordTypeInfosByName().get('PL Drivers').getRecordTypeId();
    private static final Id LOCATION_RECORDTYPE_ID = Schema.SObjectType.VRNA__PL_Schedule__c.getRecordTypeInfosByName().get('Locations').getRecordTypeId();

    private static final Map<String, Id> SCHEDULE_RECORDTYPE_MAP = new Map<String, Id>{
        'Driver' =>  DRIVER_RECORDTYPE_ID,
        'Property' => LOCATION_RECORDTYPE_ID
    };
        
    public static VRNA__PL_Schedule__c createScheduleFromObjectWithType(String assetType, SObject sobj){
        List<Field_Pairing__mdt> fieldPairings = filterPairingsForSchedule(RI_FieldPairingSelector.getFieldPairingsForAssetType(assetType));
        VRNA__PL_Schedule__c newSchedule = new VRNA__PL_Schedule__c();
        for(Field_Pairing__mdt pairing : fieldPairings){
            Object val = sobj.get(pairing.Field_1__c);
            if(val != null){
                newSchedule.put(pairing.Field_2__c, convertValue(val, pairing));
            }
        }
        newSchedule.put('RecordTypeId', SCHEDULE_RECORDTYPE_MAP.get(assetType));
        return newSchedule;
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

    public static Object convertValue(Object val, Field_Pairing__mdt pairing){
        try{
            if(val != null){
            	if(pairing.Format__c == 'Number'){
                	return Integer.valueOf((String) val);
            	} else if(pairing.Format__c == 'Date'){
                	return Date.valueOf((String) val);
            	} else if(pairing.Format__c == 'Date_Time'){
                	return DateTime.valueOf((String) val);
            	} else if(pairing.Format__c == 'Boolean'){
                	return Boolean.valueOf((String) val);
            	}
        	}
        } catch(TypeException ex){
            Logger.error(ex.getMessage(), ex);
            Logger.saveLog();
        }
        return val;
    }
    
     /**
     * Filters field pairings for the Schedule object type.
     * @param pairings The list of field pairings to be filtered.
     * @return A filtered list of field pairings for the schedule type.
     */
    public static List<Field_Pairing__mdt> filterPairings(List<Field_Pairing__mdt> pairings, String type) {
        System.debug('Filtering schedule field pairings...');
        List<Field_Pairing__mdt> result = new List<Field_Pairing__mdt>();
        if (pairings != null) {
            for (Field_Pairing__mdt p : pairings) {
                if (p.Object_2__c == type) {
                    result.add(p);
                }
            }
        }
        System.debug('Filtered schedule pairings: ' + result);
        return result;
    }
}