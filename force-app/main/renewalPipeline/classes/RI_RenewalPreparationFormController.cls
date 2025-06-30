/**
 * @description Controller for Renewal Preparation Form LWC Component
 * @author Ranjan
 * @group Renewal Preparation
 * @last modified on 2025-06-30
 * @last modified by Ranjan
 **/
public with sharing class RI_RenewalPreparationFormController {
    /**
     * @description Gets detailed policy information for the renewal preparation form
     * @param policyId The ID of the policy to retrieve
     * @return VRNA__Policy__c The policy record with all necessary fields
     */
    @AuraEnabled(cacheable=true)
    public static VRNA__Policy__c getPolicyDetails(Id policyId) {
        if (Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            try {
                VRNA__Policy__c policy = [
                    SELECT
                        Id,
                        Name,
                        VRNA__Policy_Number__c,
                        VRNA__Effective_Date__c,
                        VRNA__Department__c,
                        VRNA__Policy_Type__c,
                        VRNA__Account__r.Name,
                        Renewal_Preparation_Status__c,
                        Risk_Profile__c
                    FROM VRNA__Policy__c
                    WHERE Id = :policyId
                    LIMIT 1
                ];

                return policy;
            } catch (Exception e) {
                throwException('Error retrieving policy details: ' + e.getMessage());
            }
        }
        return null;
    }

    /**
     * @description Submits the renewal preparation form
     * @param policyId The ID of the policy
     * @param renewalData Map containing the renewal preparation form data
     * @return String The success message
     */
    @AuraEnabled
    public static String submitRenewalPreparation(Id policyId, Map<String, Object> renewalData) {
        try {
            validateInput(policyId, renewalData);
            checkFieldLevelSecurity();

            RI_IncomingInboundLeadRequest leadRequest = buildLeadRequest(renewalData);
            Risk_Profile__c riskProfile = RI_RiskProfileMapper.mapRiskProfileFromOpportunity(policyId, leadRequest);

            VRNA__Policy__c policy = new VRNA__Policy__c(
                Id = policyId,
                Renewal_Preparation_Status__c = 'INITIATED BY PRODUCER'
            );

            upsertRiskProfileAndUpdatePolicy(riskProfile, policy);

            return 'Renewal preparation form submitted successfully';
        } catch (Exception e) {
            throwException('Error submitting renewal preparation: ' + e.getMessage());
            return null; // This line is technically unreachable, but Apex requires it after a non-void try-catch.
        }
    }

    /**
     * @description Validates the input data
     * @param policyId The ID of the policy
     * @param renewalData Map containing the renewal preparation form data
     */
    private static void validateInput(Id policyId, Map<String, Object> renewalData) {
        if (policyId == null) {
            throwException('Policy ID is required');
        }
        if (renewalData == null || renewalData.isEmpty()) {
            throwException('Renewal preparation data is required');
        }
    }

    /**
     * @description Checks the field-level security
     */
    private static void checkFieldLevelSecurity() {
        if (
            !Schema.sObjectType.VRNA__Policy__c.isAccessible() ||
            !Schema.sObjectType.Risk_Profile__c.isAccessible() ||
            !Schema.sObjectType.VRNA__Policy__c.isUpdateable() ||
            !Schema.sObjectType.Risk_Profile__c.isUpdateable() ||
            !Schema.sObjectType.Risk_Profile__c.isCreateable()
        ) {
            throwException('Insufficient field-level security permissions');
        }
    }

    /**
     * @description Upserts the risk profile and updates the policy
     * @param riskProfile The risk profile to upsert
     * @param policy The policy to update
     */
    private static void upsertRiskProfileAndUpdatePolicy(Risk_Profile__c riskProfile, VRNA__Policy__c policy) {
        if (riskProfile == null) {
            return;
        }

        if (riskProfile.Id != null) {
            update riskProfile;
        } else {
            insert riskProfile;
            policy.Risk_Profile__c = riskProfile.Id;
        }

        update policy;
    }

    /**
     * @description Gets existing risk profile data for the policy if it exists
     * @param policyId The ID of the policy
     * @return Map<String, Object> Risk Profile data or null if not found
     */
    @AuraEnabled(cacheable=true)
    public static Map<String, Object> getExistingRiskProfile(Id policyId) {
        if (Schema.sObjectType.Risk_Profile__c.isAccessible()) {
            try {
                List<Risk_Profile__c> riskProfiles = [
                    SELECT
                        Id,
                        Any_recent_claims_in_the_last_year__c,
                        Any_changes_in_contact_info__c,
                        Any_new_drivers_or_operators__c,
                        Policy_re_evaluation_requested__c,
                        Any_changes_to_vehicle__c,
                        Driving_frequency_change__c,
                        Vehicle_used_for_delivery__c,
                        Interested_in_usage_based_insurance__c,
                        Recent_traffic_violations__c,
                        Quote_for_roadside_or_rental__c,
                        Youthful_driver_in_household__c,
                        Recent_home_renovations__c,
                        New_valuables_added__c,
                        Updated_safety_features__c,
                        Rent_out_property_or_investments__c,
                        Installed_smart_home_devices__c,
                        Interested_in_flood_earthquake__c
                    FROM Risk_Profile__c
                    WHERE Policy__c = :policyId
                    LIMIT 1
                ];

                if (riskProfiles.isEmpty()) {
                    return null;
                }

                Risk_Profile__c profile = riskProfiles[0];
                return new Map<String, Object>{
                    'recentClaim' => profile.Any_recent_claims_in_the_last_year__c,
                    'changeInContact' => profile.Any_changes_in_contact_info__c,
                    'changeInUser' => profile.Any_new_drivers_or_operators__c,
                    'policyReEvaluationRequested' => profile.Policy_re_evaluation_requested__c,
                    'changeInVehicle' => profile.Any_changes_to_vehicle__c,
                    'driveMoreOrLess' => profile.Driving_frequency_change__c,
                    'vehicleForDelivery' => profile.Vehicle_used_for_delivery__c,
                    'usageBasedInsurance' => profile.Interested_in_usage_based_insurance__c,
                    'recentTrafficViolation' => profile.Recent_traffic_violations__c,
                    'roadsideRentalReimbursement' => profile.Quote_for_roadside_or_rental__c,
                    'youthfulDriver' => profile.Youthful_driver_in_household__c,
                    'renovationsInLast12Months' => profile.Recent_home_renovations__c,
                    'newValuablesAdded' => profile.New_valuables_added__c,
                    'updatedSafetyFeatures' => profile.Updated_safety_features__c,
                    'rentedProperty' => profile.Rent_out_property_or_investments__c,
                    'smartHomeDevices' => profile.Installed_smart_home_devices__c,
                    'interestedInFloodEarthquakeServiceLine' => profile.Interested_in_flood_earthquake__c
                };
            } catch (Exception e) {
                throwException('Error retrieving risk profile: ' + e.getMessage());
            }
        }
        return null;
    }

    /**
     * @description Builds the lead request structure from renewal data
     * @param renewalData Map containing the renewal preparation form data
     * @return RI_IncomingInboundLeadRequest The structured lead request
     */
    private static RI_IncomingInboundLeadRequest buildLeadRequest(Map<String, Object> renewalData) {
        RI_IncomingInboundLeadRequest leadRequest = new RI_IncomingInboundLeadRequest();

        // Create renewal preparation object
        RI_OpportunityDetail.RenewalPreparation renewalPrep = new RI_OpportunityDetail.RenewalPreparation();
        renewalPrep.recentClaim = (Boolean) renewalData.get('recentClaim');
        renewalPrep.changeInContact = (Boolean) renewalData.get('changeInContact');
        renewalPrep.changeInUser = (Boolean) renewalData.get('changeInUser');
        renewalPrep.policyReEvaluationRequested = (Boolean) renewalData.get('policyReEvaluationRequested');
        renewalPrep.changeInVehicle = (Boolean) renewalData.get('changeInVehicle');
        renewalPrep.driveMoreOrLess = (String) renewalData.get('driveMoreOrLess');
        renewalPrep.vehicleForDelivery = (Boolean) renewalData.get('vehicleForDelivery');
        renewalPrep.usageBasedInsurance = (Boolean) renewalData.get('usageBasedInsurance');
        renewalPrep.recentTrafficViolation = (Boolean) renewalData.get('recentTrafficViolation');
        renewalPrep.roadsideRentalReimbursement = (Boolean) renewalData.get('roadsideRentalReimbursement');
        renewalPrep.youthfulDriver = (Boolean) renewalData.get('youthfulDriver');
        renewalPrep.renovationsInLast12Months = (Boolean) renewalData.get('renovationsInLast12Months');
        renewalPrep.newValuablesAdded = (Boolean) renewalData.get('newValuablesAdded');
        renewalPrep.updatedSafetyFeatures = (Boolean) renewalData.get('updatedSafetyFeatures');
        renewalPrep.rentedProperty = (Boolean) renewalData.get('rentedProperty');
        renewalPrep.smartHomeDevices = (Boolean) renewalData.get('smartHomeDevices');
        renewalPrep.interestedInFloodEarthquakeServiceLine = (Boolean) renewalData.get(
            'interestedInFloodEarthquakeServiceLine'
        );

        // Create opportunity detail
        RI_OpportunityDetail opportunityDetail = new RI_OpportunityDetail();
        opportunityDetail.renewalPreparation = renewalPrep;

        // Create contact info
        RI_ContactInfo contactInfo = new RI_ContactInfo();
        contactInfo.changeInContact = (Boolean) renewalData.get('changeInContact');

        // Build the complete request
        leadRequest.opportunities = new List<RI_OpportunityDetail>{ opportunityDetail };
        leadRequest.contact = contactInfo;

        return leadRequest;
    }

    /**
     * @description
     * Helper method to throw consistent exceptions
     *
     * @param message - The error message
     * @throws AuraHandledException - with the provided message
     */
    private static void throwException(String message) {
        AuraHandledException e = new AuraHandledException(message);
        e.setMessage(message);
        throw e;
    }
}
