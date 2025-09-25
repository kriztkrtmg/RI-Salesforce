/**
 * @description Test utility class for underwriting-related test data creation
 * @author Sumee
 * @date 2025-09-04
 */
@SuppressWarnings('PMD.ExcessiveParameterList')
@IsTest
public with sharing class RI_UnderwritingTestUtility {
    /**
     * @description Creates an underwriting submission record for testing
     * @param policyId The ID of the policy
     * @param email The email address (optional)
     * @param phone The phone number (optional)
     * @param submittedById The ID of the user who submitted (optional)
     * @return Underwriting_Submission__c The created underwriting submission record
     */
    @TestVisible
    static Underwriting_Submission__c createUnderwritingSubmission(
        Id policyId,
        String email,
        String phone,
        Id submittedById
    ) {
        Underwriting_Submission__c submission = new Underwriting_Submission__c();
        submission.Policy__c = policyId;
        submission.Claimed__c = true; // Set claimed to true to avoid validation rule
        submission.Status__c = 'Reviewing'; // Set status to avoid validation issues
        submission.Submission_Reason__c = 'Agent Needs Guidance';
        submission.Coverage_and_Limits_Details__c = 'Test coverage and limits';

        if (String.isNotBlank(email)) {
            submission.Email__c = email;
        }
        if (String.isNotBlank(phone)) {
            submission.Phone__c = phone;
        }
        if (submittedById != null) {
            submission.Submitted_By__c = submittedById;
        }

        return submission;
    }

    /**
     * @description Creates an underwriting submission record with minimal required fields
     * @param policyId The ID of the policy
     * @return Underwriting_Submission__c The created underwriting submission record
     */
    @TestVisible
    static Underwriting_Submission__c createUnderwritingSubmission(Id policyId) {
        return createUnderwritingSubmission(policyId, null, null, null);
    }

    /**
     * @description Creates an underwriting submission record with email and phone
     * @param policyId The ID of the policy
     * @param email The email address
     * @param phone The phone number
     * @return Underwriting_Submission__c The created underwriting submission record
     */
    @TestVisible
    static Underwriting_Submission__c createUnderwritingSubmission(Id policyId, String email, String phone) {
        return createUnderwritingSubmission(policyId, email, phone, null);
    }

    /**
     * @description Creates an underwriting submission record with submitted user
     * @param policyId The ID of the policy
     * @param submittedById The ID of the user who submitted
     * @return Underwriting_Submission__c The created underwriting submission record
     */
    @TestVisible
    static Underwriting_Submission__c createUnderwritingSubmissionWithUser(Id policyId, Id submittedById) {
        return createUnderwritingSubmission(policyId, null, null, submittedById);
    }

    /**
     * @description Creates an underwriting submission record with custom status and owner
     * @param policyId The ID of the policy
     * @param status The status of the submission
     * @param ownerId The owner ID of the submission
     * @param claimed Whether the submission is claimed
     * @return Underwriting_Submission__c The created underwriting submission record
     */
    @TestVisible
    static Underwriting_Submission__c createUnderwritingSubmissionWithStatusAndOwner(
        Id policyId,
        String status,
        Id ownerId,
        Boolean claimed
    ) {
        Underwriting_Submission__c submission = new Underwriting_Submission__c();
        submission.Policy__c = policyId;
        submission.Status__c = status;
        submission.OwnerId = ownerId;
        submission.Claimed__c = claimed;
        submission.Submission_Reason__c = 'Agent Needs Guidance';
        submission.Coverage_and_Limits_Details__c = 'Test coverage and limits';
        return submission;
    }

    /**
     * @description Creates an underwriting submission record with custom status
     * @param policyId The ID of the policy
     * @param status The status of the submission
     * @return Underwriting_Submission__c The created underwriting submission record
     */
    @TestVisible
    static Underwriting_Submission__c createUnderwritingSubmissionWithStatus(Id policyId, String status) {
        Underwriting_Submission__c submission = new Underwriting_Submission__c();
        submission.Policy__c = policyId;
        submission.Status__c = status;
        submission.Claimed__c = true; // Default to claimed to avoid validation issues
        submission.Submission_Reason__c = 'Agent Needs Guidance';
        submission.Coverage_and_Limits_Details__c = 'Test coverage and limits';
        return submission;
    }

    /**
     * @description Creates a VRNA__Schedule__c record for testing
     * @param policyId The ID of the policy
     * @param accountId The ID of the account
     * @param premisesRecordTypeId The record type ID for Premises
     * @param addressLine1 The address line 1
     * @param city The city
     * @param state The state
     * @param postalCode The postal code
     * @param country The country
     * @param fullName The full address name (optional)
     * @return VRNA__Schedule__c The created schedule record
     */
    @TestVisible
    static VRNA__Schedule__c createSchedule(
        Id policyId,
        Id accountId,
        Id premisesRecordTypeId,
        String addressLine1,
        String city,
        String state,
        String postalCode,
        String country,
        String fullName
    ) {
        VRNA__Schedule__c schedule = new VRNA__Schedule__c();
        schedule.VRNA__Policy__c = policyId;
        schedule.RecordTypeId = premisesRecordTypeId;
        schedule.VRNA__Address_Line_1__c = addressLine1;
        schedule.VRNA__City__c = city;
        schedule.VRNA__State__c = state;
        schedule.VRNA__Postal_Code__c = postalCode;
        schedule.VRNA__Country__c = country;
        schedule.VRNA__Account__c = accountId;
        schedule.VRNA__Full_Name__c = fullName;
        return schedule;
    }

    /**
     * @description Creates a VRNA__Schedule__c record with minimal required fields
     * @param policyId The ID of the policy
     * @param accountId The ID of the account
     * @param premisesRecordTypeId The record type ID for Premises
     * @return VRNA__Schedule__c The created schedule record
     */
    @TestVisible
    static VRNA__Schedule__c createSchedule(Id policyId, Id accountId, Id premisesRecordTypeId) {
        return createSchedule(
            policyId,
            accountId,
            premisesRecordTypeId,
            'Test Street',
            'Test City',
            'GA',
            '30309',
            'US',
            'Test Street, Test City, GA 30309'
        );
    }

    /**
     * @description Creates a VRNA__Schedule__c record with custom address data
     * @param policyId The ID of the policy
     * @param accountId The ID of the account
     * @param premisesRecordTypeId The record type ID for Premises
     * @param addressLine1 The address line 1
     * @param city The city
     * @param state The state
     * @param postalCode The postal code
     * @param country The country
     * @return VRNA__Schedule__c The created schedule record
     */
    @TestVisible
    static VRNA__Schedule__c createScheduleWithAddress(
        Id policyId,
        Id accountId,
        Id premisesRecordTypeId,
        String addressLine1,
        String city,
        String state,
        String postalCode,
        String country
    ) {
        String fullName = addressLine1 + ', ' + city + ', ' + state + ' ' + postalCode;
        return createSchedule(
            policyId,
            accountId,
            premisesRecordTypeId,
            addressLine1,
            city,
            state,
            postalCode,
            country,
            fullName
        );
    }

    /**
     * @description Creates a VRNA__Schedule__c record without full name (to test buildFullAddress method)
     * @param policyId The ID of the policy
     * @param accountId The ID of the account
     * @param premisesRecordTypeId The record type ID for Premises
     * @param addressLine1 The address line 1
     * @param city The city
     * @param state The state
     * @param postalCode The postal code
     * @param country The country
     * @return VRNA__Schedule__c The created schedule record
     */
    @TestVisible
    static VRNA__Schedule__c createScheduleWithoutFullName(
        Id policyId,
        Id accountId,
        Id premisesRecordTypeId,
        String addressLine1,
        String city,
        String state,
        String postalCode,
        String country
    ) {
        return createSchedule(
            policyId,
            accountId,
            premisesRecordTypeId,
            addressLine1,
            city,
            state,
            postalCode,
            country,
            null
        );
    }
}
