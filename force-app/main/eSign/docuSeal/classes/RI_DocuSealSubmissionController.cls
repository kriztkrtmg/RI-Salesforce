/**
 * @description       : Controller for the users to submit e-Sign requests
 * @author            : Arijeet
 * @group             : eSign
 * @last modified on  : 09-20-2025
 * @last modified by  : Arijeet
 **/
@SuppressWarnings('PMD.NcssMethodCount, PMD.CognitiveComplexity')
public with sharing class RI_DocuSealSubmissionController {
    /**
     * @description Represents a submitter in the e-sign process
     */
    public class Submitter {
        public String email;
        public String name;
        public String role;
        public String phone;
        public Map<String, Object> values;
        public List<Object> fields;
        public Boolean sendEmail;
        public Boolean sendSms;

        /**
         * @description Constructor for Submitter
         * @param submitterDetails The submitter details
         */
        public Submitter(Map<String, Object> submitterDetails) {
            this.email = (String) submitterDetails.get('email');
            this.name = (String) submitterDetails.get('name');
            this.role = (String) submitterDetails.get('role');
            this.phone = (String) submitterDetails.get('phone');
            this.values = (Map<String, Object>) submitterDetails.get('values') ?? new Map<String, Object>();
            this.fields = (List<Object>) submitterDetails.get('fields') ?? new List<Object>();
            this.sendEmail = submitterDetails.containsKey('sendEmail')
                ? (Boolean) submitterDetails.get('sendEmail')
                : true;
            this.sendSms = submitterDetails.containsKey('sendSms') ? (Boolean) submitterDetails.get('sendSms') : true;
        }
    }

    /**
     * @description Create a new e-sign submission with flexible configuration
     * @param templateId ID of the template
     * @param externalId The external ID
     * @param submitterDetails List of submitter details
     * @param additionalConfig Additional configuration parameters
     * @return Submission response
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    @AuraEnabled
    public static String createSubmission(
        String templateId,
        String externalId,
        List<Map<String, Object>> submitterDetails,
        Map<String, Object> additionalConfig
    ) {
        List<Map<String, Object>> processedSubmitters = prepareSubmitters(submitterDetails, externalId);
        Map<String, Object> submissionBody = prepareSubmissionBody(
            templateId,
            externalId,
            processedSubmitters,
            additionalConfig
        );
        return executeSubmission(submissionBody);
    }

    /**
     * @description Prepare the submitters
     * @param submitterDetails The submitter details
     * @param externalId The external ID
     * @return List<Map<String, Object>> The processed submitters
     */
    private static List<Map<String, Object>> prepareSubmitters(
        List<Map<String, Object>> submitterDetails,
        String externalId
    ) {
        try {
            List<Map<String, Object>> processedSubmitters = new List<Map<String, Object>>();
            for (Map<String, Object> submitterDetail : submitterDetails) {
                Submitter submitter = new Submitter(submitterDetail);
                Map<String, Object> submitterMap = new Map<String, Object>{
                    'email' => submitter.email,
                    'name' => submitter.name,
                    'role' => submitter.role,
                    'phone' => submitter.phone,
                    'values' => submitter.values,
                    'application_key' => RI_DocuSealHelper.getApiKey(),
                    'send_email' => submitter.sendEmail,
                    'send_sms' => submitter.sendSms,
                    'external_id' => externalId
                };
                if (!submitter.fields.isEmpty()) {
                    submitterMap.put('fields', submitter.fields);
                }
                processedSubmitters.add(submitterMap);
            }
            return processedSubmitters;
        } catch (Exception e) {
            Logger.error('Error in processSubmitters: ' + e.getMessage());
            Logger.error('Stack trace: ' + e.getStackTraceString());
            throw new AuraHandledException('An error occurred while preparing the submitters: ' + e.getMessage());
        } finally {
            Logger.saveLog();
        }
    }

    /**
     * @description Prepare the submission body
     * @param templateId The template ID
     * @param externalId The external ID
     * @param processedSubmitters The processed submitters
     * @param additionalConfig The additional configuration
     * @return Map<String, Object> The submission body
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    private static Map<String, Object> prepareSubmissionBody(
        String templateId,
        String externalId,
        List<Map<String, Object>> processedSubmitters,
        Map<String, Object> additionalConfig
    ) {
        try {
            Map<String, Object> submissionBody = new Map<String, Object>{
                'template_id' => templateId,
                'external_id' => externalId,
                'submission' => new List<Map<String, Object>>{
                    new Map<String, Object>{ 'submitters' => processedSubmitters }
                },
                'send_email' => true,
                'send_sms' => true,
                'order' => additionalConfig?.get('order') ?? 'preserved',
                'bcc_completed' => additionalConfig?.get('bcc_completed') ?? '',
                'reply_to' => additionalConfig?.get('reply_to') ?? ''
            };
            if (additionalConfig != null && additionalConfig?.containsKey('message')) {
                submissionBody.put('message', additionalConfig.get('message'));
            }
            return submissionBody;
        } catch (Exception e) {
            Logger.error('Error in prepareSubmissionBody: ' + e.getMessage());
            Logger.error('Stack trace: ' + e.getStackTraceString());
            throw new AuraHandledException('An error occurred while preparing the body: ' + e.getMessage());
        } finally {
            Logger.saveLog();
        }
    }

    /**
     * @description Execute the submission
     * @param submissionBody The submission body
     * @return String The submission response
     */
    private static String executeSubmission(Map<String, Object> submissionBody) {
        try {
            HttpRequest req = RI_DocuSealHelper.prepareApiRequest(RI_DocuSealHelper.SUBMISSIONS_ENDPOINT, 'POST');
            Logger.debug('@@eSignReq : ' + submissionBody);
            req.setBody(JSON.serialize(submissionBody));
            return RI_DocuSealHelper.executeApiRequest(req);
        } catch (Exception e) {
            Logger.error('Error in executeSubmission: ' + e.getMessage());
            Logger.error('Stack trace: ' + e.getStackTraceString());
            throw new AuraHandledException('An error occurred while executing the submission: ' + e.getMessage());
        } finally {
            Logger.saveLog();
        }
    }

    /**
     * @description Fetch the PDF
     * @param url The URL of the PDF
     * @return String The PDF content
     */
    @AuraEnabled
    public static String fetchPDF(String url) {
        try {
            HttpRequest req = new HttpRequest();
            req.setEndpoint(url);
            req.setMethod('GET');

            Http http = new Http();
            HttpResponse res = http.send(req);

            if (res.getStatusCode() == 200) {
                // Return the Base64 encoded PDF content
                return EncodingUtil.base64Encode(res.getBodyAsBlob());
            } else {
                throw new AuraHandledException('Failed to fetch PDF. Status code: ' + res.getStatusCode());
            }
        } catch (Exception e) {
            throw new AuraHandledException('Error fetching PDF: ' + e.getMessage());
        }
    }

    /**
     * @description Get the submissions (cacheable for @wire)
     * @param parentId The parent ID
     * @return List<ESign_Submission__c> The submissions
     */
    @AuraEnabled(cacheable=true)
    public static List<ESign_Submission__c> getSubmissions(String parentId) {
        return getSubmissionsInternal(parentId);
    }

    /**
     * @description Get the submissions (non-cacheable for manual calls)
     * @param parentId The parent ID
     * @return List<ESign_Submission__c> The submissions
     */
    @AuraEnabled(cacheable=false)
    public static List<ESign_Submission__c> getSubmissionsNonCacheable(String parentId) {
        return getSubmissionsInternal(parentId);
    }

    /**
     * @description Internal method to get submissions
     * @param parentId The parent ID
     * @return List<ESign_Submission__c> The submissions
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    private static List<ESign_Submission__c> getSubmissionsInternal(String parentId) {
        List<ESign_Submission__c> result = null;
        Logger.debug('@@getSubmissions for ' + parentId);
        try {
            if (parentId.startsWith('001')) {
                result = [
                    SELECT
                        Id,
                        Recipient_Name__c,
                        Recipient_Email__c,
                        Completed_Form_URL__c,
                        Status__c,
                        Document_Type__c,
                        Template_Name__c,
                        Completed_At__c,
                        Declined_At__c,
                        Sent_At__c,
                        Opened_At__c,
                        Decline_Reason__c,
                        Submission_ID__c,
                        Completed_Document_URL__c,
                        CreatedDate
                    FROM ESign_Submission__c
                    WHERE Linked_Account__c = :parentId
                    ORDER BY CreatedDate DESC
                ];
            } else if (parentId.startsWith('a0W')) {
                result = [
                    SELECT
                        Id,
                        Recipient_Name__c,
                        Recipient_Email__c,
                        Completed_Form_URL__c,
                        Status__c,
                        Document_Type__c,
                        Template_Name__c,
                        Completed_At__c,
                        Declined_At__c,
                        Sent_At__c,
                        Opened_At__c,
                        Decline_Reason__c,
                        Submission_ID__c,
                        Completed_Document_URL__c,
                        CreatedDate
                    FROM ESign_Submission__c
                    WHERE Linked_Policy__c = :parentId
                    ORDER BY CreatedDate DESC
                ];
            } else {
                throw new AuraHandledException('Error fetching submission records for ' + parentId);
            }
            return result;
        } catch (Exception e) {
            Logger.error('Error in getSubmissions: ' + e.getMessage());
            Logger.error('Stack trace: ' + e.getStackTraceString());
            throw new AuraHandledException('Error fetching submission records: ' + e.getMessage());
        } finally {
            Logger.saveLog();
        }
    }

    /**
     * @description Get the document URLs
     * @param submissionId The submission ID
     * @return List<Map<String, String>> The document URLs
     */
    @SuppressWarnings('PMD.ApexCRUDViolation')
    @AuraEnabled
    public static List<Map<String, String>> getDocumentUrls(String submissionId) {
        Map<String, String> documentUrlsMap = new Map<String, String>();
        List<Map<String, String>> documents = new List<Map<String, String>>();

        List<Docuseal_Webhook_Entry__c> webhookEntries = [
            SELECT Document_URL__c, Document_Type__c
            FROM Docuseal_Webhook_Entry__c
            WHERE Submission_ID__c = :submissionId AND Event_Type__c = 'form.completed' AND Document_URL__c != NULL
            ORDER BY CreatedDate ASC
        ];

        for (Docuseal_Webhook_Entry__c entry : webhookEntries) {
            documentUrlsMap.put(entry.Document_Type__c, entry.Document_URL__c);
            documents.add(documentUrlsMap);
        }

        return documents;
    }

    /**
     * @description Recalls a submission by calling the DocuSeal API and updating status
     * @param submissionId The submission ID to recall
     * @throws AuraHandledException if the API call fails
     */
    @AuraEnabled
    public static void recallSubmission(String submissionId) {
        try {
            Logger.debug('@@Recalling submission: ' + submissionId);

            // Prepare the API request to recall the submission
            String endpoint = RI_DocuSealHelper.SUBMISSIONS_ENDPOINT + '/' + submissionId;
            HttpRequest req = RI_DocuSealHelper.prepareApiRequest(endpoint, 'DELETE');

            // Execute the API call
            RI_DocuSealHelper.executeApiRequest(req);

            // Update the submission status to Cancelled
            RI_DocuSealService.updateSubmissionStatus(submissionId, 'Cancelled');

            Logger.debug('@@Submission recalled successfully: ' + submissionId);
        } catch (DmlException dmlEx) {
            Logger.error('@@DML error recalling submission: ' + dmlEx.getMessage());
            String userMessage = RI_ExceptionUtils.extractUserFriendlyMessage(dmlEx);
            throw new AuraHandledException('Failed to recall submission: ' + userMessage);
        } catch (Exception e) {
            Logger.error('@@Error recalling submission: ' + e.getMessage());
            Logger.saveLog();
            throw new AuraHandledException('Failed to recall submission: ' + e.getMessage());
        } finally {
            Logger.saveLog();
        }
    }
}
