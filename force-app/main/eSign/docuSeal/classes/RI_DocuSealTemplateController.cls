/**
 * @description       : Controller for the Admin to create e-Sign templates
 * @author            : Arijeet
 * @last modified on  : 04-15-2025
**/
@SuppressWarnings('PMD.ExcessiveParameterList')
public with sharing class RI_DocuSealTemplateController {
    
    /**
     * @description Builds the request body for creating a Docuseal template
     * @param templateName Name of the template to be created
     * @param htmlContent HTML content of the template
     * @param folderName Name of the folder to store the template
     * @param additionalConfig Additional configuration parameters for the template
     * @return Map<String, Object> Request body map for template creation
     */
    private static Map<String, Object> buildCreateTemplateRequestBody(
        String templateName, 
        String htmlContent, 
        String folderName, 
        Map<String, Object> additionalConfig
    ) {
        Map<String, Object> requestBody = new Map<String, Object>{
            'html' => htmlContent,
            'name' => templateName,
            'folder_name' => String.isBlank(folderName) 
                ? RI_DocuSealHelper.DEFAULT_FOLDER
                : folderName,
            'size' => 'Letter',
            'application_key' => RI_DocuSealHelper.getApiKey(),
            'external_id' => 'SFDC-' + templateName + '-' + System.now().getTime()
        };
        
        if (additionalConfig != null) {
            requestBody.putAll(additionalConfig);
        }
        
        return requestBody;
    }
    
    /**
     * @description Makes API call to create a Docuseal template
     * @param templateName Name of the template to be created
     * @param htmlContent HTML content of the template
     * @param folderName Name of the folder to store the template
     * @param additionalConfig Additional configuration parameters for the template
     * @return String API response containing the created template details
     */
    public static String callCreateTemplateAPI(
        String templateName, 
        String htmlContent, 
        String folderName,
        Map<String, Object> additionalConfig
    ) {
        
        Map<String, Object> requestBody = buildCreateTemplateRequestBody(
                                            templateName, 
                                            htmlContent, 
                                            folderName, 
                                            additionalConfig
                                        ); 
        HttpRequest req = RI_DocuSealHelper.prepareApiRequest(
            RI_DocuSealHelper.HTML_TEMPLATES_ENDPOINT, 
            'POST'
        );
        if(Test.isRunningTest()){
            return '';
        }
        req.setBody(JSON.serialize(requestBody));        
        return RI_DocuSealHelper.executeApiRequest(req);
    }

    /**
     * @description Creates a Docuseal template and handles any errors
     * @param templateName Name of the template to be created
     * @param htmlContent HTML content of the template
     * @param folderName Name of the folder to store the template
     * @param additionalConfig Additional configuration parameters for the template
     * @return String API response containing the created template details
     * @throws AuraHandledException if template creation fails
     */
    @AuraEnabled
    public static String createTemplate(
        String templateName, 
        String htmlContent, 
        String folderName,
        Map<String, Object> additionalConfig
    ) {        
        try
        {
            String responseBody = callCreateTemplateAPI(
                                            templateName, 
                                            htmlContent, 
                                            folderName, 
                                            additionalConfig
                                        ); 
            return responseBody;
        } catch (Exception e) {
            Logger.error('API Request Error: ' + e.getMessage());
            Logger.saveLog(); 
            throw new AuraHandledException('Failed to create template: ' + e.getMessage());
        }   
    }

    /**
     * @description Makes API call to fetch templates from Docuseal
     * @param folder Name of the folder to fetch templates from
     * @return String API response containing the template list
     * @throws AuraHandledException if template fetch fails
     */
    @AuraEnabled
    public static String callGetTemplateAPI(String folder) {
    try {
        // Prepare the request to fetch templates            
        String endpoint = RI_DocuSealHelper.GET_TEMPLATES_ENDPOINT + 
                        (String.isBlank(folder) ? '' : '?folder=' + 
                        EncodingUtil.urlEncode(folder, 'UTF-8'));
        
        HttpRequest req = RI_DocuSealHelper.prepareApiRequest(endpoint, 'GET');
        return RI_DocuSealHelper.executeApiRequest(req);
        } catch (Exception e) {
            Logger.error('API Request Error: ' + e.getMessage());
            Logger.saveLog(); 
            throw new AuraHandledException('Failed to fetch templates: ' + e.getMessage());
        }
    }

    /**
     * @description Parses the template API response into a structured format
     * @param responseBody Raw API response string
     * @return List<Map<String, Object>> List of formatted template data
     */
    private static List<Map<String, Object>> parseTemplateResponse(String responseBody) {
        Map<String, Object> responseMap = (Map<String, Object>) JSON.deserializeUntyped(responseBody);
        List<Object> templates = responseMap.containsKey('data') ? (List<Object>) responseMap.get('data') : new List<Object>();
        List<Map<String, Object>> formattedTemplates = new List<Map<String, Object>>();

        for (Object templateObj : templates) {
            formattedTemplates.add(formatTemplate((Map<String, Object>) templateObj));
        }
        
        return formattedTemplates;
    }

    /**
     * @description Formats a single template's data into a structured map
     * @param template Raw template data map
     * @return Map<String, Object> Formatted template data
     */
    private static Map<String, Object> formatTemplate(Map<String, Object> template) {
        Map<String, Object> formattedTemplate = new Map<String, Object>{
            'id' => String.valueOf(template.get('id')),
            'name' => String.valueOf(template.get('name')),
            'submitters' => formatSubmitters((List<Object>) template.get('submitters')),
            'fields' => formatFields((List<Object>) template.get('fields')),
            'documents' => formatDocuments((List<Object>) template.get('documents'))
        };
        return formattedTemplate;
    }

    /**
     * @description Formats submitters data into a structured list
     * @param submittersList Raw submitters data list
     * @return List<Map<String, String>> Formatted submitters data
     */
    private static List<Map<String, String>> formatSubmitters(List<Object> submittersList) {
        List<Map<String, String>> formattedSubmitters = new List<Map<String, String>>();
        for (Object submitterObj : submittersList) {
            Map<String, Object> submitter = (Map<String, Object>) submitterObj;
            formattedSubmitters.add(new Map<String, String>{
                'name' => String.valueOf(submitter.get('name')),
                'uuid' => String.valueOf(submitter.get('uuid'))
            });
        }
        return formattedSubmitters;
    }

    /**
     * @description Formats fields data into a structured list
     * @param fieldsList Raw fields data list
     * @return List<Map<String, Object>> Formatted fields data
     */
    private static List<Map<String, Object>> formatFields(List<Object> fieldsList) {
        List<Map<String, Object>> formattedFields = new List<Map<String, Object>>();
        for (Object fieldObj : fieldsList) {
            Map<String, Object> field = (Map<String, Object>) fieldObj;
            formattedFields.add(new Map<String, Object>{
                'uuid' => String.valueOf(field.get('uuid')),
                'name' => String.valueOf(field.get('name')),
                'type' => String.valueOf(field.get('type')),
                'required' => Boolean.valueOf(field.get('required')),
                'submitter_uuid' => String.valueOf(field.get('submitter_uuid'))
            });
        }
        return formattedFields;
    }

    /**
     * @description Formats documents data into a structured list
     * @param fieldsList Raw documents data list
     * @return List<Map<String, Object>> Formatted documents data
     */
    private static List<Map<String, Object>> formatDocuments(List<Object> fieldsList) {
        List<Map<String, Object>> formattedDocuments = new List<Map<String, Object>>();
        for (Object fieldObj : fieldsList) {
            Map<String, Object> field = (Map<String, Object>) fieldObj;
            formattedDocuments.add(new Map<String, Object>{
                'uuid' => String.valueOf(field.get('uuid')),
                'preview_image_url' => String.valueOf(field.get('preview_image_url')),
                'url' => String.valueOf(field.get('url')),
                'filename' => Boolean.valueOf(field.get('filename'))
            });
        }
        return formattedDocuments;
    }

    /**
     * @description Retrieves all templates from a specified folder
     * @param folder Name of the folder to fetch templates from
     * @return List<Map<String,Object>> List of formatted templates
     */
    @AuraEnabled(cacheable=true)
    public static List<Map<String,Object>> getTemplates(String folder){
        String responseBody = callGetTemplateAPI(folder);
        return parseTemplateResponse(responseBody);
    }

    /**
     * @description Retrieves field mappings for a Docuseal template mapping
     * @param objectApiName The API name of the Salesforce object to get mappings for
     * @return List<RI_Docuseal_Template_Field_Map__c> List of active field mappings 
     * containing template field and Salesforce field names
     * @throws AuraHandledException if user doesn't have access to the template 
     * field mappings object
     */
    @AuraEnabled(cacheable=true)
    public static List<RI_Docuseal_Template_Field_Map__c> getFieldMappings(String objectApiName) {
        return RI_DocuSealHelper.getFieldMappings(objectApiName);
    }
}