/**
 * @description Controller for the “Submit To Underwriter” modal.
 * Provides methods to fetch all necessary Policy and related Account data,
 * and to persist the underwriter’s inputs back to the Policy record.
 */
public with sharing class RI_SubmitToUnderwriterController {
    /**
     * @description Retrieves a single Policy record along with selected parent Account fields.
     * @param policyId  the Id of the VRNA__Policy__c record to retrieve
     * @return the Policy record (with nested Account data) or null if not found
     * @throws RI_SubmitToUnderwriterException if policyId is null or user lacks read access to Policy
     */
    @AuraEnabled(cacheable=true)
    public static VRNA__Policy__c getPolicyData(Id policyId) {
        if (policyId == null) {
            throw new RI_SubmitToUnderwriterException('Policy Id must be provided');
        }
        // object-level read check
        if (!Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
            throw new RI_SubmitToUnderwriterException('Insufficient access to Policy');
        }

        // fetch policy + related account via custom lookup VRNA__Account__r
        VRNA__Policy__c[] results = [
            SELECT
                Id,
                Name,
                VRNA__First_Named_Insured__c,
                VRNA__Policy_Type__c,
                VRNA__Initial_Premium_Amount__c,
                VRNA__Issuing_Carrier__r.Name,
                VRNA__Target_Premium__c,
                /* custom Account lookup */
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
                /* compound addresses */
                VRNA__Account__r.BillingAddress,
                VRNA__Account__r.ShippingAddress
            FROM VRNA__Policy__c
            WHERE Id = :policyId
            LIMIT 1
        ];
        if (results.isEmpty()) {
            return null;
        }

        // strip out non-readable fields
        List<sObject> safe = Security.stripInaccessible(AccessType.READABLE, results).getRecords();
        return (VRNA__Policy__c) safe[0];
    }

    /**
     * @description Persists only the underwriter’s inputs back to the Policy record.
     * @param data              the data to persist
     * @throws RI_SubmitToUnderwriterException if policyId is null or user lacks update access to Policy
     */
    @AuraEnabled
    public static void saveUnderwriterInfo(Map<String, Object> data) {
        try {
            // object & field-level update checks
            if (data == null || data.get('policyId') == null || !Schema.sObjectType.VRNA__Policy__c.isAccessible()) {
                throw new RI_SubmitToUnderwriterException('Insufficient access to update Policy');
            }

            Id policyId = (Id) data.get('policyId');
            VRNA__Policy__c policy = [
                SELECT Id, VRNA__Target_Premium__c, VRNA__Account__c, VRNA__Status__c, OwnerId
                FROM VRNA__Policy__c
                WHERE Id = :policyId
            ];
            if (policy.VRNA__Status__c == 'Submission to Underwriters') {
                throw new RI_SubmitToUnderwriterException('Policy is already submitted to underwriters');
            }
            createUnderwritingSubmission(policy, data);
        } catch (Exception e) {
            throw new RI_SubmitToUnderwriterException(e.getMessage());
        }
    }

    /**
     * @description Creates a new Underwriting_Submission__c record.
     * @param policy          the Policy record to update
     * @param data              the data to persist
     */
    public static void createUnderwritingSubmission(VRNA__Policy__c policy, Map<String, Object> data) {
        String submissionReason = (String) data.get('submissionReason');
        String coverageLimits = (String) data.get('coverageLimits');
        Decimal targetPremium = (Decimal) data.get('targetPremium');

        if (
            Schema.sObjectType.Underwriting_Submission__c.isCreateable() &&
            Schema.sObjectType.Group.isAccessible() &&
            Schema.sObjectType.Account.isUpdateable() &&
            Schema.sObjectType.User.isAccessible() &&
            Schema.sObjectType.VRNA__Policy__c.isUpdateable()
        ) {
            try {
                User user = [SELECT Id, Name, Email, Phone FROM User WHERE Id = :UserInfo.getUserId() LIMIT 1];

                ID queueId = [
                    SELECT Id
                    FROM Group
                    WHERE DeveloperName = 'RNG_Underwriters_Queue' AND Type = 'Queue'
                    LIMIT 1
                ]
                .Id;
                updateAccount(data, policy.VRNA__Account__c);

                policy.VRNA__Target_Premium__c = targetPremium;
                policy.VRNA__Status__c = 'Submission to Underwriters';
                update policy;
                // Create a new Underwriting_Submission__c record
                Underwriting_Submission__c underwriterSubmission = new Underwriting_Submission__c(
                    Policy__c = policy.Id,
                    Reason_For_Submitting_to_Underwriter__c = submissionReason,
                    Coverage_and_Limits_Details__c = coverageLimits,
                    Account__c = policy.VRNA__Account__c,
                    Status__c = 'Submitted',
                    Submitted_By__c = user.Id,
                    Email__c = user.Email,
                    Phone__c = user.Phone,
                    OwnerId = queueId
                );
                insert underwriterSubmission;
            } catch (Exception e) {
                throw new RI_SubmitToUnderwriterException(e.getMessage());
            }
        } else {
            throw new RI_SubmitToUnderwriterException('Insufficient access to create Underwriting Submission');
        }
    }

    /**
     * @description Updates the Account record with the underwriter’s inputs.
     * @param data              the data to persist
     * @param accountId         the Id of the Account record to update
     */
    public static void updateAccount(Map<String, Object> data, Id accountId) {
        Decimal numberOfEmployees = (Decimal) data.get('numberOfEmployees');
        Decimal annualRevenue = (Decimal) data.get('annualRevenue');
        Decimal estimatedPayroll = (Decimal) data.get('estimatedPayroll');
        String yearsOfExperience = (String) data.get('yearsOfExperience');
        Decimal numberOfLocations = (Decimal) data.get('numberOfLocations');
        String dba = (String) data.get('dba');
        String federalTaxID = (String) data.get('federalTaxID');

        if (Schema.sObjectType.Account.isUpdateable()) {
            try {
                Account account = new Account(
                    Id = accountId,
                    VRNA__Number_of_Employees__c = numberOfEmployees == null ? null : numberOfEmployees.intValue(),
                    AnnualRevenue = annualRevenue,
                    VRNA__Estimated_Payroll__c = estimatedPayroll,
                    Experience__c = yearsOfExperience,
                    VRNA__D_B_A__c = dba,
                    VRNA__Federal_TaxID__c = federalTaxID,
                    VRNA__NumberofLocations__c = numberOfLocations == null ? null : numberOfLocations.intValue()
                );

                update account;
            } catch (Exception e) {
                throw new RI_SubmitToUnderwriterException(e.getMessage());
            }
        } else {
            throw new RI_SubmitToUnderwriterException('Insufficient access to update Account');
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
     * @description Exception class for Submit to Underwriter
     */
    public class RI_SubmitToUnderwriterException extends Exception {
    }
}
