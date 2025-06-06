/**
 * @description       : Controller for users to submit and manage e-Sign requests, 
 *                      including submission creation, PDF retrieval, and submission record queries.
 * @author            : Arijeet
 * @group             : eSign
 * @last modified on  : 06-06-2025
 * @last modified by  : Arijeet
**/
@SuppressWarnings( 'PMD.NcssMethodCount, PMD.CognitiveComplexity' )
public with sharing class RI_DocuSealSubmissionController {
    /**
     * @description Represents a submitter in the e-sign process, including contact details and notification preferences.
     * @param submitterDetails Map of submitter details (email, name, role, phone, values, fields, sendEmail, sendSms).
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
         * @param submitterDetails Map of submitter details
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
            this.sendSms = submitterDetails.containsKey('sendSms') 
                ? (Boolean) submitterDetails.get('sendSms') 
                : true;
        }
    }
    
    /**
     * @description Create a new e-sign submission with flexible configuration.
     * @param templateId ID of the template.
     * @param externalId External identifier for the submission.
     * @param submitterDetails List of submitter details as maps.
     * @param additionalConfig Additional configuration parameters.
     * @return String Submission response from the API.
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    @AuraEnabled()
    public static String createSubmission(
        String templateId, 
        String externalId,
        List<Map<String, Object>> submitterDetails,
        Map<String, Object> additionalConfig
    ) {
        List<Map<String, Object>> processedSubmitters = prepareSubmitters(submitterDetails, externalId);
        Map<String, Object> submissionBody = prepareSubmissionBody(templateId, externalId, processedSubmitters, additionalConfig);
        return executeSubmission(submissionBody);
    }

    /**
     * @description Prepares the list of submitters for the submission body.
     * @param submitterDetails List of submitter details as maps.
     * @param externalId External identifier for the submission.
     * @return List<Map<String, Object>> List of processed submitter maps.
     */
    private static List<Map<String, Object>> prepareSubmitters(
        List<Map<String, Object>> submitterDetails,
        String externalId) 
    {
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
        }
        finally {
            Logger.saveLog();
        }
    }

    /**
     * @description Prepares the submission body for the e-sign API request.
     * @param templateId ID of the template.
     * @param externalId External identifier for the submission.
     * @param processedSubmitters List of processed submitter maps.
     * @param additionalConfig Additional configuration parameters.
     * @return Map<String, Object> The submission body map.
     */
    @SuppressWarnings('PMD.ExcessiveParameterList')
    private static Map<String, Object> prepareSubmissionBody(
        String templateId, 
        String externalId,
        List<Map<String, Object>> processedSubmitters, 
        Map<String, Object> additionalConfig) 
    {
        try {
            Map<String, Object> submissionBody = new Map<String, Object>{
                'template_id' => templateId,
                'external_id' => externalId,
                'submission' => new List<Map<String, Object>>{
                    new Map<String, Object>{
                        'submitters' => processedSubmitters
                    }
                },
                'send_email' =>  true,
                'send_sms' =>  true,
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
        }
        finally {
            Logger.saveLog();
        }
    }

    /**
     * @description Executes the e-sign submission by sending the request to the API.
     * @param submissionBody The submission body map to send.
     * @return String The API response as a string.
     */
    private static String executeSubmission(Map<String, Object> submissionBody) {
        try {
            HttpRequest req = RI_DocuSealHelper.prepareApiRequest(
                RI_DocuSealHelper.SUBMISSIONS_ENDPOINT, 
                'POST'
            );
            Logger.debug('@@eSignReq : ' + submissionBody);
            req.setBody(JSON.serialize(submissionBody));
            return RI_DocuSealHelper.executeApiRequest(req);
        } catch (Exception e) {
            Logger.error('Error in executeSubmission: ' + e.getMessage());
            Logger.error('Stack trace: ' + e.getStackTraceString());
            throw new AuraHandledException('An error occurred while executing the submission: ' + e.getMessage());
        }
        finally {
            Logger.saveLog();
        }
    }

    /**
     * @description Fetches a PDF from a given URL and returns it as a Base64-encoded string.
     * @param url The URL to fetch the PDF from.
     * @return String The Base64-encoded PDF content.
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
        finally {
            Logger.saveLog();
        }
    }

    /**
     * @description Retrieves e-sign submissions related to a parent record (Account or Policy).
     * @param parentId The Id of the parent record (Account or Policy).
     * @return List<ESign_Submission__c> List of related e-sign submission records.
     */
    @AuraEnabled(cacheable=true)
    public static List<ESign_Submission__c> getSubmissions(String parentId) {
        List<ESign_Submission__c> result = null;
        Logger.debug('@@getSubmissions for ' + parentId);
        try{
            if (Schema.sObjectType.ESign_Submission__c.isAccessible()) {
                if (parentId.startsWith('001')){
                    result = [SELECT Id, Recipient_Name__c, Recipient_Email__c, 
                        Completed_Form_URL__c,  Status__c, Document_Type__c , 
                        Completed_At__c, Declined_At__c, Sent_At__c, Opened_At__c, 
                        Decline_Reason__c, Submission_ID__c, Completed_Document_URL__c,
                        CreatedDate
                        FROM ESign_Submission__c 
                        WHERE Linked_Account__c = :parentId
                        ORDER BY CreatedDate DESC];
                }
                else if(parentId.startsWith('a0W')){
                    result = [SELECT Id, Recipient_Name__c, Recipient_Email__c, 
                        Completed_Form_URL__c,  Status__c, Document_Type__c , 
                        Completed_At__c, Declined_At__c, Sent_At__c, Opened_At__c, 
                        Decline_Reason__c, Submission_ID__c, Completed_Document_URL__c,
                        CreatedDate
                        FROM ESign_Submission__c 
                        WHERE Linked_Policy__c = :parentId 
                        ORDER BY CreatedDate DESC];
                }
                else {
                    Logger.error('Error fetching submission records for '+ parentId);
                    throw new AuraHandledException('Error fetching submission records for '+ parentId);
                }
                    return result;
            }
            else {
                Logger.error('Insufficient permissions to read ESign_Submission__c');
                throw new AuraHandledException('Insufficient permissions to read ESign_Submission__c');
            }
        }
        catch (Exception e) {
            Logger.error('Error fetching submission records: ' + e.getMessage());
            Logger.error('Stack trace: ' + e.getStackTraceString());
            throw new AuraHandledException('Error fetching submission records: ' + e.getMessage());
        }
        finally {
            Logger.saveLog();
        }
    }

    /**
     * @description Retrieves document URLs for a given submission Id from webhook entries.
     * @param submissionId The Id of the e-sign submission.
     * @return List<Map<String, String>> List of document type and URL maps.
     */
    @AuraEnabled
    public static List<Map<String, String>> getDocumentUrls(String submissionId) {
        Map<String, String> documentUrlsMap = new Map<String, String>();
        List<Map<String, String>> documents = new List<Map<String, String>>();
        try{
            if (Schema.sObjectType.Docuseal_Webhook_Entry__c.isAccessible()) {
                List<Docuseal_Webhook_Entry__c> webhookEntries = [
                    SELECT Document_URL__c , Document_Type__c
                    FROM Docuseal_Webhook_Entry__c 
                    WHERE Submission_ID__c = :submissionId 
                    AND Event_Type__c = 'form.completed'
                    AND Document_URL__c != null
                ];
                
                for(Docuseal_Webhook_Entry__c entry : webhookEntries) {
                    documentUrlsMap.put(entry.Document_Type__c, entry.Document_URL__c);
                    documents.add(documentUrlsMap);
                }
            } else {
                Logger.error('Insufficient permissions to read Docuseal_Webhook_Entry__c');
                throw new AuraHandledException('Insufficient permissions to read Docuseal_Webhook_Entry__c');
            }            
            return documents;
        }
        catch (Exception e) {
            Logger.error('Error fetching document URLs: ' + e.getMessage());
            Logger.error('Stack trace: ' + e.getStackTraceString());
            throw new AuraHandledException('Error fetching document URLs: ' + e.getMessage());
        }
        finally {
            Logger.saveLog();
        }   
    }
}
