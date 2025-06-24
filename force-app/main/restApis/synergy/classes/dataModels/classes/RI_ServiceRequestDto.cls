@SuppressWarnings('PMD.ExcessivePublicCount')
public class RI_ServiceRequestDto {
    public String associatedId { get; set; }
    public String serviceType { get; set; }
    public String serviceSubType { get; set; }
    public String additionalDetails { get; set; }
    public List<DriverWrapper> drivers { get; set; }
    public List<VehicleWrapper> vehicles { get; set; }
    public String cancellationReason { get; set; }
    public Date cancellationDate { get; set; }
    public List<String> vehicleIdsToRemove { get; set; }
    public List<String> driverIdsToRemove { get; set; }
    public Date preferredContactDate { get; set; }

    public class DriverWrapper {
        public String firstName { get; set; }
        public String lastName { get; set; }
        public Date dateOfBirth { get; set; }
        public String licenceNumber { get; set; }
        public Date licencedDate { get; set; }
    }

    public class VehicleWrapper {
        public String vin { get; set; }
        public String year { get; set; }
        public String make { get; set; }
        public String model { get; set; }
    }
}
