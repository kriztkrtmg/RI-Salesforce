/**
 * @description Service class for handling Underwriting Submission creation.
 * Extracted from RI_SubmitToUnderwriterController to reduce complexity.
 */
@SuppressWarnings('PMD.ExcessiveParameterList')
public with sharing class RI_SubmissionService {
    /**
     * @description Creates a new Underwriting_Submission__c record.
     * @param request The submission request containing all necessary data.
     * @return The ID of the created submission record.
     */
    public static Id createSubmission(SubmissionRequest request) {
        if (request == null || request.policy == null || request.data == null) {
            throw new RI_SubmitToUnderwriterException('Invalid request: policy and data are required');
        }

        validateCreateAccess();

        try {
            User user = fetchCurrentUser();
            Id queueId = fetchUnderwritersQueueId();

            if (request.policy.VRNA__Account__c != null) {
                updateAccount(request.data, request.policy.VRNA__Account__c);
            }
            updatePolicy(request.policy, request.data);
            createRiskLocationRecords(request.policy, request.data);

            SubmissionData submissionData = createSubmissionData(request.policy, request.data, user, queueId);
            return createSubmissionRecord(submissionData);
        } catch (Exception e) {
            throw new RI_SubmitToUnderwriterException(e.getMessage());
        }
    }

    /**
     * @description Validates create access permissions.
     */
    private static void validateCreateAccess() {
        if (
            !Schema.sObjectType.Underwriting_Submission__c.isCreateable() ||
            !Schema.sObjectType.Group.isAccessible() ||
            !Schema.sObjectType.Account.isUpdateable() ||
            !Schema.sObjectType.User.isAccessible() ||
            !Schema.sObjectType.VRNA__Policy__c.isUpdateable() ||
            !Schema.sObjectType.Property__c.isCreateable() ||
            !Schema.sObjectType.VRNA__PL_Schedule__c.isCreateable()
        ) {
            throw new RI_SubmitToUnderwriterException('Insufficient access to create Underwriting Submission');
        }
    }

    /**
     * @description Fetches the current user.
     * @return User record.
     */
    private static User fetchCurrentUser() {
        return [SELECT Id, Name, Email, Phone FROM User WHERE Id = :UserInfo.getUserId() LIMIT 1];
    }

    /**
     * @description Fetches the underwriters queue ID.
     * @return Queue ID.
     */
    private static Id fetchUnderwritersQueueId() {
        return [
            SELECT Id
            FROM Group
            WHERE DeveloperName = 'RNG_Underwriters_Queue' AND Type = 'Queue'
            LIMIT 1
        ]
        .Id;
    }

    /**
     * @description Updates the policy record.
     * @param policy The policy record to update.
     * @param data The data map.
     */
    private static void updatePolicy(VRNA__Policy__c policy, Map<String, Object> data) {
        Decimal targetPremium = (Decimal) data.get('targetPremium');
        policy.VRNA__Target_Premium__c = targetPremium;
        policy.VRNA__Status__c = 'Submission to Underwriters';
        update policy;
    }

    /**
     * @description Creates the submission record.
     * @param submissionData The submission data object.
     * @return The ID of the created submission record.
     */
    private static Id createSubmissionRecord(SubmissionData submissionData) {
        Underwriting_Submission__c underwriterSubmission = new Underwriting_Submission__c(
            Policy__c = submissionData.policyId,
            Submission_Reason__c = submissionData.submissionReason,
            Coverage_and_Limits_Details__c = submissionData.coverageLimits,
            Account__c = submissionData.accountId,
            Status__c = 'Unclaimed',
            Submitted_By__c = submissionData.userId,
            Email__c = submissionData.userEmail,
            Phone__c = submissionData.userPhone,
            OwnerId = submissionData.queueId
        );
        insert underwriterSubmission;
        return underwriterSubmission.Id;
    }

    /**
     * @description Creates submission data from policy, data, user, and queue ID.
     * @param policy The policy record.
     * @param data The data map.
     * @param user The user record.
     * @param queueId The queue ID.
     * @return SubmissionData object.
     */
    private static SubmissionData createSubmissionData(
        VRNA__Policy__c policy,
        Map<String, Object> data,
        User user,
        Id queueId
    ) {
        return new SubmissionData(policy, data, user, queueId);
    }

    /**
     * @description Updates the Account record with the underwriter's inputs.
     * @param data The data to persist.
     * @param accountId The Id of the Account record to update.
     */
    public static void updateAccount(Map<String, Object> data, Id accountId) {
        validateAccountUpdateAccess();

        Account account = buildAccountFromData(data, accountId);
        updateAccountWithTriggerBypass(account);
    }

    /**
     * @description Validates account update access.
     */
    private static void validateAccountUpdateAccess() {
        if (!Schema.sObjectType.Account.isUpdateable()) {
            throw new RI_SubmitToUnderwriterException('Insufficient access to update Account');
        }
    }

    /**
     * @description Builds account from data.
     * @param data The data map.
     * @param accountId The account ID.
     * @return Account record.
     */
    private static Account buildAccountFromData(Map<String, Object> data, Id accountId) {
        AccountData accountData = extractAccountData(data);

        return new Account(
            Id = accountId,
            VRNA__Number_of_Employees__c = accountData.numberOfEmployees,
            AnnualRevenue = accountData.annualRevenue,
            VRNA__Estimated_Payroll__c = accountData.estimatedPayroll,
            Experience__c = accountData.yearsOfExperience,
            VRNA__D_B_A__c = accountData.dba,
            VRNA__Federal_TaxID__c = accountData.federalTaxID,
            VRNA__NumberofLocations__c = accountData.numberOfLocations,
            VRNA__Date_Business_Started__c = accountData.dateBusinessStarted
        );
    }

    /**
     * @description Extracts account data from the input map.
     * @param data The input data map.
     * @return AccountData object with extracted values.
     */
    private static AccountData extractAccountData(Map<String, Object> data) {
        return new AccountData(data);
    }

    /**
     * @description Updates account with trigger bypass.
     * @param account The account to update.
     */
    private static void updateAccountWithTriggerBypass(Account account) {
        TF_TriggerHandlerBase.bypass('TF_AccountTriggerHandler');
        try {
            update account;
        } catch (Exception e) {
            throw new RI_SubmitToUnderwriterException(e.getMessage());
        } finally {
            TF_TriggerHandlerBase.clearBypass('TF_AccountTriggerHandler');
        }
    }

    /**
     * @description Creates Schedule records for risk locations.
     * @param policy The policy record.
     * @param data The data map containing risk locations.
     */
    private static void createRiskLocationRecords(VRNA__Policy__c policy, Map<String, Object> data) {
        if (policy == null || data == null) {
            return;
        }

        Object riskLocationsObj = data.get('riskLocations');
        if (riskLocationsObj == null) {
            return;
        }

        List<Object> riskLocations = getRiskLocationsList(riskLocationsObj);
        if (riskLocations.isEmpty()) {
            return;
        }

        Id premisesRecordTypeId = getPremisesRecordTypeId();
        List<VRNA__Schedule__c> schedulesToInsert = createScheduleRecords(riskLocations, policy, premisesRecordTypeId);

        if (!schedulesToInsert.isEmpty()) {
            insert schedulesToInsert;
        }
    }

    /**
     * @description Gets the list of risk locations from the data object.
     * @param riskLocationsObj The risk locations object.
     * @return List of risk location objects.
     */
    private static List<Object> getRiskLocationsList(Object riskLocationsObj) {
        List<Object> riskLocations = new List<Object>();
        if (riskLocationsObj instanceof List<Object>) {
            riskLocations = (List<Object>) riskLocationsObj;
        } else {
            riskLocations.add(riskLocationsObj);
        }
        return riskLocations;
    }

    /**
     * @description Gets the Premises record type ID.
     * @return The Premises record type ID.
     */
    private static Id getPremisesRecordTypeId() {
        if (!Schema.sObjectType.VRNA__Schedule__c.isCreateable()) {
            throw new RI_SubmitToUnderwriterException('Insufficient access to create Schedule records');
        }

        Map<String, Schema.RecordTypeInfo> recordTypeMap = Schema.sObjectType.VRNA__Schedule__c.getRecordTypeInfosByName();
        if (!recordTypeMap.containsKey('Premises')) {
            throw new RI_SubmitToUnderwriterException('Premises record type not found for VRNA__Schedule__c');
        }
        return recordTypeMap.get('Premises').getRecordTypeId();
    }

    /**
     * @description Creates Schedule records from risk location data.
     * @param riskLocations List of risk location objects.
     * @param policy The policy record.
     * @param premisesRecordTypeId The Premises record type ID.
     * @return List of Schedule records to insert.
     */
    private static List<VRNA__Schedule__c> createScheduleRecords(
        List<Object> riskLocations,
        VRNA__Policy__c policy,
        Id premisesRecordTypeId
    ) {
        List<VRNA__Schedule__c> schedulesToInsert = new List<VRNA__Schedule__c>();

        for (Object locationObj : riskLocations) {
            Map<String, Object> location = convertLocationToMap(locationObj);
            VRNA__Schedule__c schedule = createScheduleRecord(location, policy, premisesRecordTypeId);
            schedulesToInsert.add(schedule);
        }

        return schedulesToInsert;
    }

    /**
     * @description Converts a location object to a map.
     * @param locationObj The location object to convert.
     * @return Map of location data.
     */
    private static Map<String, Object> convertLocationToMap(Object locationObj) {
        Map<String, Object> location = new Map<String, Object>();
        if (locationObj instanceof Map<String, Object>) {
            location = (Map<String, Object>) locationObj;
        } else if (locationObj instanceof Map<Object, Object>) {
            Map<Object, Object> tempMap = (Map<Object, Object>) locationObj;
            for (Object key : tempMap.keySet()) {
                location.put(String.valueOf(key), tempMap.get(key));
            }
        }
        return location;
    }

    /**
     * @description Creates a Schedule record from location data.
     * @param location Map of location data.
     * @param policy The policy record.
     * @param premisesRecordTypeId The Premises record type ID.
     * @return Schedule record.
     */
    private static VRNA__Schedule__c createScheduleRecord(
        Map<String, Object> location,
        VRNA__Policy__c policy,
        Id premisesRecordTypeId
    ) {
        VRNA__Schedule__c schedule = new VRNA__Schedule__c();
        schedule.RecordTypeId = premisesRecordTypeId;
        schedule.VRNA__Policy__c = policy.Id;
        schedule.VRNA__Account__c = policy.VRNA__Account__c;
        schedule.VRNA__Address_Line_1__c = getStringValue(location.get('street'));
        schedule.VRNA__City__c = getStringValue(location.get('city'));
        schedule.VRNA__State__c = getStringValue(location.get('state'));
        schedule.VRNA__Country__c = getStringValue(location.get('country'));
        schedule.VRNA__Postal_Code__c = getStringValue(location.get('postalCode'));
        schedule.VRNA__Full_Name__c = buildFullAddress(location);
        return schedule;
    }

    /**
     * @description Builds the full address string from location data.
     * @param location Map of location data.
     * @return Full address string.
     */
    private static String buildFullAddress(Map<String, Object> location) {
        return getStringValue(location.get('street')) +
            ', ' +
            getStringValue(location.get('city')) +
            ', ' +
            getStringValue(location.get('state')) +
            ' ' +
            getStringValue(location.get('postalCode')) +
            ', ' +
            getStringValue(location.get('country'));
    }

    /**
     * @description Helper method to safely convert Object to String
     * @param obj The object to convert
     * @return String value or empty string if null
     */
    private static String getStringValue(Object obj) {
        if (obj == null) {
            return '';
        }
        return String.valueOf(obj);
    }

    /**
     * @description Request object for submission creation.
     */
    public class SubmissionRequest {
        public VRNA__Policy__c policy;
        public Map<String, Object> data;

        /**
         * @description Constructor for SubmissionRequest.
         * @param policy The policy record.
         * @param data The data map.
         */
        public SubmissionRequest(VRNA__Policy__c policy, Map<String, Object> data) {
            this.policy = policy;
            this.data = data;
        }
    }

    /**
     * @description Data transfer object for submission creation.
     */
    private class SubmissionData {
        public Id policyId;
        public String submissionReason;
        public String coverageLimits;
        public Id accountId;
        public Id userId;
        public String userEmail;
        public String userPhone;
        public Id queueId;

        /**
         * @description Constructor for SubmissionData.
         * @param policy The policy record.
         * @param data The data map.
         * @param user The user record.
         * @param queueId The queue ID.
         */
        public SubmissionData(VRNA__Policy__c policy, Map<String, Object> data, User user, Id queueId) {
            this.policyId = policy.Id;
            this.submissionReason = (String) data.get('submissionReason');
            this.coverageLimits = (String) data.get('coverageLimits');
            this.accountId = policy.VRNA__Account__c;
            this.userId = user.Id;
            this.userEmail = user.Email;
            this.userPhone = user.Phone;
            this.queueId = queueId;
        }
    }

    /**
     * @description Data transfer object for account data.
     */
    private class AccountData {
        public Integer numberOfEmployees;
        public Decimal annualRevenue;
        public Decimal estimatedPayroll;
        public String yearsOfExperience;
        public Integer numberOfLocations;
        public String dba;
        public Date dateBusinessStarted;
        public String federalTaxID;

        /**
         * @description Constructor for AccountData.
         * @param data The data map containing account information.
         */
        public AccountData(Map<String, Object> data) {
            Decimal numberOfEmployees = RI_DataParser.parseDecimal(data.get('numberOfEmployees'));
            Decimal annualRevenue = RI_DataParser.parseDecimal(data.get('annualRevenue'));
            Decimal estimatedPayroll = RI_DataParser.parseDecimal(data.get('estimatedPayroll'));
            String yearsOfExperience = (String) data.get('yearsOfExperience');
            Decimal numberOfLocations = RI_DataParser.parseDecimal(data.get('numberOfLocations'));
            String dba = (String) data.get('dba');
            Date dateBusinessStarted = RI_DataParser.parseDateBusinessStarted(data.get('dateBusinessStarted'));
            String federalTaxID = (String) data.get('federalTaxID');

            this.numberOfEmployees = numberOfEmployees == null ? null : numberOfEmployees.intValue();
            this.annualRevenue = annualRevenue;
            this.estimatedPayroll = estimatedPayroll;
            this.yearsOfExperience = yearsOfExperience;
            this.numberOfLocations = numberOfLocations == null ? null : numberOfLocations.intValue();
            this.dba = dba;
            this.dateBusinessStarted = dateBusinessStarted;
            this.federalTaxID = federalTaxID;
        }
    }

    /**
     * @description Exception class for Submission Service.
     */
    public class RI_SubmitToUnderwriterException extends Exception {
    }
}
