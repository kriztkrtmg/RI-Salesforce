/**
 * @description Builder class for creating payloads for AI email composition.
 */
@SuppressWarnings('PMD.ApexCRUDViolation')
public without sharing class RI_AIEmailComposerPayloadBuilder {
    private String userIntent;
    private String currentEmailDraft;
    private String policyId;
    private String accountId;

    /**
     * @description Constructor for RI_AIEmailComposerPayloadBuilder.
     * @param userIntent The user's intent for the email.
     * @param policyId The ID of the policy to generate content for.
     */
    public RI_AIEmailComposerPayloadBuilder(String userIntent, String policyId) {
        this.userIntent = userIntent;
        this.policyId = policyId;
        this.currentEmailDraft = '';
    }

    /**
     * @description Constructor with current email draft.
     * @param userIntent The user's intent for the email.
     * @param policyId The ID of the policy to generate content for.
     * @param currentEmailDraft Current email draft content.
     */
    public RI_AIEmailComposerPayloadBuilder(String userIntent, String policyId, String currentEmailDraft) {
        this(userIntent, policyId);
        this.currentEmailDraft = currentEmailDraft != null ? currentEmailDraft : '';
    }

    /**
     * @description Builds the payload for AI email composition.
     * @return RI_AIEmailComposerPayload The constructed payload.
     */
    public RI_AIEmailComposerPayload build() {
        // Get the current user's role
        String userRole = getUserRole();

        // Create a new payload with the mandatory fields
        RI_AIEmailComposerPayload payload = new RI_AIEmailComposerPayload(
            this.userIntent,
            userRole,
            this.currentEmailDraft
        );

        // Add context objects if available
        if (String.isNotBlank(this.policyId)) {
            addPolicyContext(payload);
            addAccountContext(payload);
            addOpenTasksContext(payload);
            addCallLogContext(payload);
            addEmailContext(payload);
            addSMSContext(payload);
        }

        return payload;
    }

    /**
     * @description Gets the current user's role from Salesforce.
     * @return String The user's role name or a default role.
     */
    private String getUserRole() {
        try {
            User currentUser = [
                SELECT Id, UserRole.Name, Profile.Name
                FROM User
                WHERE Id = :UserInfo.getUserId()
                LIMIT 1
            ];

            // Return the user role name if available, otherwise use profile name
            if (currentUser.UserRole != null && String.isNotBlank(currentUser.UserRole.Name)) {
                return currentUser.UserRole.Name;
            } else if (String.isNotBlank(currentUser.Profile.Name)) {
                return currentUser.Profile.Name;
            } else {
                return 'User'; // Default fallback
            }
        } catch (Exception e) {
            Logger.error('Error getting user role: ' + e.getMessage());
            return 'User'; // Default fallback
        }
    }

    /**
     * @description Adds policy context to the payload.
     * @param payload The payload to add context to.
     */
    private void addPolicyContext(RI_AIEmailComposerPayload payload) {
        try {
            List<VRNA__Policy__c> policies = [
                SELECT
                    VRNA__Account_Manager__c,
                    VRNA__Account__c,
                    VRNA__Agency__c,
                    VRNA__Billing_Company__c,
                    VRNA__Billing_Frequency__c,
                    VRNA__Billing_Type__c,
                    VRNA__Branch__c,
                    VRNA__Date_First_Written__c,
                    VRNA__Date_Sold__c,
                    VRNA__Department__c,
                    VRNA__Effective_Date__c,
                    VRNA__Expiration_Date__c,
                    VRNA__Financing_Company__c,
                    VRNA__House__c,
                    VRNA__Initial_Premium_Amount__c,
                    VRNA__Issuing_Carrier__c,
                    VRNA__Next_X_Date__c,
                    VRNA__Package_Type__c,
                    VRNA__Policy_Issuing_State_picklist__c,
                    VRNA__Policy_Number__c,
                    VRNA__Policy_Type__c,
                    VRNA__Primary_Producer__c,
                    VRNA__Prior_Carrier__c,
                    VRNA__Prior_Expired_Policy__c,
                    VRNA__Status__c,
                    VRNA__Sub_Producer__c,
                    VRNA__Superseded_By__c,
                    VRNA__Target_Premium__c,
                    Policy_Notes__c,
                    VRNA__Cancellation_Date__c,
                    VRNA__Pop_up_Alert__c,
                    VRNA__Agency_Business_Type__c,
                    VRNA__Carrier_Business_Type__c,
                    VRNA__Coverage_Type__c,
                    VRNA__Cancellation_Reason__c,
                    Agent_of_Record__c,
                    Date_Bound__c,
                    Payment_Type__c,
                    Customer_Service_Representative__c,
                    Rate_Increase_Reason__c,
                    Lost_Reason__c,
                    Address_discrepancies__c,
                    Any_excluded_drivers__c,
                    Beneficiary_and_tax_forms_submitted__c,
                    Beneficiary_forms_submitted__c,
                    Carrier_requested_photos__c,
                    Central_Alarm_discount_applied__c,
                    Defensive_Driving_Discount_applied__c,
                    Different_carriers_for_base_policies__c,
                    Diligent_effort_forms_submitted__c,
                    FEIN_MC_DOT_numbers_provided__c,
                    Flood_policy_rejection_acceptance_form__c,
                    Good_Student_Discount_applied__c,
                    Have_4_point_inspections_done__c,
                    IFTA_reports_provided_with_the_quote__c,
                    Loss_Runs_provided_with_the_quote__c,
                    MVRs_provided_with_Quote_if_applicable__c,
                    NFIP_policy_submitted__c,
                    PIP_rejected__c,
                    Policy_Binder_submitted__c,
                    Proof_of_Homeownership_Discount_applied__c,
                    Proof_of_Prior_New_Purchase_provided__c,
                    Proof_of_Prior__c,
                    Quote_Proposal_signed__c,
                    Quote_Proposal_submitted__c,
                    Signed_Application_provided__c,
                    Supplemental_Applications_submitted__c,
                    Terrorism_Form_signed_if_rejected__c,
                    Terrorism_Form_submitted__c,
                    UM_UIM_is_rejected__c,
                    UM_UIM_is_rejected_lower_limit_than_BI__c,
                    Wind_Mitigation_discount__c,
                    Old_Producer__c,
                    Pay_Mode__c,
                    Billed_Via_Broker__c,
                    Risk_Reason__c,
                    Detailed_Lost_Reason__c,
                    Risk_Category__c,
                    Carrier_Related_Risk__c,
                    Claims_Related_Risk__c,
                    Coverage_Related_Risk__c,
                    Documents_Related_Risk__c,
                    Engagement_Related_Risk__c,
                    Payment_Related_Risk__c,
                    People_Related_Risk__c,
                    Risk_Profile_Related_Risk__c,
                    Lost_Date__c
                FROM VRNA__Policy__c
                WHERE Id = :this.policyId
                LIMIT 1
            ];

            if (!policies.isEmpty()) {
                this.accountId = policies[0].VRNA__Account__c;
                payload.addContextObject('policy', policies[0]);
            }
        } catch (Exception e) {
            Logger.error('Error adding policy context: ' + e.getMessage());
        }
    }

    /**
     * @description Adds account context to the payload.
     * @param payload The payload to add context to.
     */
    private void addAccountContext(RI_AIEmailComposerPayload payload) {
        try {
            List<Account> accounts = [
                SELECT
                    Name,
                    Type,
                    BillingStreet,
                    BillingCity,
                    BillingState,
                    BillingPostalCode,
                    BillingCountry,
                    BillingStateCode,
                    BillingCountryCode,
                    BillingLatitude,
                    BillingLongitude,
                    BillingGeocodeAccuracy,
                    BillingAddress,
                    Phone,
                    Fax,
                    Industry,
                    AnnualRevenue,
                    NumberOfEmployees,
                    Ownership,
                    Description,
                    Rating,
                    Site,
                    AccountSource,
                    VRNA__Active__c,
                    VRNA__Birthdate__c,
                    VRNA__Business_Description__c,
                    VRNA__Cell_Phone__c,
                    VRNA__CustomerPriority__c,
                    VRNA__D_B_A__c,
                    VRNA__Date_Business_Started__c,
                    VRNA__Date_First_Policy_Written__c,
                    VRNA__Email__c,
                    VRNA__First_Name__c,
                    VRNA__Gender__c,
                    VRNA__Last_Name__c,
                    VRNA__MGA_Broker_Checkbox__c,
                    VRNA__Middle_Name__c,
                    VRNA__Next_Prospective_X_Date__c,
                    VRNA__Next_Renewal_Date__c,
                    VRNA__Next_Review_Date__c,
                    VRNA__Notes__c,
                    VRNA__Number_of_Vehicles__c,
                    VRNA__NumberofLocations__c,
                    VRNA__Occupation__c,
                    VRNA__Organization_Type__c,
                    VRNA__Prefix__c,
                    VRNA__Primary_EB_Producer__c,
                    VRNA__Primary_Producer__c,
                    VRNA__Referral_Source__c,
                    VRNA__Referred_By_Contact__c,
                    VRNA__Target_LOBs__c,
                    VRNA__Total_Cancelled_Non_Renewed_Policies__c,
                    VRNA__Total_In_Force_Benefits_Policies__c,
                    VRNA__Total_In_Force_CL_Policies__c,
                    VRNA__Total_In_Force_LOBs__c,
                    VRNA__Total_In_Force_PL_Policies__c,
                    VRNA__Total_Policies__c,
                    VRNA__Total_Prospective_Policies__c,
                    VRNA__UpsellOpportunity__c,
                    VRNA__Vendor_Type__c,
                    VRNA__House_Account__c,
                    Agency__c,
                    VRNA__Pop_up_Alert__c,
                    VRNA__Total_Claims_Paid__c,
                    VRNA__Record_Type_Name__c,
                    Branch__c,
                    Customer_Status__c,
                    Effective_Date__c,
                    Incumbent_Carrier__c,
                    Partner__c,
                    Language_Preference__c,
                    Account_Type__c,
                    Description__c,
                    Automated_Insured_Communication__c,
                    Successful_Winback__c,
                    Reason_for_Unsuccessful_Winback__c,
                    Eligible_Winback_Customer__c,
                    Branch_Phones__c,
                    Customer_Segmentation_Annual_Premium__c,
                    Customer_Segmentation_Cross_Sell_Count__c,
                    Customer_Segmentation_Life_Time_Value__c,
                    Customer_Segmentation_Policy_Density__c,
                    Customer_Tier__c
                FROM Account
                WHERE Id = :this.accountId
                LIMIT 1
            ];

            if (!accounts.isEmpty() && accounts[0] != null) {
                payload.addContextObject('account', accounts[0]);
            }
        } catch (Exception e) {
            Logger.error('Error adding account context: ' + e.getMessage());
        }
    }

    /**
     * @description Adds open tasks context to the payload.
     * @param payload The payload to add context to.
     */
    private void addOpenTasksContext(RI_AIEmailComposerPayload payload) {
        try {
            List<Task> openTasks = [
                SELECT
                    WhatId,
                    Subject,
                    ActivityDate,
                    Status,
                    Owner.Name,
                    Type,
                    VRNA__Enter_Notes__c,
                    Service_Request_Type__c,
                    Sub_Type__c,
                    Response_to_Insured__c,
                    Additional_Details__c
                FROM Task
                WHERE IsClosed = FALSE AND TaskSubtype = 'Task' AND WhatId = :this.policyId
            ];

            if (!openTasks.isEmpty()) {
                payload.addContextObject('tasks', openTasks);
            }
        } catch (Exception e) {
            Logger.error('Error adding open tasks context: ' + e.getMessage());
        }
    }

    /**
     * @description Adds call log context to the payload.
     * @param payload The payload to add context to.
     */
    private void addCallLogContext(RI_AIEmailComposerPayload payload) {
        try {
            Date sevenDaysAgo = Date.today().addDays(-7);
            List<Call_Log__c> callLogs = [
                SELECT
                    Direction__c,
                    Media_Type__c,
                    Agent_Names__c,
                    Agent_Notes__c,
                    CSAT_Score__c,
                    Channel_Id__c,
                    Customer_Name__c,
                    Customer_Number__c,
                    Interaction_Creation_Time__c,
                    Interaction_Finished_Time__c,
                    Interaction_Type__c,
                    Offer_Action__c,
                    Outcome__c,
                    Summary__c,
                    Resolution__c,
                    Call_Reason_Automated__c,
                    Duration_In_Seconds__c,
                    Call_Purpose__c,
                    Call_Status__c
                FROM Call_Log__c
                WHERE Policy__c = :this.policyId AND Interaction_Finished_Time__c >= :sevenDaysAgo
            ];

            if (!callLogs.isEmpty()) {
                payload.addContextObject('call_logs', callLogs);
            }
        } catch (Exception e) {
            Logger.error('Error adding call log context: ' + e.getMessage());
        }
    }

    /**
     * @description Adds email context to the payload.
     * @param payload The payload to add context to.
     */
    private void addEmailContext(RI_AIEmailComposerPayload payload) {
        try {
            Date sevenDaysAgo = Date.today().addDays(-7);
            List<EmailMessage> recentEmails = [
                SELECT
                    CreatedDate,
                    Subject,
                    TextBody,
                    FromAddress,
                    FromName,
                    ToAddress,
                    RelatedToId,
                    CcAddress,
                    FirstOpenedDate,
                    LastOpenedDate
                FROM EmailMessage
                WHERE RelatedToId = :this.policyId AND CreatedDate >= :sevenDaysAgo
            ];

            if (!recentEmails.isEmpty()) {
                payload.addContextObject('emails', recentEmails);
            }
        } catch (Exception e) {
            Logger.error('Error adding email context: ' + e.getMessage());
        }
    }

    /**
     * @description Adds SMS context to the payload.
     * @param payload The payload to add context to.
     */
    private void addSMSContext(RI_AIEmailComposerPayload payload) {
        try {
            Date sevenDaysAgo = Date.today().addDays(-7);
            List<Event> smsEvents = [
                SELECT Subject, Description, ActivityDate, Owner.Name
                FROM Event
                WHERE WhatId = :this.policyId AND Type = 'SMS' AND ActivityDate >= :sevenDaysAgo
            ];

            if (!smsEvents.isEmpty()) {
                payload.addContextObject('sms_events', smsEvents);
            }
        } catch (Exception e) {
            Logger.error('Error adding SMS context: ' + e.getMessage());
        }
    }
}
