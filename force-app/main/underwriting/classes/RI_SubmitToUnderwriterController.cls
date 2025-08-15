/**
 * @description Controller for the "Submit To Underwriter" modal.
 * Provides methods to fetch all necessary Policy and related Account data,
 * and to persist the underwriter's inputs back to the Policy record.
 */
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
        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            throw new RI_SubmitToUnderwriterException('Insufficient access to Policy');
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
        if (data == null || data.get('policyId') == null || !Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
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
        System.debug('=== checkSubmissionStatus START ===');
        System.debug('Policy ID received: ' + policyId);
        System.debug('Current user: ' + UserInfo.getUserId());
        
        if (policyId == null) {
            System.debug('ERROR: Policy ID is null');
            throw new RI_SubmitToUnderwriterException('Policy ID is required.');
        }
        
        // Check object-level access
        System.debug('Checking VRNA__Policy__c accessibility...');
        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            System.debug('ERROR: User does not have access to VRNA__Policy__c');
            throw new RI_SubmitToUnderwriterException('You do not have access to Policy records.');
        }
        System.debug('VRNA__Policy__c is accessible');
        
        System.debug('Checking Underwriting_Submission__c accessibility...');
        if (!Schema.sObjectType.Underwriting_Submission__c.isAccessible()) {
            System.debug('ERROR: User does not have access to Underwriting_Submission__c');
            throw new RI_SubmitToUnderwriterException('You do not have access to Underwriting Submission records.');
        }
        System.debug('Underwriting_Submission__c is accessible');
        
        try {
            System.debug('Querying policy record...');
            // Get policy status
            VRNA__Policy__c policy = [
                SELECT Id, VRNA__Status__c
                FROM VRNA__Policy__c
                WHERE Id = :policyId
                LIMIT 1
            ];
            System.debug('Policy found: ' + policy.Id + ', Status: ' + policy.VRNA__Status__c);
            
            System.debug('Querying existing submissions...');
            // Check for existing submissions
            List<Underwriting_Submission__c> submissions = [
                SELECT Id, Status__c
                FROM Underwriting_Submission__c
                WHERE Policy__c = :policyId
                ORDER BY CreatedDate DESC
                LIMIT 1
            ];
            System.debug('Submissions found: ' + submissions.size());
            
            Map<String, Object> result = new Map<String, Object>();
            result.put('policyStatus', policy.VRNA__Status__c);
            result.put('hasSubmission', !submissions.isEmpty());
            
            if (!submissions.isEmpty()) {
                result.put('submissionId', submissions[0].Id);
                result.put('submissionStatus', submissions[0].Status__c);
                System.debug('Submission ID: ' + submissions[0].Id + ', Status: ' + submissions[0].Status__c);
            } else {
                System.debug('No submissions found for this policy');
            }
            
            System.debug('Result map: ' + result);
            System.debug('=== checkSubmissionStatus END ===');
            return result;
            
        } catch (QueryException e) {
            System.debug('QueryException caught: ' + e.getMessage());
            System.debug('Stack trace: ' + e.getStackTraceString());
            throw new RI_SubmitToUnderwriterException('Policy not found or you do not have access to it.');
        } catch (Exception e) {
            System.debug('Exception caught: ' + e.getMessage());
            System.debug('Stack trace: ' + e.getStackTraceString());
            throw new RI_SubmitToUnderwriterException('An error occurred while checking submission status: ' + e.getMessage());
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
        System.debug('=== getRequiredInformation START ===');
        System.debug('Record ID received: ' + recordId);
        System.debug('Current user: ' + UserInfo.getUserId());
        
        if (recordId == null) {
            System.debug('ERROR: Record ID is null');
            throw new RI_SubmitToUnderwriterException('Record ID is required.');
        }
        
        // Check object-level access
        System.debug('Checking Underwriting_Submission__c accessibility...');
        if (!Schema.sObjectType.Underwriting_Submission__c.isAccessible()) {
            System.debug('ERROR: User does not have access to Underwriting_Submission__c');
            throw new RI_SubmitToUnderwriterException('You do not have access to Underwriting Submission records.');
        }
        System.debug('Underwriting_Submission__c is accessible');
        
        // Check field-level access
        System.debug('Checking Required_Information__c field accessibility...');
        if (!Schema.sObjectType.Underwriting_Submission__c.fields.Required_Information__c.isAccessible()) {
            System.debug('ERROR: User does not have access to Required_Information__c field');
            throw new RI_SubmitToUnderwriterException('You do not have access to the Required Information field.');
        }
        System.debug('Required_Information__c field is accessible');
        
        try {
            System.debug('Querying submission record...');
            Underwriting_Submission__c submission = [
                SELECT Id, Required_Information__c
                FROM Underwriting_Submission__c
                WHERE Id = :recordId
                LIMIT 1
            ];
            System.debug('Submission found: ' + submission.Id);
            System.debug('Required Information length: ' + (submission.Required_Information__c != null ? String.valueOf(submission.Required_Information__c.length()) : 'null'));
            
            System.debug('=== getRequiredInformation END ===');
            return submission.Required_Information__c;
            
        } catch (QueryException e) {
            System.debug('QueryException caught: ' + e.getMessage());
            System.debug('Stack trace: ' + e.getStackTraceString());
            throw new RI_SubmitToUnderwriterException('Record not found or you do not have access to it.');
        } catch (Exception e) {
            System.debug('Exception caught: ' + e.getMessage());
            System.debug('Stack trace: ' + e.getStackTraceString());
            throw new RI_SubmitToUnderwriterException('An error occurred while retrieving the required information: ' + e.getMessage());
        }
    }

    /**
     * @description
     *   Updates the policy status to "Submission to Underwriters" and the underwriting submission status to "Resubmitted"
     *   when required information is submitted.
     * @param policyId The Id of the VRNA__Policy__c record.
     * @param submissionId The Id of the Underwriting_Submission__c record.
     * @param response The user's response to the required information.
     * @throws RI_SubmitToUnderwriterException if records are not found or user lacks access.
     */
    @AuraEnabled
    public static void submitRequiredInformation(Id policyId, Id submissionId, String response) {
        System.debug('=== submitRequiredInformation START ===');
        System.debug('Policy ID: ' + policyId);
        System.debug('Submission ID: ' + submissionId);
        System.debug('Response length: ' + (response != null ? String.valueOf(response.length()) : 'null'));
        
        if (policyId == null) {
            throw new RI_SubmitToUnderwriterException('Policy ID is required.');
        }
        
        if (submissionId == null) {
            throw new RI_SubmitToUnderwriterException('Submission ID is required.');
        }
        
        if (String.isBlank(response)) {
            throw new RI_SubmitToUnderwriterException('Response is required.');
        }
        
        // Check object-level access
        if (!Schema.sObjectType.VRNA__Policy__c.isUpdateable()) {
            throw new RI_SubmitToUnderwriterException('You do not have permission to update Policy records.');
        }
        
        if (!Schema.sObjectType.Underwriting_Submission__c.isUpdateable()) {
            throw new RI_SubmitToUnderwriterException('You do not have permission to update Underwriting Submission records.');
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
            
            System.debug('Policy status updated to: ' + policy.VRNA__Status__c);
            
            // Update the underwriting submission status and add the response
            Underwriting_Submission__c submission = [
                SELECT Id, Status__c, Required_Information__c
                FROM Underwriting_Submission__c
                WHERE Id = :submissionId
                LIMIT 1
            ];
            
            submission.Status__c = 'Resubmitted';
            // Append the response to existing required information if any
            if (String.isNotBlank(submission.Required_Information__c)) {
                submission.Required_Information__c += '\n\n--- Response ---\n' + response;
            } else {
                submission.Required_Information__c = response;
            }
            
            update submission;
            
            System.debug('Submission status updated to: ' + submission.Status__c);
            System.debug('=== submitRequiredInformation END ===');
            
        } catch (QueryException e) {
            System.debug('QueryException caught: ' + e.getMessage());
            throw new RI_SubmitToUnderwriterException('Record not found or you do not have access to it.');
        } catch (DmlException e) {
            System.debug('DmlException caught: ' + e.getMessage());
            throw new RI_SubmitToUnderwriterException('Failed to update records: ' + e.getMessage());
        } catch (Exception e) {
            System.debug('Exception caught: ' + e.getMessage());
            throw new RI_SubmitToUnderwriterException('An error occurred while submitting required information: ' + e.getMessage());
        }
    }

    /**
     * @description
     *   Updates only the underwriting submission status to "Resubmitted" and adds the user's response
     *   when required information is submitted. This method does NOT update the policy status.
     * @param submissionId The Id of the Underwriting_Submission__c record.
     * @param response The user's response to the required information.
     * @throws RI_SubmitToUnderwriterException if record is not found or user lacks access.
     */
    @AuraEnabled
    public static void updateRequiredInformationResponse(Id submissionId, String response) {
        System.debug('=== updateRequiredInformationResponse START ===');
        System.debug('Submission ID: ' + submissionId);
        System.debug('Response length: ' + (response != null ? String.valueOf(response.length()) : 'null'));
        System.debug('Response content: ' + response);
        
        if (submissionId == null) {
            throw new RI_SubmitToUnderwriterException('Submission ID is required.');
        }
        
        if (String.isBlank(response)) {
            throw new RI_SubmitToUnderwriterException('Response is required.');
        }
        
        // Check object-level access
        if (!Schema.sObjectType.Underwriting_Submission__c.isUpdateable()) {
            throw new RI_SubmitToUnderwriterException('You do not have permission to update Underwriting Submission records.');
        }
        
        try {
            // Get the underwriting submission record
            Underwriting_Submission__c submission = [
                SELECT Id, Name, Status__c, Required_Information__c, OwnerId, Policy__c
                FROM Underwriting_Submission__c
                WHERE Id = :submissionId
                LIMIT 1
            ];
            
            System.debug('Current submission status: ' + submission.Status__c);
            System.debug('Submission Name: ' + submission.Name);
            System.debug('Submission Owner: ' + submission.OwnerId);
            System.debug('Policy ID: ' + submission.Policy__c);
            
            // Update submission status to Resubmitted
            submission.Status__c = 'Resubmitted';
            update submission;
            
            System.debug('Submission status updated to: ' + submission.Status__c);
            
            // Check CRUD permissions for RI_Notes__c
            if (!Schema.sObjectType.RI_Notes__c.isCreateable()) {
                throw new RI_SubmitToUnderwriterException('You do not have permission to create RI Notes records.');
            }
            
            // Create a new RI_Notes__c record with the response
            RI_Notes__c responseNote = new RI_Notes__c();
            responseNote.Name = 'Required Information Response - ' + submission.Name;
            responseNote.Content__c = response;
            responseNote.Underwriting_Submission__c = submission.Id;
            responseNote.Policy__c = submission.Policy__c;
            responseNote.OwnerId = submission.OwnerId; // Assign to the same owner as the submission
            responseNote.Priority__c = 'High'; // Set priority to High for required information responses
            
            insert responseNote;
            
            System.debug('RI_Notes__c record created with ID: ' + responseNote.Id);
            System.debug('Note assigned to owner: ' + responseNote.OwnerId);
            
            // Send notification to the owner of the submission
            sendNotificationToOwner(submission.Name, submission.OwnerId, submission.Id);
            
            System.debug('=== updateRequiredInformationResponse END ===');
            
        } catch (QueryException e) {
            System.debug('QueryException caught: ' + e.getMessage());
            System.debug('Stack trace: ' + e.getStackTraceString());
            throw new RI_SubmitToUnderwriterException('Record not found or you do not have access to it.');
        } catch (DmlException e) {
            System.debug('DmlException caught: ' + e.getMessage());
            System.debug('Stack trace: ' + e.getStackTraceString());
            throw new RI_SubmitToUnderwriterException('Failed to update submission record: ' + e.getMessage());
        } catch (Exception e) {
            System.debug('Exception caught: ' + e.getMessage());
            System.debug('Stack trace: ' + e.getStackTraceString());
            throw new RI_SubmitToUnderwriterException('An error occurred while updating required information response: ' + e.getMessage());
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
        System.debug('=== sendNotificationToOwner START ===');
        System.debug('Request Name: ' + requestName);
        System.debug('Owner ID: ' + ownerId);
        System.debug('Submission ID: ' + submissionId);
        
        try {
            // Check CRUD permissions for CustomNotificationType
            if (!Schema.sObjectType.CustomNotificationType.isAccessible()) {
                System.debug('ERROR: User does not have access to CustomNotificationType');
                return;
            }
            
            // Get the custom notification type
            List<CustomNotificationType> notifTypes = [
                SELECT Id
                FROM CustomNotificationType
                WHERE DeveloperName = 'UnderwritingResubmissionUpdate'
                LIMIT 1
            ];
            
            if (notifTypes.isEmpty()) {
                System.debug('ERROR: CustomNotificationType not found: UnderwritingResubmissionUpdate');
                return;
            }
            
            CustomNotificationType notifType = notifTypes[0];
            
            // Create and send the notification
            Messaging.CustomNotification notif = new Messaging.CustomNotification();
            notif.setTitle('Required Information Submitted');
            notif.setBody(requestName + '\n\nThe agent has submitted the requested information. Please review and proceed with the next steps.');
            notif.setNotificationTypeId(notifType.Id);
            notif.setTargetId(submissionId); // Set the target record to open when notification is clicked
            
            // Send to the owner
            notif.send(new Set<String>{ ownerId });
            
            System.debug('Notification sent successfully to owner: ' + ownerId + ' with target record: ' + submissionId);
            
        } catch (Exception e) {
            System.debug('ERROR sending notification: ' + e.getMessage());
            System.debug('Stack trace: ' + e.getStackTraceString());
        }
        
        System.debug('=== sendNotificationToOwner END ===');
    }

    /**
     * @description Exception class for Submit to Underwriter
     */
    public class RI_SubmitToUnderwriterException extends Exception {
    }
}
