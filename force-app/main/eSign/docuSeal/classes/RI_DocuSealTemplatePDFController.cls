/**
 * @description       : Controller for the Users to create PDF e-Sign templates
 * @author            : ChangeMeIn@UserSettingsUnder.SFDoc
 * @group             : 
 * @last modified on  : 06-19-2025
 * @last modified by  : Arijeet
**/

@SuppressWarnings('PMD.ExcessiveParameterList')
public with sharing class RI_DocuSealTemplatePDFController {

    /**
     * @description Uploads a file to DocuSeal
     * @param parentID The parent ID
     * @param templateName The template name
     * @param fileName The file name
     * @param base64Data The base64 data
     * @param fieldParams The field parameters
     * @return String The response
     */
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
                
            if (Test.isRunningTest()) {
                return '{"id": 550791,"name": "SampleTest - 2025-01-23","slug": "XfSctrFCu1fdrc","submitters": [{"name": "recipient","uuid": "b7c77e6b-3ac7-4b66-b93d-13bc8244aa17"}],'+
                '"created_at": "2025-01-23T10:24:49.647Z","updated_at": "2025-01-23T10:24:50.495Z","external_id": "190948",' + 
                '"folder_id": 49217,"folder_name": "OneTime","documents": [{"id": 7479596,"uuid": "92ab1307-2656-4676-953a-9fc8d7c304c1",' +
                '"url": "https://docuseal.com/file/WyIzZjQ3OGI4NC1iMzNlLTQ0NmItODBmMi1hM2E5Y2M3MTczZmEiLCJibG9iIl0--c7845e232f4e18c0ac3f4f6b363c7d47ed88ebaa8457ed094636e01f1e8182ef/SampleTest%20Document.pdf",' +
                '"preview_image_url": "https://docuseal.com/file/WyJkMTRkMDc3Yy00Y2U1LTQwMTQtOTBlNy05YzAzODBlYzVmNzkiLCJibG9iIl0--4f484eb551163f16a5fc68fc87340aca1b3cd1208b7282412b031e3314e040d9/0.png",' +
                '"filename": "SampleTest Document.pdf"}]}';
            }
                    
            return RI_DocuSealHelper.executeApiRequest(req);
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    /**
     * @description Generates a JWT
     * @param submissionBody The submission body
     * @return String The response
     */
    @AuraEnabled
    public static String generateJWT(Map<String, String> submissionBody){
        Logger.info('@@ generateJWT -'+ JSON.serialize(submissionBody));
        Logger.saveLog();
        if (submissionBody == null || submissionBody.isEmpty())
        {
            throw new AuraHandledException('Empty submission body');
        }
        return RI_DocuSealHelper.generateJWT(submissionBody);
    }

    /**
     * @description Gets the Synergy URL for upload
     * @return String The response
     */
    @AuraEnabled
    public static string getSynergyUrlforUpload(){
        try {
			Renegade_Org_Settings__c settings = Renegade_Org_Settings__c.getOrgDefaults();
			if (settings != null) {
				return settings.Renegade_Base_URL__c + '/synergy/api/v1/docuseal/file';
			}
			throw new AuraHandledException('Failed to get Renegade Org wise Custom Settings');
		} catch (Exception e) {
			Logger.error('Error fetching Synergy upload URL: ' + e.getMessage());
			Logger.saveLog();
			throw e;
		}
    }
}