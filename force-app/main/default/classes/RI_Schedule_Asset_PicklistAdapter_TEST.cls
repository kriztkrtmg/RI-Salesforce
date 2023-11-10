@isTest
private class RI_Schedule_Asset_PicklistAdapter_TEST{
    @isTest
    static void testMapGenderForDriverObject(){
        String mappedGender = RI_Schedule_Asset_PicklistAdapter.mapGenderForDriverObject('M');
        System.assertEquals('MALE', mappedGender, 'Mapping for driver object gender is incorrect.');
    }

    @isTest
    static void testMapGenderForScheduleObject(){
        String mappedGender = RI_Schedule_Asset_PicklistAdapter.mapGenderForScheduleObject('MALE');
        System.assertEquals('M', mappedGender, 'Reverse mapping for schedule object gender is incorrect.');
    }

    @isTest
    static void testMapVehicleUsageForDriverObject(){
        String mappedVehicleUsage = RI_Schedule_Asset_PicklistAdapter.mapVehicleUsageForDriverObject('B - Business');
        System.assertEquals('BUSINESS', mappedVehicleUsage, 'Mapping for driver object vehicle usage is incorrect.');
    }

    @isTest
    static void testMapVehicleUsageForScheduleObject(){
        String mappedVehicleUsage = RI_Schedule_Asset_PicklistAdapter.mapVehicleUsageForScheduleObject('BUSINESS');
        System.assertEquals('B - Business', mappedVehicleUsage, 'Reverse mapping for schedule object vehicle usage is incorrect.');
    }

    @isTest
    static void testMapRelationshipForDriverObject(){
        String mappedRelationship = RI_Schedule_Asset_PicklistAdapter.mapRelationshipForDriverObject('C - Child');
        System.assertEquals('Child', mappedRelationship, 'Mapping for driver object relationship is incorrect.');
    }

    @isTest
    static void testMapRelationshipForScheduleObject(){
        String mappedRelationship = RI_Schedule_Asset_PicklistAdapter.mapRelationshipForScheduleObject('Child');
        System.assertEquals('C - Child', mappedRelationship, 'Reverse mapping for schedule object relationship is incorrect.');
    }

}