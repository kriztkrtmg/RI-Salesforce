/**
 * @description Factory class responsible for returning the appropriate RI_ServiceRequestHandler implementation
 *              based on the provided service type and subtype. It supports handlers for cancellations,
 *              vehicle updates, and driver updates.
 */
public class RI_ServiceRequestHandlerFactory {
    
    /**
     * @description Returns an instance of RI_ServiceRequestHandler based on the serviceType and serviceSubType.
     *
     * @param serviceType The main category of the service request (e.g., 'Cancellation', 'Add / Remove Vehicles').
     * @param serviceSubType The specific type of request within the serviceType (e.g., 'Add Driver').
     * @return An instance of RI_ServiceRequestHandler appropriate for handling the given request.
     */
    public static RI_ServiceRequestHandler createHandler(String serviceType, String serviceSubType) {
        switch on serviceType {
            
            // Handle cancellation-related requests
            when 'Cancellation' {
                switch on serviceSubType {
                    when 'Insured Request' {
                        return new RI_CancellationPolicyHandler();
                    }
                    when else {
                        return new RI_DefaultServiceRequestHandler();
                    }
                }
            }
            
            // Handle vehicle add/remove requests
            when 'Add / Remove Vehicles' {
                switch on serviceSubType {
                    when 'Add Vehicle' {
                        return new RI_AddVehicleHandler();
                    }
                    when 'Remove Vehicle' {
                        return new RI_RemoveVehicleHandler();
                    }
                    when else {
                        return new RI_DefaultServiceRequestHandler();
                    }
                }
            }
            
            // Handle driver add/remove requests
            when 'Add / Remove Drivers' {
                switch on serviceSubType {
                    when 'Add Driver' {
                        return new RI_AddDriverHandler();
                    }
                    when 'Remove Driver' {
                        return new RI_RemoveDriverHandler();
                    }
                    when else {
                        return new RI_DefaultServiceRequestHandler();
                    }
                }
            }

            when 'Scheduled a Call' {
                return new RI_ScheduledCallRequestHandler();
            }

            // Fallback for default service types
            when else {
                return new RI_DefaultServiceRequestHandler();
            }
        }
    }
}