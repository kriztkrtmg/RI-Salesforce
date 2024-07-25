/**
 * @description       : Controller class for VDoc Get GenCodes
 * @author            : ArijeetC
 * @group             : 
 * @last modified on  : 07-17-2024
**/
@SuppressWarnings('PMD.ExcessiveParameterList')
@RestResource(urlMapping='/vdocs/gencodes')
global with sharing class RI_VDocAPIDescriptionController {
   
    @HttpGet
    global static void getGenCodes() {
        Logger.info('RI_VDocAPIDescriptionController: getGenCodes called');
        RI_VDocGenCodeMapResponse response = RI_VDocAPIService.getGenCode();
        if (response != null && response.getStatusCode() == 200 && response.codes.size() != 0){
            Logger.info('RI_VDocAPIDescriptionController: GenCodes found: '+response.codes.size());
            RI_VDocHTTPUtilService.setResponse(response,200);
        } else {
            Logger.error('RI_VDocAPIDescriptionController: Failed to get codes. Status:'
                + response.getStatusCode() + ' ' + response.getMessage());
            RI_VDocHTTPUtilService.setResponse(new RI_VDocFileResponse(
                 'RI_VDocAPIDescriptionController: Failed to get codes', response.getStatusCode()
                 ),response.getStatusCode());
        }
    }
}