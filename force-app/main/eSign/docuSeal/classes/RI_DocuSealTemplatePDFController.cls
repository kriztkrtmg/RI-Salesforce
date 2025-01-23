/**
 * @description       : Controller for the Users to create PDF e-Sign templates
 * @author            : ChangeMeIn@UserSettingsUnder.SFDoc
 * @group             : 
 * @last modified on  : 01-14-2025
 * @last modified by  : ChangeMeIn@UserSettingsUnder.SFDoc
**/

@SuppressWarnings('PMD.ExcessiveParameterList')
public with sharing class RI_DocuSealTemplatePDFController {

    @AuraEnabled
    public static String uploadFile(String parentID, String templateName, String fileName, 
        String base64Data, 
        List<Map<String,Object>> fieldParams) {
        try {
   
            Map<String, Object> requestBody = new Map<String, Object>{
                'folder_name' => 'OneTime',
                'external_id' => parentID + 
                                    RI_DocuSealHelper.TEMPLATE_NAME_DELIMITER +
                                    templateName + 
                                    RI_DocuSealHelper.TEMPLATE_NAME_DELIMITER + 
                                    fileName,
                'name' => templateName + ' - ' 
                    + fileName + ' - ' 
                    + Datetime.now().format('MM/dd'),
                'documents' => new List<Object>{
                    new Map<String, Object>{
                        'name' => fileName,
                        'file' => base64Data
                    }
                }
            };            

            HttpRequest req = RI_DocuSealHelper.prepareApiRequest(
            RI_DocuSealHelper.PDF_TEMPLATES_ENDPOINT, 
            'POST'
            );
            req.setBody(JSON.serialize(requestBody));
            return RI_DocuSealHelper.executeApiRequest(req);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    @AuraEnabled
    public static String generateJWT(Map<String, String> submissionBody){
        System.debug('@@ generateJWT -'+ JSON.serialize(submissionBody));
        return RI_DocuSealHelper.generateJWT(submissionBody);
    }
}