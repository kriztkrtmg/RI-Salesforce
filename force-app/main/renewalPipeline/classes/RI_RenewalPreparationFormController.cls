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
                        VRNA__Status__c,
                        VRNA__Policy_Number__c,
                        VRNA__Effective_Date__c,
                        VRNA__Department__c,
                        VRNA__Policy_Type__c,
                        VRNA__Account__c,
                        VRNA__Account__r.VRNA__Email__c,
                        VRNA__Account__r.Name,
                        Renewal_Preparation_Status__c,
                        Comparison_Summary__c,
                        Policy_Summary__c,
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
            RI_IncomingInboundLeadRequest leadRequest = buildLeadRequest(renewalData);

            if (policyId == null) {
                throwException('Policy ID is required');
            }

            Risk_Profile__c riskProfile = RI_RiskProfileMapper.mapRiskProfileFromOpportunity(policyId, leadRequest);

            if (riskProfile != null) {
                return 'Renewal preparation form submitted successfully';
            } else {
                return 'Error submitting renewal preparation';
            }
        } catch (Exception e) {
            throwException('Error submitting renewal preparation: ' + e.getMessage());
            return null;
        }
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
        if (renewalData == null || renewalData.isEmpty()) {
            throwException('Renewal preparation data is required');
        }

        RI_IncomingInboundLeadRequest leadRequest = new RI_IncomingInboundLeadRequest();

        // Create renewal preparation object
        RI_OpportunityDetail.RenewalPreparation renewalPrep = new RI_OpportunityDetail.RenewalPreparation();
        renewalPrep.recentClaim = getBooleanValue(renewalData.get('recentClaim'));
        renewalPrep.changeInContact = getBooleanValue(renewalData.get('changeInContact'));
        renewalPrep.changeInUser = getBooleanValue(renewalData.get('changeInUser'));
        renewalPrep.policyReEvaluationRequested = getBooleanValue(renewalData.get('policyReEvaluationRequested'));
        renewalPrep.changeInVehicle = getBooleanValue(renewalData.get('changeInVehicle'));
        renewalPrep.driveMoreOrLess = getStringValue(renewalData.get('driveMoreOrLess'));
        renewalPrep.vehicleForDelivery = getBooleanValue(renewalData.get('vehicleForDelivery'));
        renewalPrep.usageBasedInsurance = getBooleanValue(renewalData.get('usageBasedInsurance'));
        renewalPrep.recentTrafficViolation = getBooleanValue(renewalData.get('recentTrafficViolation'));
        renewalPrep.roadsideRentalReimbursement = getBooleanValue(renewalData.get('roadsideRentalReimbursement'));
        renewalPrep.youthfulDriver = getBooleanValue(renewalData.get('youthfulDriver'));
        renewalPrep.renovationsInLast12Months = getBooleanValue(renewalData.get('renovationsInLast12Months'));
        renewalPrep.newValuablesAdded = getBooleanValue(renewalData.get('newValuablesAdded'));
        renewalPrep.updatedSafetyFeatures = getBooleanValue(renewalData.get('updatedSafetyFeatures'));
        renewalPrep.rentedProperty = getBooleanValue(renewalData.get('rentedProperty'));
        renewalPrep.smartHomeDevices = getBooleanValue(renewalData.get('smartHomeDevices'));
        renewalPrep.interestedInFloodEarthquakeServiceLine = getBooleanValue(
            renewalData.get('interestedInFloodEarthquakeServiceLine')
        );
        renewalPrep.isAgentSubmitted = getBooleanValue(renewalData.get('isAgentSubmitted'));

        // Create opportunity detail
        RI_OpportunityDetail opportunityDetail = new RI_OpportunityDetail();
        opportunityDetail.renewalPreparation = renewalPrep;

        // Create contact info
        RI_ContactInfo contactInfo = new RI_ContactInfo();
        contactInfo.changeInContact = getBooleanValue(renewalData.get('changeInContact'));

        // Build the complete request
        leadRequest.opportunities = new List<RI_OpportunityDetail>{ opportunityDetail };
        leadRequest.contact = contactInfo;

        return leadRequest;
    }

    /**
     * @description Creates a renewal preparation opportunity
     * @param policyId The ID of the policy
     * @return String The success message
     */
    @AuraEnabled
    public static String createRenewalPrepOutreachAndSendEmail(Id policyId) {
        VRNA__Policy__c policy = getPolicyDetails(policyId);
        Id accountId = policy.VRNA__Account__c;
        String insuranceType = policy.VRNA__Department__c;

        Map<Id, Id> accountContactMap = getAccountContactMap(accountId);
        if (accountContactMap == null) {
            throwException('No Contact found for the Account');
        }

        if (Schema.sObjectType.Outreach__c.isCreateable()) {
            try {
                Outreach__c outreach = new Outreach__c();
                outreach.Account__c = accountId;
                outreach.Policy__c = policyId;
                outreach.Contact__c = accountContactMap.get(accountId);
                outreach.Product_Type__c = 'RENEWAL_PREPARATION';
                outreach.Insurance_Type__c = insuranceType;
                outreach.FlowType__c = 'RENEWAL_PREPARATION';

                insert outreach;
                return 'Renewal preparation outreach created successfully';
            } catch (Exception e) {
                throwException('Error creating renewal preparation opportunity: ' + e.getMessage());
            }
        }
        return null;
    }

    /**
     * @description Updates the policy status to Policy Review
     * @param policyId The ID of the policy
     */
    @AuraEnabled
    public static void updateStatusToPolicyReview(Id policyId) {
        if (Schema.sObjectType.VRNA__Policy__c.isUpdateable()) {
            try {
                VRNA__Policy__c policy = new VRNA__Policy__c(Id = policyId, VRNA__Status__c = 'Policy Review');
                update policy;
            } catch (Exception e) {
                throwException('Error updating policy status: ' + e.getMessage());
            }
        }
    }

    /**
     * @description Gets the account ID from the policy
     * @param policyId The ID of the policy
     * @return Id The account ID
     */
    private static Id getAccountId(Id policyId) {
        if (Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            try {
                VRNA__Policy__c policy = [
                    SELECT Id, VRNA__Account__c
                    FROM VRNA__Policy__c
                    WHERE Id = :policyId
                    LIMIT 1
                ];
                return policy.VRNA__Account__c;
            } catch (Exception e) {
                throwException('Error retrieving policy: ' + e.getMessage());
            }
        }
        return null;
    }

    /**
     * @description Gets the email from the contact
     * @param accountId The ID of the account
     * @return Map<Id, Id> The map of account ID to contact ID
     */
    private static Map<Id, Id> getAccountContactMap(Id accountId) {
        Map<Id, Id> accountContactMap = new Map<Id, Id>();

        if (Schema.sObjectType.Contact.isAccessible()) {
            try {
                for (Contact contact : [
                    SELECT Id, AccountId, Email, Account.VRNA__Email__c
                    FROM Contact
                    WHERE AccountId = :accountId AND Email != NULL
                ]) {
                    if (
                        !accountContactMap.containsKey(contact.AccountId) &&
                        contact.Account.VRNA__Email__c == contact.Email
                    ) {
                        accountContactMap.put(contact.AccountId, contact.Id);
                    }
                }
            } catch (Exception e) {
                throwException('Error retrieving contacts: ' + e.getMessage());
            }
        }
        return accountContactMap;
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

    /**
     * @description Helper method to safely convert Object to Boolean
     * @param value The object value to convert
     * @return Boolean The converted boolean value or false if null
     */
    private static Boolean getBooleanValue(Object value) {
        if (value == null) {
            return false;
        }
        if (value instanceof Boolean) {
            return (Boolean) value;
        }
        if (value instanceof String) {
            return Boolean.valueOf((String) value);
        }
        return false;
    }

    /**
     * @description Helper method to safely convert Object to String
     * @param value The object value to convert
     * @return String The converted string value or empty string if null
     */
    private static String getStringValue(Object value) {
        if (value == null) {
            return '';
        }
        if (value instanceof String) {
            return (String) value;
        }
        return String.valueOf(value);
    }
}
