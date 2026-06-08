/**
 * @description Response `data` payload for the Appointment Request API (§4).
 *
 * Built by `RI_AppointmentRequestService` from the freshly inserted Request__c
 * and its trigger-spawned companion Appointment__c. Null fields are suppressed
 * at serialization by `RI_ApiResponseEnvelope` (serialize-true), so e.g.
 * `appointment.dueDate = null` disappears from the wire payload.
 */
public with sharing class RI_AppointmentRequestResponseDTO {
    public String id;
    public String name;
    public String status;
    public String createdAt;
    public AgentRef agent;
    public CarrierRef carrier;
    public AppointmentRef appointment;
    public Links links;

    /**
     * @description Agent sub-object: Salesforce Account Id plus the external AH user id.
     */
    public class AgentRef {
        public String id;
        public String ahUserId;
    }

    /**
     * @description Carrier sub-object: Salesforce Account Id plus display name.
     */
    public class CarrierRef {
        public String id;
        public String name;
    }

    /**
     * @description Companion appointment sub-object: the trigger-created Appointment__c.
     */
    public class AppointmentRef {
        public String id;
        public String name;
        public String carrierAppointmentStatus;
        public List<String> states;
        public String dueDate;
    }

    /**
     * @description HATEOAS-style self / appointment links for the created resources.
     */
    public class Links {
        public String self;
        public String appointment;
    }
}
