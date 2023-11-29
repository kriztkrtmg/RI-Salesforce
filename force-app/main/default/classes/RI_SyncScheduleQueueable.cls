@SuppressWarnings( 'PMD.NcssMethodCount, PMD.CognitiveComplexity' )
public with sharing class RI_SyncScheduleQueueable implements Queueable {

    private Id policyId;
    private String assetsType;
    private List<SObject> assetSObject;
    
    List<VRNA__PL_Schedule__c> schedules;
    List<VRNA__PL_Vehicle__c> vehicles;
    
    public static final String ASSETS_TYPE_DRIVER = 'Driver';
    public static final String ASSETS_TYPE_VEHICLE = 'Vehicle';
    public static final String ASSETS_TYPE_PROPERTY = 'Property';
    
    Map<Id, VRNA__PL_Schedule__c> driverScheduleMap = new Map<Id, VRNA__PL_Schedule__c>();
    Map<Id, VRNA__PL_Vehicle__c> vehicleScheduleMap = new Map<Id, VRNA__PL_Vehicle__c>();
    Map<Id, VRNA__PL_Schedule__c> propertyScheduleMap = new Map<Id, VRNA__PL_Schedule__c>();

    
    private static final String PL_DRIVER_RT_DEVNAME = 'PL_Drivers'; 
    private static final String PL_PROPERTY_RT_DEVNAME = 'Locations';
    
    private static final Map<String, RecordTypeInfo> PL_SCHEDULE_RT_DEVNAME_TO_RTI = Schema.SObjectType.VRNA__PL_Schedule__c.getRecordTypeInfosByDeveloperName();
    
    private static final Map<String, Id> PL_SCHEDULE_TO_RTID = new Map<String, Id>{
        ASSETS_TYPE_DRIVER => PL_SCHEDULE_RT_DEVNAME_TO_RTI.get(PL_DRIVER_RT_DEVNAME).getRecordTypeId(),
        ASSETS_TYPE_PROPERTY => PL_SCHEDULE_RT_DEVNAME_TO_RTI.get(PL_PROPERTY_RT_DEVNAME).getRecordTypeId()
    }; 
    
    public RI_SyncScheduleQueueable(Id policyId, String assetsType, List<SObject> assetSObject){
        this.policyId = policyId;
        this.assetsType = assetsType;
        this.assetSObject = assetSObject;
    }
    
    public void execute(QueueableContext context) {
        if(assetsType.equals(ASSETS_TYPE_DRIVER) || assetsType.equals(ASSETS_TYPE_PROPERTY)){
            schedules = new RI_ScheduleSelector()
                            .getSchedulesForPolicy(policyId)
                            .queryData();
            for (VRNA__PL_Schedule__c schedule : schedules) {
                driverScheduleMap.put(schedule.PL_Driver_Assets__c , schedule);
            	propertyScheduleMap.put(schedule.PL_Property_Assets__c, schedule);
            }
        }
        
        if(assetsType.equals(ASSETS_TYPE_VEHICLE)){
        	vehicles = RI_PLVehicleSelector.getVehiclesForPolicy(new List<String>(), policyId);
            for (VRNA__PL_Vehicle__c vehicle : vehicles) {
                vehicleScheduleMap.put(vehicle.PL_Vehicle_Assets__c , vehicle);
            }
        }
        
        List<SObject> objectsToInsert = new List<SObject>();
        List<SObject> objectsToUpdate = new List<SObject>();

        try {

        for(SObject assetsSObject : assetSObject) {
           
                VRNA__PL_Schedule__c schedule = null;
                if(assetsType.equals(ASSETS_TYPE_DRIVER)){
                    Driver__c driver = (Driver__c)assetsSObject;
                    schedule = driverScheduleMap.get(driver.Id);
                    if(schedule != null){
                        VRNA__PL_Schedule__c updateSchedule = mapDriver(driver);
                        updateSchedule.Id = schedule.Id;
                        objectsToUpdate.add(updateSchedule);
                    } else {
                        schedule = mapDriver(driver);
                        schedule.VRNA__Policy__c = policyId;
                        objectsToInsert.add(schedule);
                    }
                } else if (assetsType.equals(ASSETS_TYPE_VEHICLE)){
                    Vehicle__c vehicle = (Vehicle__c)assetsSObject;
                    VRNA__PL_Vehicle__c vrnaVehicle  = vehicleScheduleMap.get(vehicle.Id);
                    if(vrnaVehicle != null){
                        VRNA__PL_Vehicle__c updatedVehicle = mapVehicle(vehicle);
                        updatedVehicle.Id = vrnaVehicle.Id;
                        objectsToUpdate.add(updatedVehicle);
                    } else{
                    	vrnaVehicle = mapVehicle(vehicle);
                    	vrnaVehicle.VRNA__Policy__c = policyId;
                    	objectsToInsert.add(vrnaVehicle);
                    }
                } else if (assetsType.equals(ASSETS_TYPE_PROPERTY)){
                    Property__c property = (Property__c)assetsSObject;
                    schedule = propertyScheduleMap.get(property.Id);
                    if(schedule != null){
                        VRNA__PL_Schedule__c updateSchedule = mapProperty(property);
                        updateSchedule.Id = schedule.Id;
                        objectsToUpdate.add(updateSchedule);
                    } else {
                    	schedule = mapProperty(property);
                    	schedule.VRNA__Policy__c = policyId;
                    	objectsToInsert.add(schedule);
                    }
                }
            }
        } catch(Exception ex) {
            Logger.error(ex.getMessage(), ex);
            Logger.saveLog();
        }
        
        try{
            if (!objectsToInsert.isEmpty()) {
                insert objectsToInsert;
            }
            if (!objectsToUpdate.isEmpty()) {
            	update objectsToUpdate;
        	}
        } catch(DmlException ex) {
            Logger.error(ex.getMessage(), ex);
            Logger.saveLog();
        }
    }
    
    private VRNA__PL_Schedule__c mapDriver(Driver__c driver) {
        VRNA__PL_Schedule__c schedule = RI_ScheduleHelper.createScheduleFromObjectWithType(ASSETS_TYPE_DRIVER, driver);
        schedule.RecordTypeId = PL_SCHEDULE_TO_RTID.get(ASSETS_TYPE_DRIVER);
        schedule.PL_Driver_Assets__c = driver.Id;
        if(driver.Gender__c != null){
            schedule.VRNA__Driver_GenderCode__c = RI_Schedule_Asset_PicklistAdapter.mapGenderForScheduleObject(driver.Gender__c);
        }
        if(driver.Relationship_To__c != null){
            schedule.VRNA__Driver_RelationshipCode__c = RI_Schedule_Asset_PicklistAdapter.mapRelationshipForScheduleObject(driver.Relationship_To__c);
        }
        if(driver.Marital_Status__c != null){
            schedule.VRNA__Marital_Status__c = RI_Schedule_Asset_PicklistAdapter.mapMaritalStatusForScheduleObject(driver.Marital_Status__c );
        }
        return schedule;
    }
    
    private VRNA__PL_Vehicle__c mapVehicle(Vehicle__c vehicle) {
        VRNA__PL_Vehicle__c vrnaVehicle = RI_VehicleHelper.createVehicleFromObjectWithType(ASSETS_TYPE_VEHICLE, vehicle);
        vrnaVehicle.PL_Vehicle_Assets__c = vehicle.Id;
        if(vehicle.Vehicle_Usage_Code__c != null){
            vrnaVehicle.VRNA__Vehicle_UseCode__c = RI_Schedule_Asset_PicklistAdapter.mapVehicleUsageForScheduleObject(vehicle.Vehicle_Usage_Code__c);
        }
        if(vehicle.Purchase_Date__c != null){
            vrnaVehicle.VRNA__Vehicle_PurchaseDate__c = RI_Utils.convertDateToStringMMYYYY(vehicle.Purchase_Date__c);
        }
        return vrnaVehicle;
    }
    
    private VRNA__PL_Schedule__c mapProperty(Property__c property) {
		VRNA__PL_Schedule__c schedule = RI_ScheduleHelper.createScheduleFromObjectWithType(ASSETS_TYPE_PROPERTY, property);
        schedule.RecordTypeId = PL_SCHEDULE_TO_RTID.get(ASSETS_TYPE_PROPERTY);
        schedule.PL_Property_Assets__c = property.Id;
        return schedule;
    }
}