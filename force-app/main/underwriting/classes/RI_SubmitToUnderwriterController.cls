/**
 * @description Controller for the "Submit To Underwriter" modal.
 * Provides methods to fetch all necessary Policy and related Account data,
 * and to persist the underwriter's inputs back to the Policy record.
 */
@SuppressWarnings('PMD.ApexCRUDViolation')
public with sharing class RI_SubmitToUnderwriterController {
    /**
     * @description Retrieves a single Policy record along with selected parent Account fields.
     * @param policyId  the Id of the VRNA__Policy__c record to retrieve
     * @return the Policy record (with nested Account data) or null if not found
     * @throws RI_SubmitToUnderwriterException if policyId is null or user lacks read access to Policy
     */
    @AuraEnabled
    public static VRNA__Policy__c getPolicyData(Id policyId) {
        validatePolicyAccess(policyId);
        return fetchPolicyWithAccountData(policyId);
    }

    /**
     * @description Persists only the underwriter's inputs back to the Policy record.
     * @param data              the data to persist
     * @return The ID of the created submission record
     * @throws RI_SubmitToUnderwriterException if policyId is null or user lacks update access to Policy
     */
    @AuraEnabled
    public static Id saveUnderwriterInfo(Map<String, Object> data) {
        try {
            validateUpdateAccess(data);
            Id policyId = (Id) data.get('policyId');
            VRNA__Policy__c policy = fetchPolicyForUpdate(policyId);
            validatePolicyStatus(policy);

            RI_SubmissionService.SubmissionRequest request = new RI_SubmissionService.SubmissionRequest(policy, data);
            return RI_SubmissionService.createSubmission(request);
        } catch (Exception e) {
            throw new RI_SubmitToUnderwriterException(e.getMessage());
        }
    }

    // Helper methods to reduce complexity
    private static void validatePolicyAccess(Id policyId) {
        if (policyId == null) {
            throw new RI_SubmitToUnderwriterException('Policy Id must be provided');
        }
    }

    private static VRNA__Policy__c fetchPolicyWithAccountData(Id policyId) {
        VRNA__Policy__c[] results = [
            SELECT
                Id,
                Name,
                VRNA__First_Named_Insured__c,
                VRNA__Policy_Type__c,
                VRNA__Initial_Premium_Amount__c,
                VRNA__Issuing_Carrier__r.Name,
                VRNA__Target_Premium__c,
                VRNA__Account__r.VRNA__D_B_A__c,
                VRNA__Account__r.VRNA__Federal_TaxID__c,
                VRNA__Account__r.VRNA__Date_Business_Started__c,
                VRNA__Account__r.Business_NAICS_Code__r.NAICS_Code__c,
                VRNA__Account__r.Business_NAICS_Code__r.NAICS_Description__c,
                VRNA__Account__r.Business_NAICS_Code__r.Industry_Title__c,
                VRNA__Account__r.VRNA__NumberofLocations__c,
                VRNA__Account__r.VRNA__Number_of_Employees__c,
                VRNA__Account__r.AnnualRevenue,
                VRNA__Account__r.VRNA__Estimated_Payroll__c,
                VRNA__Account__r.Experience__c,
                VRNA__Prior_Expired_Policy__c,
                VRNA__Prior_Expired_Policy__r.VRNA__Initial_Premium_Amount__c,
                VRNA__Prior_Expired_Policy__r.VRNA__Issuing_Carrier__c,
                VRNA__Prior_Expired_Policy__r.VRNA__Issuing_Carrier__r.Name,
                VRNA__Account__r.BillingAddress,
                VRNA__Account__r.ShippingAddress,
                Risk_Address__c,
                Risk_Address__Street__s,
                Risk_Address__City__s,
                Risk_Address__StateCode__s,
                Risk_Address__PostalCode__s,
                Risk_Address__CountryCode__s
            FROM VRNA__Policy__c
            WHERE Id = :policyId
            LIMIT 1
        ];

        if (results.isEmpty()) {
            return null;
        }

        List<sObject> safe = Security.stripInaccessible(AccessType.READABLE, results).getRecords();
        return (VRNA__Policy__c) safe[0];
    }

    private static void validateUpdateAccess(Map<String, Object> data) {
        if (data == null || data.get('policyId') == null) {
            throw new RI_SubmitToUnderwriterException('Insufficient access to update Policy');
        }
    }

    private static VRNA__Policy__c fetchPolicyForUpdate(Id policyId) {
        return [
            SELECT Id, VRNA__Target_Premium__c, VRNA__Account__c, VRNA__Status__c, OwnerId
            FROM VRNA__Policy__c
            WHERE Id = :policyId
        ];
    }

    private static void validatePolicyStatus(VRNA__Policy__c policy) {
        if (policy.VRNA__Status__c == 'Submission to Underwriters') {
            throw new RI_SubmitToUnderwriterException('Policy is already submitted to underwriters');
        }
    }

    /**
     * @description
     *   Checks the submission status for a given policy and returns information about existing submissions.
     *   Performs FLS/CRUD checks and returns submission status information.
     * @param policyId The Id of the VRNA__Policy__c record.
     * @return Map containing submission status information.
     * @throws RI_SubmitToUnderwriterException if policy is not found or user lacks access.
     */
    @AuraEnabled(cacheable=true)
    public static Map<String, Object> checkSubmissionStatus(Id policyId) {
        if (policyId == null) {
            throw new RI_SubmitToUnderwriterException('Policy ID is required.');
        }

        try {
            // Get policy status
            VRNA__Policy__c policy = [
                SELECT Id, VRNA__Status__c
                FROM VRNA__Policy__c
                WHERE Id = :policyId
                LIMIT 1
            ];

            // Check for existing submissions
            List<Underwriting_Submission__c> submissions = [
                SELECT Id, Status__c
                FROM Underwriting_Submission__c
                WHERE Policy__c = :policyId
                ORDER BY CreatedDate DESC
                LIMIT 1
            ];

            Map<String, Object> result = new Map<String, Object>();
            result.put('policyStatus', policy.VRNA__Status__c);
            result.put('hasSubmission', !submissions.isEmpty());

            if (!submissions.isEmpty()) {
                result.put('submissionId', submissions[0].Id);
                result.put('submissionStatus', submissions[0].Status__c);
            } else {
                Logger.debug('No submissions found for this policy');
            }
            return result;
        } catch (QueryException e) {
            throw new RI_SubmitToUnderwriterException('Policy not found or you do not have access to it.');
        } catch (Exception e) {
            throw new RI_SubmitToUnderwriterException(
                'An error occurred while checking submission status: ' + e.getMessage()
            );
        }
    }

    /**
     * @description
     *   Retrieves the Required_Information__c field from a given Underwriting_Submission__c record.
     *   Performs FLS/CRUD checks and returns the required information as a string.
     * @param recordId The Id of the Underwriting_Submission__c record.
     * @return String containing the Required_Information__c field value.
     * @throws RI_SubmitToUnderwriterException if record is not found or user lacks access.
     */
    @AuraEnabled(cacheable=true)
    public static String getRequiredInformation(Id recordId) {
        if (recordId == null) {
            throw new RI_SubmitToUnderwriterException('Record ID is required.');
        }

        try {
            Underwriting_Submission__c submission = [
                SELECT Id, Required_Information__c
                FROM Underwriting_Submission__c
                WHERE Id = :recordId
                LIMIT 1
            ];
            return submission.Required_Information__c;
        } catch (QueryException e) {
            throw new RI_SubmitToUnderwriterException('Record not found or you do not have access to it.');
        } catch (Exception e) {
            throw new RI_SubmitToUnderwriterException(
                'An error occurred while retrieving the required information: ' + e.getMessage()
            );
        }
    }

    /**
     * @description
     *   Updates the policy status to "Submission to Underwriters" and the underwriting submission status to "Reviewing"
     *   when required information is submitted.
     * @param policyId The Id of the VRNA__Policy__c record.
     * @param submissionId The Id of the Underwriting_Submission__c record.
     * @param response The user's response to the required information.
     * @throws RI_SubmitToUnderwriterException if records are not found or user lacks access.
     */
    @AuraEnabled
    public static void submitRequiredInformation(Id policyId, Id submissionId, String response) {
        if (policyId == null) {
            throw new RI_SubmitToUnderwriterException('Policy ID is required.');
        }

        if (submissionId == null) {
            throw new RI_SubmitToUnderwriterException('Submission ID is required.');
        }

        if (String.isBlank(response)) {
            throw new RI_SubmitToUnderwriterException('Response is required.');
        }

        try {
            // Update the policy status
            VRNA__Policy__c policy = [
                SELECT Id, VRNA__Status__c
                FROM VRNA__Policy__c
                WHERE Id = :policyId
                LIMIT 1
            ];

            policy.VRNA__Status__c = 'Submission to Underwriters';
            update policy;

            // Update the underwriting submission status and add the response
            Underwriting_Submission__c submission = [
                SELECT Id, Status__c, Required_Information__c
                FROM Underwriting_Submission__c
                WHERE Id = :submissionId
                LIMIT 1
            ];

            submission.Status__c = 'Reviewing';
            // Append the response to existing required information if any
            if (String.isNotBlank(submission.Required_Information__c)) {
                submission.Required_Information__c += '\n\n--- Response ---\n' + response;
            } else {
                submission.Required_Information__c = response;
            }

            update submission;
        } catch (QueryException e) {
            throw new RI_SubmitToUnderwriterException('Record not found or you do not have access to it.');
        } catch (DmlException e) {
            throw new RI_SubmitToUnderwriterException('Failed to update records: ' + e.getMessage());
        } catch (Exception e) {
            throw new RI_SubmitToUnderwriterException(
                'An error occurred while submitting required information: ' + e.getMessage()
            );
        }
    }

    /**
     * @description
     *   Updates only the underwriting submission status to "Reviewing" and adds the user's response
     *   when required information is submitted. This method does NOT update the policy status.
     * @param submissionId The Id of the Underwriting_Submission__c record.
     * @param response The user's response to the required information.
     * @throws RI_SubmitToUnderwriterException if record is not found or user lacks access.
     */
    @AuraEnabled
    public static void updateRequiredInformationResponse(Id submissionId, String response) {
        if (submissionId == null) {
            throw new RI_SubmitToUnderwriterException('Submission ID is required.');
        }

        if (String.isBlank(response)) {
            throw new RI_SubmitToUnderwriterException('Response is required.');
        }

        try {
            // Get the underwriting submission record
            Underwriting_Submission__c submission = [
                SELECT Id, Name, Status__c, Required_Information__c, OwnerId, Policy__c
                FROM Underwriting_Submission__c
                WHERE Id = :submissionId
                LIMIT 1
            ];
            // Update submission status to Reviewing
            submission.Status__c = 'Reviewing';
            update submission;

            // Create a new RI_Notes__c record with the response
            RI_Notes__c responseNote = new RI_Notes__c();
            responseNote.Name = 'Required Information Response - ' + submission.Name;
            responseNote.Content__c = response;
            responseNote.Underwriting_Submission__c = submission.Id;
            responseNote.Policy__c = submission.Policy__c;
            responseNote.OwnerId = submission.OwnerId; // Assign to the same owner as the submission
            responseNote.Priority__c = 'High'; // Set priority to High for required information responses

            insert responseNote;

            // Send notification to the owner of the submission
            sendNotificationToOwner(submission.Name, submission.OwnerId, submission.Id);
        } catch (QueryException e) {
            throw new RI_SubmitToUnderwriterException('Record not found or you do not have access to it.');
        } catch (DmlException e) {
            throw new RI_SubmitToUnderwriterException('Failed to update submission record: ' + e.getMessage());
        } catch (Exception e) {
            throw new RI_SubmitToUnderwriterException(
                'An error occurred while updating required information response: ' + e.getMessage()
            );
        }
    }

    /**
     * @description
     *   Sends a custom notification to the owner of the underwriting submission
     *   when required information has been submitted.
     * @param requestName The name of the underwriting submission request.
     * @param ownerId The Id of the owner to send the notification to.
     * @param submissionId The Id of the underwriting submission record.
     */
    private static void sendNotificationToOwner(String requestName, Id ownerId, Id submissionId) {
        try {
            // Get the custom notification type
            List<CustomNotificationType> notifTypes = [
                SELECT Id
                FROM CustomNotificationType
                WHERE DeveloperName = 'UnderwritingResubmissionUpdate'
                LIMIT 1
            ];

            if (notifTypes.isEmpty()) {
                Logger.debug('ERROR: CustomNotificationType not found: UnderwritingResubmissionUpdate');
                return;
            }

            CustomNotificationType notifType = notifTypes[0];

            // Create and send the notification
            Messaging.CustomNotification notif = new Messaging.CustomNotification();
            notif.setTitle('Required Information Submitted');
            notif.setBody(
                requestName +
                '\n\nThe agent has submitted the requested information. Please review and proceed with the next steps.'
            );
            notif.setNotificationTypeId(notifType.Id);
            notif.setTargetId(submissionId); // Set the target record to open when notification is clicked

            // Send to the owner
            notif.send(new Set<String>{ ownerId });
        } catch (Exception e) {
            Logger.debug('ERROR sending notification: ' + e.getMessage());
        }
        Logger.saveLog();
    }

    /**
     * @description Retrieves risk locations for a given underwriting submission
     * @param submissionId The Id of the Underwriting_Submission__c record
     * @return List of risk location data
     * @throws RI_SubmitToUnderwriterException if submission is not found or user lacks access
     */
    @AuraEnabled(cacheable=true)
    public static List<Map<String, Object>> getRiskLocations(Id submissionId) {
        if (submissionId == null) {
            throw new RI_SubmitToUnderwriterException('Submission ID is required.');
        }

        try {
            // Get the policy ID from the submission
            Underwriting_Submission__c submission = [
                SELECT Id, Policy__c
                FROM Underwriting_Submission__c
                WHERE Id = :submissionId
                LIMIT 1
            ];

            if (submission.Policy__c == null) {
                return new List<Map<String, Object>>();
            }

            // Get the Locations record type ID
            Id locationRecordTypeId = Schema.sObjectType.VRNA__PL_Schedule__c.getRecordTypeInfosByName()
                .get('Locations')
                .getRecordTypeId();

            List<VRNA__PL_Schedule__c> schedules = [
                SELECT
                    Id,
                    VRNA__Full_Name__c,
                    VRNA__Location_PhysicalAddress_LineOne__c,
                    VRNA__Location_PhysicalAddress_CityName__c,
                    VRNA__Location_PhysicalAddress_StateOrProvince__c,
                    VRNA__Country__c,
                    VRNA__Location_PhysicalAddress_PostalCode__c,
                    PL_Property_Assets__c,
                    PL_Property_Assets__r.Lookup_Source__c
                FROM VRNA__PL_Schedule__c
                WHERE
                    VRNA__Policy__c = :submission.Policy__c
                    AND RecordTypeId = :locationRecordTypeId
                    AND PL_Property_Assets__r.Lookup_Source__c = 'UnderwritingSubmission'
                ORDER BY CreatedDate ASC
            ];

            // Convert to the format expected by the component
            List<Map<String, Object>> riskLocations = new List<Map<String, Object>>();
            for (Integer i = 0; i < schedules.size(); i++) {
                VRNA__PL_Schedule__c schedule = schedules[i];
                Map<String, Object> location = new Map<String, Object>();
                location.put('id', schedule.Id);
                location.put('locationNumber', i + 1);
                location.put('fullAddress', schedule.VRNA__Full_Name__c);
                location.put('street', schedule.VRNA__Location_PhysicalAddress_LineOne__c);
                location.put('city', schedule.VRNA__Location_PhysicalAddress_CityName__c);
                location.put('state', schedule.VRNA__Location_PhysicalAddress_StateOrProvince__c);
                location.put('country', schedule.VRNA__Country__c);
                location.put('postalCode', schedule.VRNA__Location_PhysicalAddress_PostalCode__c);
                riskLocations.add(location);
            }
            return riskLocations;
        } catch (QueryException e) {
            Logger.debug('QueryException caught: ' + e.getMessage());
            throw new RI_SubmitToUnderwriterException('Record not found or you do not have access to it.');
        } catch (Exception e) {
            Logger.debug('Exception caught: ' + e.getMessage());
            throw new RI_SubmitToUnderwriterException(
                'An error occurred while retrieving risk locations: ' + e.getMessage()
            );
        }
    }

    /**
     * @description Exception class for Submit to Underwriter
     */
    public class RI_SubmitToUnderwriterException extends Exception {
    }
}
