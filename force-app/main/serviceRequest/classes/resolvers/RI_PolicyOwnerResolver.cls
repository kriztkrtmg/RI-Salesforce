/**
 * @description Dedicated class for resolving task owners for policy-based service requests.
 *              Handles the complex logic of determining whether to assign to CSR, AM, Producer,
 *              or fallback to the CSR queue based on user availability and assignment rules.
 */
public without sharing class RI_PolicyOwnerResolver {
    /** @description Static reference to the CSR Queue ID, initialized once */
    public static Id csrQueueId = [SELECT Id FROM Group WHERE DeveloperName = 'CSR_Queue' AND Type = 'Queue' LIMIT 1]
    .Id;

    /**
     * @description Determines the appropriate owner for a policy-based service request.
     *
     * @param policy The policy record with user relationships.
     * @param assignmentInfo The assignment configuration from the helper.
     * @return The determined owner ID.
     */
    public static Id resolveOwner(VRNA__Policy__c policy, RI_ServiceRequestAssignmentHelper assignmentInfo) {
        PolicyUserAvailability availability = getPolicyUserAvailability(policy);
        return getOwnerBasedOnAssignment(assignmentInfo, availability, policy);
    }

    /**
     * @description Gets the availability status of users associated with a policy.
     *
     * @param policy The policy record.
     * @return PolicyUserAvailability object containing availability flags.
     */
    private static PolicyUserAvailability getPolicyUserAvailability(VRNA__Policy__c policy) {
        return new PolicyUserAvailability(
            policy.Customer_Service_Representative__c != null && policy.Customer_Service_Representative__r.IsActive,
            policy.VRNA__Account_Manager__c != null && policy.VRNA__Account_Manager__r.IsActive,
            policy.VRNA__Primary_Producer__c != null && policy.VRNA__Primary_Producer__r.IsActive
        );
    }

    /**
     * @description Determines the owner based on assignment type and user availability.
     *
     * @param assignmentInfo The assignment information.
     * @param availability The availability status of users.
     * @param policy The policy record.
     *
     * @return Assigned owner ID.
     */
    private static Id getOwnerBasedOnAssignment(
        RI_ServiceRequestAssignmentHelper assignmentInfo,
        PolicyUserAvailability availability,
        VRNA__Policy__c policy
    ) {
        switch on assignmentInfo.assignment {
            when 'CSR' {
                return availability.isCsrAvailable
                    ? policy.Customer_Service_Representative__c
                    : availability.isAmAvailable ? policy.VRNA__Account_Manager__c : csrQueueId;
            }
            when 'AM' {
                return availability.isAmAvailable
                    ? policy.VRNA__Account_Manager__c
                    : availability.isCsrAvailable ? policy.Customer_Service_Representative__c : csrQueueId;
            }
            when 'Producer' {
                return availability.isProducerAvailable ? policy.VRNA__Primary_Producer__c : csrQueueId;
            }
            when else {
                return csrQueueId;
            }
        }
    }

    /**
     * @description Inner class to encapsulate policy user availability information.
     */
    private class PolicyUserAvailability {
        /** @description Indicates whether the CSR is available */
        public Boolean isCsrAvailable { get; private set; }
        /** @description Indicates whether the AM is available */
        public Boolean isAmAvailable { get; private set; }
        /** @description Indicates whether the Producer is available */
        public Boolean isProducerAvailable { get; private set; }

        /**
         * @description Creates a new PolicyUserAvailability instance.
         *
         * @param isCsrAvailable Indicates whether the CSR is available.
         * @param isAmAvailable Indicates whether the AM is available.
         * @param isProducerAvailable Indicates whether the Producer is available.
         */
        public PolicyUserAvailability(Boolean isCsrAvailable, Boolean isAmAvailable, Boolean isProducerAvailable) {
            this.isCsrAvailable = isCsrAvailable;
            this.isAmAvailable = isAmAvailable;
            this.isProducerAvailable = isProducerAvailable;
        }
    }
}
