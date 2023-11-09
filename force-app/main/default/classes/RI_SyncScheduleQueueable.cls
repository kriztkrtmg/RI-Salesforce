@SuppressWarnings( 'PMD.CognitiveComplexity' )
public with sharing class RI_SyncScheduleQueueable implements Queueable {

    private Id policyId;
    private Map<String, SObject> assetSObject;
    
    Map<Id, VRNA__PL_Schedule__c> driverScheduleMap = new Map<Id, VRNA__PL_Schedule__c>();
    Map<Id, VRNA__PL_Vehicle__c> vehicleScheduleMap = new Map<Id, VRNA__PL_Vehicle__c>();
    Map<Id, VRNA__PL_Schedule__c> propertyScheduleMap = new Map<Id, VRNA__PL_Schedule__c>();

    
    private static final String PL_DRIVER_RT_DEVNAME = 'PL_Drivers'; 
    private static final String PL_PROPERTY_RT_DEVNAME = 'Locations';
    
    private static final Map<String, RecordTypeInfo> PL_SCHEDULE_RT_DEVNAME_TO_RTI = Schema.SObjectType.VRNA__PL_Schedule__c.getRecordTypeInfosByDeveloperName();
    
    private static final Map<String, Id> PL_SCHEDULE_TO_RTID = new Map<String, Id>{
        RI_AssetType.DRIVER => PL_SCHEDULE_RT_DEVNAME_TO_RTI.get(PL_DRIVER_RT_DEVNAME).getRecordTypeId(),
        RI_AssetType.PROPERTY => PL_SCHEDULE_RT_DEVNAME_TO_RTI.get(PL_PROPERTY_RT_DEVNAME).getRecordTypeId()
    }; 
    
    public RI_SyncScheduleQueueable(Id policyId, Map<String, SObject> assetSObject){
        this.policyId = policyId;
        this.assetSObject = assetSObject;
    }
    
    public void execute(QueueableContext context) {

        List<VRNA__PL_Schedule__c> schedules = RI_ScheduleSelector.getSchedulesForPolicy(policyId);
        List<VRNA__PL_Vehicle__c> vehicles = RI_PLVehicleSelector.getVehiclesForPolicy(new List<String>(), policyId);
        List<SObject> objectsToInsert = new List<SObject>();
        List<SObject> objectsToUpdate = new List<SObject>();
        
        for (VRNA__PL_Schedule__c schedule : schedules) {
        	driverScheduleMap.put(schedule.PL_Driver_Assets__c , schedule);
            propertyScheduleMap.put(schedule.PL_Property_Assets__c, schedule);
        }
        
        for (VRNA__PL_Vehicle__c vehicle : vehicles) {
        	vehicleScheduleMap.put(vehicle.PL_Vehicle_Assets__c , vehicle);
        }
                
        for(String assets : this.assetSObject.keySet()) {

            try {
                SObject obj = assetSObject.get(assets);
                VRNA__PL_Schedule__c schedule = null;
                if(assets.equals(RI_AssetType.DRIVER)){
                    
                    Driver__c driver = (Driver__c)obj;
                    schedule = driverScheduleMap.get(driver.Id);
                    if(schedule != null){
                        VRNA__PL_Schedule__c updateSchedule = mapDriver(driver);
                        updateSchedule.Id = schedule.Id;
                        updateSchedule.VRNA__Policy__c = policyId;
                        objectsToUpdate.add(updateSchedule);
                        break;
                    }
                    schedule = mapDriver(driver);
                    schedule.VRNA__Policy__c = policyId;
                    schedule.Id = null;
                    objectsToInsert.add(schedule);
                    
                } else if (assets.equals(RI_AssetType.VEHICLE)){
                    Vehicle__c vehicle = (Vehicle__c)obj;
                    VRNA__PL_Vehicle__c vrnaVehicle  = vehicleScheduleMap.get(vehicle.Id);
                    if(vrnaVehicle != null){
                        VRNA__PL_Vehicle__c updatedVehicle = mapVehicle(vehicle);
                        updatedVehicle.Id = vrnaVehicle.Id;
                        updatedVehicle.VRNA__Policy__c = policyId;
                        objectsToUpdate.add(updatedVehicle);
                        break;
                    }
                    vrnaVehicle = mapVehicle(vehicle);
                    vrnaVehicle.VRNA__Policy__c = policyId;
                    vrnaVehicle.Id = null;
                    System.debug('vehicle: ' + vrnaVehicle);
                    objectsToInsert.add(vrnaVehicle);
                    
                } else if (assets.equals(RI_AssetType.PROPERTY)){
                    Property__c property = (Property__c)obj;
                    schedule = propertyScheduleMap.get(property.Id);
                    if(schedule != null){
                        VRNA__PL_Schedule__c updateSchedule = mapProperty(property);
                        updateSchedule.Id = schedule.Id;
                        updateSchedule.VRNA__Policy__c = policyId;
                        objectsToUpdate.add(updateSchedule);
                        break;
                    }
                    schedule = mapProperty(property);
                    schedule.VRNA__Policy__c = policyId;
                    schedule.Id = null;
                    objectsToInsert.add(schedule);
                    
                } else {
                    break;
                }
            
            } catch(Exception ex) {
                Logger.error(ex.getMessage(), ex);
                Logger.saveLog();
            }
        }
        if (!objectsToInsert.isEmpty()) {
            insert objectsToInsert;
        }
        if (!objectsToUpdate.isEmpty()) {
            update objectsToUpdate;
        }
    }
    
    private VRNA__PL_Schedule__c mapDriver(Driver__c driver) {
        VRNA__PL_Schedule__c schedule = RI_ScheduleHelper.createScheduleFromObjectWithType(RI_AssetType.DRIVER, driver);
        schedule.RecordTypeId = PL_SCHEDULE_TO_RTID.get(RI_AssetType.DRIVER);
        schedule.PL_Driver_Assets__c = driver.Id;
        return schedule;
    }
    
    private VRNA__PL_Vehicle__c mapVehicle(Vehicle__c vehicle) {
        VRNA__PL_Vehicle__c vrnaVehicle = RI_VehicleHelper.createVehicleFromObjectWithType(RI_AssetType.VEHICLE, vehicle);
        vrnaVehicle.PL_Vehicle_Assets__c = vehicle.Id;
        return vrnaVehicle;
    }
    
    private VRNA__PL_Schedule__c mapProperty(Property__c property) {
		VRNA__PL_Schedule__c schedule = RI_ScheduleHelper.createScheduleFromObjectWithType(RI_AssetType.PROPERTY, property);
        schedule.RecordTypeId = PL_SCHEDULE_TO_RTID.get(RI_AssetType.PROPERTY);
        schedule.PL_Property_Assets__c = property.Id;
        return schedule;
    }
}