public without sharing class RI_ScheduleHelper {
    
    public static VRNA__PL_Schedule__c createScheduleFromObjectWithType(String assetType, SObject sobj){
        //query our map based on assetType
        // List<Field_Pairing__mdt> fieldPairings = RI_FieldPairingSelector.getFieldPairingsForObject(assetType);
        // //create schedule
        VRNA__PL_Schedule__c newSchedule = new VRNA__PL_Schedule__c();
        // for(Field_Pairing__mdt pairing : fieldPairings){

        // }
        //get value from sobj
        //convert value
        //set schedule value
        return newSchedule;
    }
}