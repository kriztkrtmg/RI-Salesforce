/**
 * @description DTO for service request data.
 *              Contains all the necessary fields and nested objects for creating
 *              and processing service requests across different service types.
 */
@SuppressWarnings('PMD.ExcessivePublicCount')
public class RI_ServiceRequestDto {
    /** @description The ID of the associated record (Policy, Account, etc.) for the service request */
    public String associatedId { get; set; }
    
    /** @description The type of service request (e.g., 'Cancellation', 'Change Request', 'Scheduled a Call') */
    public String serviceType { get; set; }
    
    /** @description The sub-type of the service request (e.g., 'Non-Pay', 'Update Address') */
    public String serviceSubType { get; set; }
    
    /** @description Additional details for the service request */
    public String additionalDetails { get; set; }
    
    /** @description List of drivers to be added or updated as part of the service request */
    public List<DriverWrapper> drivers { get; set; }
    
    /** @description List of vehicles to be added or updated as part of the service request */
    public List<VehicleWrapper> vehicles { get; set; }
    
    /** @description Reason for cancellation */
    public String cancellationReason { get; set; }
    
    /** @description Date when the cancellation should take effect */
    public Date cancellationDate { get; set; }
    
    /** @description List of vehicle IDs to be removed as part of the service request */
    public List<String> vehicleIdsToRemove { get; set; }
    
    /** @description List of driver IDs to be removed as part of the service request */
    public List<String> driverIdsToRemove { get; set; }
    
    /** @description Preferred contact date for service requests */
    public Date preferredContactDate { get; set; }
    
    /** @description User ID to whom the service request should be assigned */
    public String assignedTo { get; set; }

    /** @description The ID of the associated quote record with policy for the service request */
    public String secondaryAssociatedId { get; set; }



    /**
     * @description Wrapper class for driver information in service requests.
     *              Contains all necessary fields for adding or updating driver records.
     */
    public class DriverWrapper {
        /** @description Driver's first name */
        public String firstName { get; set; }
        
        /** @description Driver's last name */
        public String lastName { get; set; }
        
        /** @description Driver's date of birth */
        public Date dateOfBirth { get; set; }
        
        /** @description Driver's license number */
        public String licenceNumber { get; set; }
        
        /** @description Date when the driver was licensed */
        public Date licencedDate { get; set; }
    }

    /**
     * @description Wrapper class for vehicle information in service requests.
     *              Contains all necessary fields for adding or updating vehicle records.
     */
    public class VehicleWrapper {
        /** @description Vehicle Identification Number (VIN) */
        public String vin { get; set; }
        
        /** @description Year when the vehicle was manufactured */
        public String year { get; set; }
        
        /** @description Make of the vehicle */
        public String make { get; set; }
        
        /** @description Model of the vehicle */
        public String model { get; set; }
    }
}