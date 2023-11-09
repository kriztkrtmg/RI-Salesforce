@SuppressWarnings('PMD.CognitiveComplexity')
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

    public static void createAssetsForSchedules(VRNA__PL_Schedule__c[] schedules){
        Map<Id, VRNA__PL_Schedule__c> scheduleMap = new Map<Id, VRNA__PL_Schedule__c>(schedules);
        Map<String, Field_Pairing__mdt[]> fieldPairingsByType = new Map<String, Field_Pairing__mdt[]>();
        //Gather all the fields for query
        fieldPairingsByType.put(
            'Driver', 
            filterPairingsForSchedule(RI_FieldPairingSelector.getFieldPairingsForAssetType('Driver'))
        );
        fieldPairingsByType.put(
            'Property',
            filterPairingsForSchedule(RI_FieldPairingSelector.getFieldPairingsForAssetType('Property'))
        );
        List<String> scheduleFields = new List<String>();
        for(Field_Pairing__mdt[] pairings : fieldPairingsByType.values()){
            for(Field_Pairing__mdt pair : pairings){
                scheduleFields.add(pair.Field_2__c);
            }
        }
        //Get all data points from schedules
        List<VRNA__PL_Schedule__c> allSchedules = new RI_ScheduleSelector()
                                                        .addFields(scheduleFields)
                                                        .getSchedulesByIds(scheduleMap.keySet())
                                                        .queryData();
        List<SObject> newAssets = new List<SObject>();
        for(VRNA__PL_Schedule__c currentSchedule : allSchedules){
            List<Field_Pairing__mdt> thisObjectsFieldPairings = new List<Field_Pairing__mdt>();
            SObject newAsset;
            if(currentSchedule.RecordType.Name == 'PL Drivers'){
                //create driver
                newAsset = Schema.getGlobalDescribe().get('Driver__c').newSObject();
                thisObjectsFieldPairings = fieldPairingsByType.get('Driver');
            }else if(currentSchedule.RecordType.Name == 'Locations'){
                //create location
                newAsset = Schema.getGlobalDescribe().get('Property__c').newSObject();
                thisObjectsFieldPairings = fieldPairingsByType.get('Property');
            }
            if(!thisObjectsFieldPairings.isEmpty()){
                system.debug('Creating new asset with fields');
                system.debug(thisObjectsFieldPairings);
                for(Field_Pairing__mdt pairing : thisObjectsFieldPairings){
                    Object val = currentSchedule.get(pairing.Field_2__c);
                    if(val != null){
                        newAsset.put(pairing.Field_1__c, convertValue(val, pairing));
                    }
                }
                newAsset.put('Account__c', currentSchedule.VRNA__Policy__r.VRNA__Account__c);
                newAssets.add(newAsset);
            }
        }
        if(!newAssets.isEmpty()){
            system.debug('New Assets');
            system.debug(JSON.serialize(newAssets));
            try {
                insert newAssets;
            } catch (Exception e) {
                Logger.error(e.getMessage(), e);
                Logger.saveLog();
            }
        }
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