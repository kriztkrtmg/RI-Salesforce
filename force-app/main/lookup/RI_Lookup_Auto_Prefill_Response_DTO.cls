@SuppressWarnings('PMD.ExcessiveParameterList, PMD.ExcessivePublicCount, PMD.TooManyFields')
public class RI_Lookup_Auto_Prefill_Response_DTO {
    public PrimaryDetail primaryDetail;
    public List<Driver> drivers;
    public List<Vehicle> vehicles;

    public class PrimaryDetail {
        public String maritalStatus;
        public String gender;
        public String memberCode;
        public String shippingStreet;
        public String shippingCity;
        public String shippingState;
        public String shippingPostalCode;
        public String homeOwnerStatus;
        public String lengthOfResidence;
    }

    public class Driver {
        public String firstName;
        public String middleName;
        public String lastName;
        public String dateOfBirth;
        public String gender;
        public String maritalStatus;
        public String memberCode;
        public String verificationDate;
    }

    public class Vehicle {
        public Integer confidence;
        public String year;
        public String make;
        public String model;
        public String vehicleUsageCode;
        public String fuelType;
        public Integer annualMileage;
        public Integer marketValue;
        public String vin;
        public String vehicleColor;
        public String vehicleTrim;
        public String registeredState;
        public String registrationEndDate; // "YYYY/MM/DD" maybe check
        public String plateType;
        public Boolean leaseIndicator;
        public Boolean brandedTitleIndicator;
        public Integer newCostAmount;
        public Double price;
        public String driveSystem;
        public String vinChangeIndicator;
        public String bodyType;
        public String purchaseDate;
        public String brandedTitleCode;

        public String addressType;
        public String addressLine1;
        public String city;
        public String state;
        public String zipCode;
        public Integer weight;
        public String vehicleType;

        public String ownerFirstname;
        public String ownerLastname;
        public String ownerBusinessName;
        public String ownerBusinessEntityType;
        public String ownershipType;
    }
}
