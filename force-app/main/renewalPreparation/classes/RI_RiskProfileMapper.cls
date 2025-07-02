/**
 * @description Mapper class for converting opportunity detail data into a Risk Profile record.
 * Ensures proper CRUD access before performing any DML or SOQL operations.
 *
 * This class assumes that the first element in the opportunityDetails list contains
 * the necessary renewal preparation information used to populate the Risk_Profile__c fields.
 *
 * @author Binod Mishra
 * @date 2025-06-17
 * @version 1.0
 * @see RI_IncomingInboundLeadRequest
 * @see RI_OpportunityDetail
 * @see Risk_Profile__c
 */
public with sharing class RI_RiskProfileMapper {
    /**
     * @description Maps the renewal preparation data from the first RI_OpportunityDetail in the provided list
     * to a Risk_Profile__c record. If a Risk_Profile__c record already exists for the given policyId,
     * it will be reused (i.e., its Id will be preserved for an update).
     *
     * @param policyId The ID of the associated policy to find or associate the Risk Profile with.
     * @param leadRequest A list of RI_OpportunityDetail records, typically containing
     *                           renewal preparation information. Only the first item is used.
     * @return A Risk_Profile__c object with mapped fields, ready for insert or update.
     * @throws AuthorizationException if the current user does not have read access to Risk_Profile__c.
     */
    public static Risk_Profile__c mapRiskProfileFromOpportunity(
        Id policyId,
        RI_IncomingInboundLeadRequest leadRequest
    ) {
        Risk_Profile__c riskProfile = new Risk_Profile__c();

        if (
            leadRequest != null &&
            leadRequest.opportunities != null &&
            !leadRequest.opportunities.isEmpty() &&
            leadRequest.opportunities[0].renewalPreparation != null &&
            policyId != null
        ) {
            // Map fields from the first opportunity detail's renewalPreparation
            RI_OpportunityDetail.RenewalPreparation renewalPreparation = leadRequest.opportunities[0]
                .renewalPreparation;

            populateDrivingDetails(riskProfile, renewalPreparation);
            populateVehicleDetails(riskProfile, renewalPreparation);
            populateInsuranceInterest(riskProfile, renewalPreparation);
            populateHomeDetails(riskProfile, renewalPreparation);
            riskProfile.Policy__c = policyId;

            if (leadRequest.contact != null) {
                riskProfile.Any_changes_in_contact_info__c = leadRequest.contact.changeInContact;
            }

            Boolean isAgentSubmitted = leadRequest.opportunities[0].renewalPreparation.isAgentSubmitted != null
                ? leadRequest.opportunities[0].renewalPreparation.isAgentSubmitted
                : false;
            populateRiskProfile(riskProfile, policyId, isAgentSubmitted);
        }

        return riskProfile;
    }

    /**
     * @description Populates the risk profile from the renewal preparation data.
     * @param riskProfile The Risk_Profile__c record to populate.
     * @param policyId The ID of the associated policy to find or associate the Risk Profile with.
     * @param isAgentSubmitted Whether the renewal preparation was submitted by an agent.
     */
    private static void populateRiskProfile(Risk_Profile__c riskProfile, Id policyId, Boolean isAgentSubmitted) {
        // Check for object-level read access
        if (
            Schema.sObjectType.Risk_Profile__c.isAccessible() &&
            Schema.sObjectType.Risk_Profile__c.isUpdateable() &&
            Schema.sObjectType.Risk_Profile__c.isCreateable() &&
            Schema.sObjectType.VRNA__Policy__c.isUpdateable()
        ) {
            VRNA__Policy__c policy = new VRNA__Policy__c(Id = policyId);

            // Query existing Risk Profile for the policy
            List<Risk_Profile__c> existingRiskProfiles = [
                SELECT Id
                FROM Risk_Profile__c
                WHERE Policy__c = :policyId
                LIMIT 1
            ];

            if (existingRiskProfiles != null && !existingRiskProfiles.isEmpty()) {
                riskProfile.Id = existingRiskProfiles[0].Id; // Reuse existing record
                update riskProfile;
            } else {
                insert riskProfile;
                policy.Risk_Profile__c = riskProfile.Id;
            }
            policy.Renewal_Preparation_Status__c = isAgentSubmitted ? 'AGENT_SUBMITTED' : 'SUBMITTED';
            update policy;
        } else {
            throw new AuraHandledException('You do not have permission to read Risk Profile records.');
        }
    }

    /**
     * @description Populates the driving details from the renewal preparation data.
     * @param riskProfile The Risk_Profile__c record to populate.
     * @param prep The renewal preparation data to populate the Risk_Profile__c record with.
     */
    private static void populateDrivingDetails(
        Risk_Profile__c riskProfile,
        RI_OpportunityDetail.RenewalPreparation prep
    ) {
        if (prep.changeInUser != null) {
            riskProfile.Any_new_drivers_or_operators__c = prep.changeInUser;
        }
        if (prep.driveMoreOrLess != null) {
            riskProfile.Driving_frequency_change__c = prep.driveMoreOrLess;
        }
        if (prep.recentClaim != null) {
            riskProfile.Any_recent_claims_in_the_last_year__c = prep.recentClaim;
        }
        if (prep.policyReEvaluationRequested != null) {
            riskProfile.Policy_re_evaluation_requested__c = prep.policyReEvaluationRequested;
        }
        if (prep.recentTrafficViolation != null) {
            riskProfile.Recent_traffic_violations__c = prep.recentTrafficViolation;
        }
        if (prep.youthfulDriver != null) {
            riskProfile.Youthful_driver_in_household__c = prep.youthfulDriver;
        }
    }

    /**
     * @description Populates the vehicle details from the renewal preparation data.
     * @param riskProfile The Risk_Profile__c record to populate.
     * @param prep The renewal preparation data to populate the Risk_Profile__c record with.
     */
    private static void populateVehicleDetails(
        Risk_Profile__c riskProfile,
        RI_OpportunityDetail.RenewalPreparation prep
    ) {
        if (prep.changeInVehicle != null) {
            riskProfile.Any_changes_to_vehicle__c = prep.changeInVehicle;
        }
        if (prep.roadsideRentalReimbursement != null) {
            riskProfile.Quote_for_roadside_or_rental__c = prep.roadsideRentalReimbursement;
        }
        if (prep.vehicleForDelivery != null) {
            riskProfile.Vehicle_used_for_delivery__c = prep.vehicleForDelivery;
        }
    }

    /**
     * @description Populates the insurance interest details from the renewal preparation data.
     * @param riskProfile The Risk_Profile__c record to populate.
     * @param prep The renewal preparation data to populate the Risk_Profile__c record with.
     */
    private static void populateInsuranceInterest(
        Risk_Profile__c riskProfile,
        RI_OpportunityDetail.RenewalPreparation prep
    ) {
        if (prep.usageBasedInsurance != null) {
            riskProfile.Interested_in_usage_based_insurance__c = prep.usageBasedInsurance;
        }
        if (prep.interestedInFloodEarthquakeServiceLine != null) {
            riskProfile.Interested_in_flood_earthquake__c = prep.interestedInFloodEarthquakeServiceLine;
        }
    }

    /**
     * @description Populates the home details from the renewal preparation data.
     * @param riskProfile The Risk_Profile__c record to populate.
     * @param prep The renewal preparation data to populate the Risk_Profile__c record with.
     */
    private static void populateHomeDetails(Risk_Profile__c riskProfile, RI_OpportunityDetail.RenewalPreparation prep) {
        if (prep.renovationsInLast12Months != null) {
            riskProfile.Recent_home_renovations__c = prep.renovationsInLast12Months;
        }
        if (prep.newValuablesAdded != null) {
            riskProfile.New_valuables_added__c = prep.newValuablesAdded;
        }
        if (prep.updatedSafetyFeatures != null) {
            riskProfile.Updated_safety_features__c = prep.updatedSafetyFeatures;
        }
        if (prep.rentedProperty != null) {
            riskProfile.Rent_out_property_or_investments__c = prep.rentedProperty;
        }
        if (prep.smartHomeDevices != null) {
            riskProfile.Installed_smart_home_devices__c = prep.smartHomeDevices;
        }
    }
}
