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

    public static SObject createAssetFromSchedule(VRNA__PL_Schedule__c schedule){
        //Query to get record type name
        VRNA__Pl_Schedule__c sch = new RI_ScheduleSelector()
                                        .getSchedulesForAccount(schedule.Id)
                                        .queryData()[0];
        List<Field_Pairing__mdt> fieldPairings = new List<Field_Pairing__mdt>();
        SObject newAsset;
        if(sch.RecordType.Name == 'PL Driver'){
            //create driver
            fieldPairings.addAll(filterPairingsForSchedule(RI_FieldPairingSelector.getFieldPairingsForAssetType('Driver')));
            newAsset = Schema.getGlobalDescribe().get('Driver__c').newSObject();
        }else if(sch.RecordType.Name == 'Locations'){
            //create location
            fieldPairings.addAll(filterPairingsForSchedule(RI_FieldPairingSelector.getFieldPairingsForAssetType('Property')));
            newAsset = Schema.getGlobalDescribe().get('Property__c').newSObject();
        }
        List<String> fields = new List<String>();
        for(Field_Pairing__mdt pairing : fieldPairings){
            fields.add(pairing.Field_1__c);
        }
        //Have to do a second query to get all the data points from the schedule.
        VRNA__PL_Schedule__c fullSchedule = new RI_ScheduleSelector()
                                                .addFields(fields)
                                                .getSchedulesForAccount(sch.Id)
                                                .queryData()[0];

        for(Field_Pairing__mdt pairing : fieldPairings){
            Object val = fullSchedule.get(pairing.Field_2__c);
            newAsset.put(pairing.Field_1__c, convertValue(val, pairing));
        }
        return newAsset;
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