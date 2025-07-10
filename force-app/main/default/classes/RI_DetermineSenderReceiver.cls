/**
 * @description Utility class to determine sender and receiver eligibility for automated email/SMS based on Policy.
 * @author Sumee
 */
public without sharing class RI_DetermineSenderReceiver {
    /**
     * @description Result object containing receiver eligibility and final sender user.
     */
    public class Result {
        public Boolean isReceiverAllowed;
        public User finalSenderUser;
    }

    /**
     * @description Determines sender and receiver eligibility for a given Policy Id.
     * @param policyId The Id of the Policy record.
     * @return Result object with eligibility and sender user.
     * @throws IllegalArgumentException if policyId is null.
     * @throws SecurityException if CRUD permissions are missing.
     */
    public Result determineSenderReceiver(Id policyId) {
        if (policyId == null) {
            throw new IllegalArgumentException('PolicyId cannot be null');
        }

        // Validate CRUD permissions
        validateCRUDPermissions();

        // Fetch Policy Record
        VRNA__Policy__c policyRecord = fetchPolicyRecord(policyId);

        if (policyRecord == null) {
            throw new IllegalArgumentException('PolicyRecord not found for the given Id');
        }

        Result result = new Result();

        // Fetch the Primary Producer's Employee Account Details
        Account primaryProducerAccount = fetchPrimaryProducerAccount(policyRecord);

        // Determine Receiver Eligibility
        result.isReceiverAllowed = determineReceiverEligibility(policyRecord, primaryProducerAccount);

        if (!result.isReceiverAllowed) {
            result.finalSenderUser = null;
            return result;
        }

        // Determine Sender
        result.finalSenderUser = determineSenderUser(policyRecord, primaryProducerAccount);

        return result;
    }

    /**
     * @description Validates CRUD permissions for all required objects.
     * @throws SecurityException if CRUD permissions are missing.
     */
    private void validateCRUDPermissions() {
        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            throw new SecurityException('Insufficient permissions to access Policy records');
        }
        if (!Schema.sObjectType.Account.isAccessible()) {
            throw new SecurityException('Insufficient permissions to access Account records');
        }
        if (!Schema.sObjectType.User.isAccessible()) {
            throw new SecurityException('Insufficient permissions to access User records');
        }
    }

    /**
     * @description Fetches the Policy record by Id.
     * @param policyId The Id of the Policy record.
     * @return The Policy record.
     */
    private VRNA__Policy__c fetchPolicyRecord(Id policyId) {
        return [
            SELECT
                Id,
                VRNA__House__c,
                VRNA__Account_Manager__c,
                VRNA__Primary_Producer__c,
                VRNA__Account__r.Automated_Insured_Communication__c,
                Related_Branch__r.Insured_Communication__c
            FROM VRNA__Policy__c
            WHERE Id = :policyId
            LIMIT 1
        ];
    }

    /**
     * @description Fetches the Primary Producer's Employee Account Details.
     * @param policyRecord The Policy record.
     * @return The Primary Producer's Account record.
     */
    private Account fetchPrimaryProducerAccount(VRNA__Policy__c policyRecord) {
        Id employeeUserId = getEmployeeVsUserId(policyRecord);
        return [
            SELECT Id, Is_Self_Service_Producer__c, Automated_Insured_Communication__c
            FROM Account
            WHERE VRNA__Producers_User_Record__c = :employeeUserId AND Type = 'Employee'
            LIMIT 1
        ];
    }

    /**
     * @description Determines receiver eligibility based on Policy and Account settings.
     * @param policyRecord The Policy record.
     * @param primaryProducerAccount The Primary Producer's Account record.
     * @return True if receiver is allowed, false otherwise.
     */
    private Boolean determineReceiverEligibility(VRNA__Policy__c policyRecord, Account primaryProducerAccount) {
        return (primaryProducerAccount.Automated_Insured_Communication__c == true &&
        policyRecord.VRNA__Account__r.Automated_Insured_Communication__c == true &&
        policyRecord.Related_Branch__r.Insured_Communication__c == true);
    }

    /**
     * @description Determines the sender user based on Policy type and Producer settings.
     * @param policyRecord The Policy record.
     * @param primaryProducerAccount The Primary Producer's Account record.
     * @return The User record to be used as sender.
     */
    private User determineSenderUser(VRNA__Policy__c policyRecord, Account primaryProducerAccount) {
        if (policyRecord.VRNA__House__c) {
            // If House Policy, use Account Manager as sender
            return getUserDetails(policyRecord.VRNA__Account_Manager__c);
        } else if (primaryProducerAccount.Is_Self_Service_Producer__c == true) {
            // If Self-Service Producer, use Primary Producer as sender
            return getUserDetails(policyRecord.VRNA__Primary_Producer__c);
        } else {
            // Default to Account Manager as sender
            return getUserDetails(policyRecord.VRNA__Account_Manager__c);
        }
    }

    /**
     * @description Gets the User Id of the Employee based on the Policy record.
     * @param policyRecord The Policy record to check.
     * @return The Id of the Employee User.
     */
    private Id getEmployeeVsUserId(VRNA__Policy__c policyRecord) {
        if (policyRecord.VRNA__House__c) {
            return policyRecord.VRNA__Account_Manager__c;
        } else {
            return policyRecord.VRNA__Primary_Producer__c;
        }
    }

    /**
     * @description Gets the User details based on the User Id.
     * @param userId The Id of the User to get details for.
     * @return The User details.
     */
    private User getUserDetails(Id userId) {
        if (userId == null) {
            return null;
        }

        return [
            SELECT Id, Name, Email
            FROM User
            WHERE Id = :userId
            LIMIT 1
        ];
    }
}
