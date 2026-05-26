/**
 * @description Reusable context builder for gathering Salesforce context data.
 * Can be used by multiple AI features that need similar context information.
 */
@SuppressWarnings('PMD.ApexCRUDViolation')
public with sharing class RI_ContextBuilder {
    // Constants
    private static final Integer DEFAULT_LIMIT = 50;
    private static final Integer DAYS_BACK = 7;
    private static final String SMS_EVENT_TYPE = 'SMS';
    private static final String TASK_SUBTYPE = 'Task';

    // Instance variables
    private final Date sevenDaysAgo;

    private Id accountId;
    private Set<Id> policyIds;
    private Set<Id> allRelatedIds;

    // Context data - using lazy loading
    private Account accountData;
    private List<VRNA__Policy__c> policyData;
    private List<Call_Log__c> callLogData;
    private List<Task> openTasksData;
    private List<EmailMessage> emailData;
    private List<Event> smsData;

    /**
     * @description Constructor for the context builder.
     * @param recordId The ID of the record (Account, Policy, or Task).
     */
    public RI_ContextBuilder(String recordId) {
        this.sevenDaysAgo = Date.today().addDays(-DAYS_BACK);

        initializeContext(recordId);
    }

    /**
     * @description Initializes the context based on the record ID - simplified.
     * @param recordId The ID of the record (Account, Policy, or Task).
     */
    private void initializeContext(String recordId) {
        try {
            // Failsafe check for null or blank recordId
            if (String.isBlank(recordId)) {
                Logger.error('ContextBuilder: recordId is null or blank, initializing with empty context');
                return;
            }

            Id recordIdAsId = (Id) recordId;
            String recordType = recordIdAsId.getSObjectType().getDescribe().getName();

            switch on recordType {
                when 'Account' {
                    initializeFromAccount(recordIdAsId);
                }
                when 'VRNA__Policy__c' {
                    initializeFromPolicy(recordIdAsId);
                }
                when 'Task' {
                    initializeFromTask(recordIdAsId);
                }
            }
        } catch (Exception e) {
            Logger.error('ContextBuilder: Error initializing context: ' + e.getMessage());
            // Initialize with empty context to prevent null pointer exceptions
        }
    }

    private void initializeFromAccount(Id accountId) {
        try {
            this.accountId = accountId;
            this.policyIds = getPolicyIdsForAccount(accountId);
            this.allRelatedIds = new Set<Id>{ accountId };
            this.allRelatedIds.addAll(this.policyIds);
        } catch (Exception e) {
            Logger.error('ContextBuilder: Error initializing from account: ' + e.getMessage());
            // Initialize with empty context
            this.accountId = accountId;
            this.policyIds = new Set<Id>();
            this.allRelatedIds = new Set<Id>{ accountId };
        }
    }

    private void initializeFromPolicy(Id policyId) {
        try {
            VRNA__Policy__c policy = getAccountForPolicy(policyId);
            this.accountId = policy.VRNA__Account__c;
            this.policyIds = new Set<Id>{ policyId };
            this.allRelatedIds = this.policyIds;
        } catch (Exception e) {
            Logger.error('ContextBuilder: Error initializing from policy: ' + e.getMessage());
            // Initialize with empty context
            this.policyIds = new Set<Id>{ policyId };
            this.allRelatedIds = this.policyIds;
        }
    }

    private void initializeFromTask(Id taskId) {
        try {
            Task task = getRelatedRecordForTask(taskId);

            if (task.WhatId != null) {
                String whatIdType = task.WhatId.getSObjectType().getDescribe().getName();
                initializeFromRelatedRecord(task.WhatId, whatIdType);
            } else {
                Logger.error('ContextBuilder: Task has no WhatId, initializing with empty context');
            }
        } catch (Exception e) {
            Logger.error('ContextBuilder: Error initializing from task: ' + e.getMessage());
            // Initialize with empty context
        }
    }

    /**
     * @description Gets a task with its related record information.
     * @param taskId The task ID.
     * @return Task The task with related record.
     */
    private Task getRelatedRecordForTask(Id taskId) {
        return [SELECT Id, WhatId FROM Task WHERE Id = :taskId LIMIT 1];
    }

    /**
     * @description Initializes the context based on the related record ID and record type.
     * @param relatedRecordId The ID of the related record (Account or Policy).
     * @param recordType The type of the related record (Account or Policy).
     */
    private void initializeFromRelatedRecord(Id relatedRecordId, String recordType) {
        switch on recordType {
            when 'Account' {
                this.accountId = relatedRecordId;
                this.policyIds = getPolicyIdsForAccount(relatedRecordId);
                this.allRelatedIds = new Set<Id>{ relatedRecordId };
                this.allRelatedIds.addAll(this.policyIds);
            }
            when 'VRNA__Policy__c' {
                VRNA__Policy__c policy = getAccountForPolicy(relatedRecordId);
                this.accountId = policy.VRNA__Account__c;
                this.policyIds = new Set<Id>{ relatedRecordId };
                this.allRelatedIds = this.policyIds;
            }
        }
    }

    /**
     * @description Gets policy IDs for an account.
     * @param accountId The account ID.
     * @return Set<Id> Set of policy IDs.
     */
    private Set<Id> getPolicyIdsForAccount(Id accountId) {
        try {
            List<VRNA__Policy__c> policies = [SELECT Id FROM VRNA__Policy__c WHERE VRNA__Account__c = :accountId];
            Set<Id> policyIds = new Set<Id>();
            for (VRNA__Policy__c policy : policies) {
                policyIds.add(policy.Id);
            }
            return policyIds;
        } catch (Exception e) {
            Logger.error('ContextBuilder: Error getting policy IDs for account: ' + e.getMessage());
            return new Set<Id>();
        }
    }

    /**
     * @description Gets a policy with its account information.
     * @param policyId The policy ID.
     * @return VRNA__Policy__c The policy with account.
     */
    private VRNA__Policy__c getAccountForPolicy(Id policyId) {
        try {
            return [SELECT Id, VRNA__Account__c FROM VRNA__Policy__c WHERE Id = :policyId LIMIT 1];
        } catch (Exception e) {
            Logger.error('ContextBuilder: Error getting account for policy: ' + e.getMessage());
            throw e; // Re-throw as this is critical for policy initialization
        }
    }

    /**
     * @description Builds all context data.
     */
    public void buildContext() {
        try {
            this.accountData = getAccountData();
            this.policyData = getPolicyData();
            this.callLogData = getCallLogData();
            this.openTasksData = getOpenTasksData();
            this.emailData = getEmailData();
            this.smsData = getSMSData();
        } catch (Exception e) {
            Logger.error('ContextBuilder: Error building context: ' + e.getMessage());
            // Initialize with empty data to prevent null pointer exceptions
            this.accountData = null;
            this.policyData = null;
            this.callLogData = null;
            this.openTasksData = null;
            this.emailData = null;
            this.smsData = null;
        }
    }

    /**
     * @description Gets account data.
     * @return Account The account data.
     */
    public Account getAccountData() {
        try {
            if (this.accountId == null) {
                return null;
            }
            List<Account> accounts = [
                SELECT
                    Id,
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
                    Partner__r.Name,
                    Language_Preference__c,
                    Account_Type__c,
                    Description__c,
                    Automated_Insured_Communication__c,
                    Successful_Winback__c,
                    Reason_for_Unsuccessful_Winback__c,
                    Eligible_Winback_Customer__c,
                    Branch_Phones__c
                FROM Account
                WHERE Id = :this.accountId
                LIMIT 1
            ];
            return accounts.isEmpty() ? null : accounts[0];
        } catch (Exception e) {
            Logger.error('ContextBuilder: Error getting account data: ' + e.getMessage());
            return null;
        }
    }

    /**
     * @description Gets policy data.
     * @return List<VRNA__Policy__c> The policy data.
     */
    public List<VRNA__Policy__c> getPolicyData() {
        return [
            SELECT
                Id,
                VRNA__Account_Manager__r.Name,
                VRNA__Account__c,
                VRNA__Agency__c,
                VRNA__Billing_Company__r.Name,
                VRNA__Billing_Frequency__c,
                VRNA__Billing_Type__c,
                VRNA__Branch__c,
                VRNA__Date_First_Written__c,
                VRNA__Date_Sold__c,
                VRNA__Department__c,
                VRNA__Effective_Date__c,
                VRNA__Expiration_Date__c,
                VRNA__Financing_Company__r.Name,
                VRNA__House__c,
                VRNA__Initial_Premium_Amount__c,
                VRNA__Issuing_Carrier__r.Name,
                VRNA__Next_X_Date__c,
                VRNA__Package_Type__c,
                VRNA__Policy_Issuing_State_picklist__c,
                VRNA__Policy_Number__c,
                VRNA__Policy_Type__c,
                VRNA__Primary_Producer__r.Name,
                VRNA__Prior_Carrier__c,
                VRNA__Prior_Expired_Policy__r.Name,
                VRNA__Status__c,
                VRNA__Sub_Producer__r.Name,
                VRNA__Superseded_By__r.Name,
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
                Customer_Service_Representative__r.Name,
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
            WHERE Id IN :policyIds
        ];
    }

    /**
     * @description Gets call log data for the last 7 days.
     * @return List<Call_Log__c> The call log data.
     */
    public List<Call_Log__c> getCallLogData() {
        Set<Id> callLogIds = getCallLogIds();
        return [
            SELECT
                Id,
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
            WHERE Id IN :callLogIds AND Interaction_Creation_Time__c >= :sevenDaysAgo
            ORDER BY Interaction_Creation_Time__c DESC
            LIMIT 50
        ];
    }

    /**
     * @description Gets open tasks data.
     * @return List<Task> The open tasks data.
     */
    public List<Task> getOpenTasksData() {
        return [
            SELECT
                Id,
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
            WHERE WhatId IN :allRelatedIds AND IsClosed = FALSE AND TaskSubtype = 'Task'
            ORDER BY ActivityDate ASC, Priority DESC
            LIMIT 50
        ];
    }

    /**
     * @description Gets email data for the last 7 days.
     * @return List<EmailMessage> The email data.
     */
    public List<EmailMessage> getEmailData() {
        return [
            SELECT
                Id,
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
            WHERE RelatedToId IN :allRelatedIds AND CreatedDate >= :sevenDaysAgo
            ORDER BY CreatedDate DESC
            LIMIT 50
        ];
    }

    /**
     * @description Gets SMS data for the last 7 days.
     * @return List<Event> The SMS data.
     */
    public List<Event> getSMSData() {
        return [
            SELECT Id, Subject, Description, ActivityDate, Owner.Name
            FROM Event
            WHERE WhatId IN :allRelatedIds AND Type = 'SMS' AND ActivityDate >= :sevenDaysAgo
            ORDER BY ActivityDate DESC
            LIMIT 50
        ];
    }

    /**
     * @description Gets call log IDs for the account.
     * @return Set<Id> The call log IDs.
     */
    private Set<Id> getCallLogIds() {
        Set<Id> callLogIds = new Set<Id>();
        for (Call_Log_Junction__c callLogJunction : [
            SELECT Call_Log__c
            FROM Call_Log_Junction__c
            WHERE Account__c = :accountId
        ]) {
            callLogIds.add(callLogJunction.Call_Log__c);
        }
        return callLogIds;
    }

    // ========================================
    // PUBLIC GETTER METHODS
    // ========================================

    /**
     * @description Checks if account data exists.
     * @return Boolean True if account data exists.
     */
    public Boolean hasAccountData() {
        return this.accountData != null;
    }

    /**
     * @description Checks if policy data exists.
     * @return Boolean True if policy data exists.
     */
    public Boolean hasPolicyData() {
        return this.policyData != null && !this.policyData.isEmpty();
    }

    /**
     * @description Checks if call log data exists.
     * @return Boolean True if call log data exists.
     */
    public Boolean hasCallLogData() {
        return this.callLogData != null && !this.callLogData.isEmpty();
    }

    /**
     * @description Checks if open tasks data exists.
     * @return Boolean True if open tasks data exists.
     */
    public Boolean hasOpenTasksData() {
        return this.openTasksData != null && !this.openTasksData.isEmpty();
    }

    /**
     * @description Checks if task data exists (alias for hasOpenTasksData).
     * @return Boolean True if task data exists.
     */
    public Boolean hasTaskData() {
        return hasOpenTasksData();
    }

    /**
     * @description Checks if email data exists.
     * @return Boolean True if email data exists.
     */
    public Boolean hasEmailData() {
        return this.emailData != null && !this.emailData.isEmpty();
    }

    /**
     * @description Checks if SMS data exists.
     * @return Boolean True if SMS data exists.
     */
    public Boolean hasSMSData() {
        return this.smsData != null && !this.smsData.isEmpty();
    }
}
