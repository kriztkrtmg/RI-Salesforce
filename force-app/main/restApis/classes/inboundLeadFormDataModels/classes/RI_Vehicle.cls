// This is the wrapper class for RI_Vehicle on the Auto Opportunity object
@SuppressWarnings('PMD.TooManyFields, PMD.ExcessivePublicCount')
@isTest
public with sharing class RI_Vehicle {
    public String make,
        year,
        model,
        vehicleTypeCode,
        vehicleUsageCode;
    public Integer oneWayDistance,
        annualMileage;
    public String ownershipCode;
    public Boolean newVehicleIndicator,
        rideShareIndicator,
        garageAddressIndicator;
    public String vin;
    public String purchaseDate;
    public VehicleAddress address;
    public VehicleAttributes attributes;
    public String primaryDriverId;
    public String vehicleId;

    public class VehicleAddress {
        public String line1,
            line2,
            city,
            county,
            stateCode,
            zipCode,
            formattedAddress,
            countryCode;
    }

    public class VehicleAttributes {
        public String antiLock,
            bodyType,
            vehicleType;
        public Boolean turbo;
        public String fuelType,
            make,
            model;
        public Integer modelGroupCode,
            modelCode;
        public String passSeatRestraint,
            airBags,
            antiTheft,
            truckSize;
        public Integer uniqueSymCode,
            year;
        public Boolean convertible,
            hatchback,
            fourWheelDrive;
        public Integer numOfCyl,
            numOfDoors;
        public String vin;
        public Boolean frontWd;
        public Integer msrp;
    }
}