// This the RI_Driver wrapper class on the Auto Opportunity object
@isTest
public with sharing class RI_Driver {
    public String firstName,
        lastName,
        gender,
        dob,
        drivingLicenseNumber,
        licensedState,
        maritalStatus;
    public String occupationClass;
    public String licenseStatus;
    public Integer ageAtFirstLicense;
    public Boolean primaryDriverIndicator;
    public String driverId;
}