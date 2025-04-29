public class RI_SR_VehicleBuilder {
    private SR_Vehicle__c vehicle;
    
    public RI_SR_VehicleBuilder(Id taskId) {
        this.vehicle = new SR_Vehicle__c(Related_Task__c = taskId);
    }
    
    public RI_SR_VehicleBuilder withVin(String vin) {
        if (String.isNotBlank(vin)) {
            vehicle.VIN__c = vin;
        }
        return this;
    }
    
    public RI_SR_VehicleBuilder withYear(String year) {
        if (String.isNotBlank(year)) {
            vehicle.Year__c = year;
        }
        return this;
    }
    
    public RI_SR_VehicleBuilder withMake(String make) {
        if (String.isNotBlank(make)) {
            vehicle.Make__c = make;
        }
        return this;
    }
    
    public RI_SR_VehicleBuilder withModel(String model) {
        if (String.isNotBlank(model)) {
            vehicle.Model__c = model;
        }
        return this;
    }
    
    public SR_Vehicle__c build() {
        return vehicle;
    }
}