public class RI_SR_DriverBuilder {
    private SR_Driver__c driver;
    
    public RI_SR_DriverBuilder(Id taskId) {
        this.driver = new SR_Driver__c(Related_Task__c = taskId);
    }
    
    public RI_SR_DriverBuilder withFirstName(String firstName) {
        if (String.isNotBlank(firstName)) {
            driver.First_Name__c = firstName;
        }
        return this;
    }
    
    public RI_SR_DriverBuilder withLastName(String lastName) {
        if (String.isNotBlank(lastName)) {
            driver.Last_Name__c = lastName;
        }
        return this;
    }
    
    public RI_SR_DriverBuilder withDateOfBirth(Date dob) {
        if (dob != null) {
            driver.Date_of_Birth__c = dob;
        }
        return this;
    }
    
    public RI_SR_DriverBuilder withLicenseNumber(String licenseNumber) {
        if (String.isNotBlank(licenseNumber)) {
            driver.License_Number__c = licenseNumber;
        }
        return this;
    }
    
    public RI_SR_DriverBuilder withLicensedDate(Date licensedDate) {
        if (licensedDate != null) {
            driver.Licensed_Date__c = licensedDate;
        }
        return this;
    }
    
    public SR_Driver__c build() {
        return driver;
    }
}