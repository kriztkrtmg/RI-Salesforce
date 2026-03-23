// This the RI_Driver wrapper class on the Auto Opportunity object
/** @description RI_Driver class */
@SuppressWarnings('PMD.OneDeclarationPerLine')
@isTest
public with sharing class RI_Driver {
    /** @description Hired date */
    public String firstName, lastName, gender, dob, drivingLicenseNumber, licensedState, maritalStatus, hiredDate;
    /** @description Occupation class */
    public String occupationClass;
    /** @description License status */
    public String licenseStatus;
    /** @description Education level */
    public String educationLevel;
    /** @description Years of experience */
    public Integer ageAtFirstLicense, yearsOfExperience;
    /** @description Primary driver indicator */
    public Boolean primaryDriverIndicator;
    /** @description Driver id */
    public String driverId;
}
