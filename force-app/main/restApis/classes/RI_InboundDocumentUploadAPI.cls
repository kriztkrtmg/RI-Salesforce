@RESTResource(urlMapping='/document/upload/*')
global with sharing class RI_InboundDocumentUploadAPI {

    @httpPost
    global static void doPost(){
        try{
            RI_IncomingDocumentUploadRequest requestBody = (RI_IncomingDocumentUploadRequest) JSON.deserialize(RestContext.request.requestBody.toString(), RI_IncomingDocumentUploadRequest.class);
            String loggerInfo = '{ "parentId": "'+ requestBody.parentId +'", "documentRequestId": "' + requestBody.documentRequestId + '", "attachmentLabel": "' + requestBody.attachmentLabel + '", "attachmentType": "'+ requestBody.attachmentType +'"}';
            Logger.info('uploadFile Request: ' + loggerInfo);
            
            if(String.isNotBlank(requestBody.attachmentLabel) &&  String.isNotBlank(requestBody.attachmentType) &&  String.isNotBlank(requestBody.attachmentBlob) && String.isNotBlank(requestBody.documentTypeCode)){
                ContentVersion cVersion = new ContentVersion();
                String fileName = requestBody.attachmentLabel;
                cVersion.Title = fileName + '_' + requestBody.documentTypeCode ;
                cVersion.PathOnClient = fileName +  '.' + requestBody.attachmentType; 

                cVersion.VersionData = EncodingUtil.base64Decode(requestBody.attachmentBlob);
                if (Schema.sObjectType.ContentVersion.isCreateable()) {
                    insert cVersion;
                }

                Id conDocument = [SELECT ContentDocumentId FROM ContentVersion WHERE Id =: cVersion.Id].ContentDocumentId;
            
                if(String.isNotBlank(requestBody.parentId)){
                    insertContentDocumentLink((Id)requestBody.parentId, conDocument);
                }

                if(String.isNotBlank(requestBody.documentRequestId)){
                    Id recordId = (Id)(requestBody.documentRequestId);
                    insertContentDocumentLink(recordId, conDocument);
                    updateDocRequestRecord(recordId, requestBody.documentTypeCode);
                }

                RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.OK);
                resp.setMessage('New File uploaded');
                resp.setData(new Map<String, Id>{'contentVersionId' => cVersion.Id});
                RI_ApiResponseHelper.setResponse(resp);
            }
            Logger.saveLog(); 
        }
        catch (Exception ex) {
            errorHandling(ex);
        }
    }

    private static void updateDocRequestRecord(Id recordId, String documentTypeCode){
        Document_Request__c docRequest = getDocRequestRecord(recordId);
        Map<String,String> picklistValueVsLabel = getPicklistValueVsLabel();
        Map<String,String> codeVsLabel = getCodeVsLabel(docRequest);

        String uploadedDocs = docRequest.Uploaded_Documents__c;
        String docName = picklistValueVsLabel.containsKey(documentTypeCode) ? picklistValueVsLabel.get(documentTypeCode) : 
        codeVsLabel.containsKey(documentTypeCode) ? codeVsLabel.get(documentTypeCode) : documentTypeCode;

        if(String.isBlank(uploadedDocs)){   
            uploadedDocs = '1. ' + docName + '.';
        } 
        else if(String.isNotBlank(uploadedDocs) && !uploadedDocs.contains('\n')){
            uploadedDocs = uploadedDocs + '\n2. ' + docName + '.';
        } 
        else if(String.isNotBlank(uploadedDocs) && uploadedDocs.contains('\n')){
            List<String> splitedUploadedDocs = uploadedDocs.split('\n');
            uploadedDocs = uploadedDocs + '\n' +String.valueOf(splitedUploadedDocs.size() + 1) + '. ' + docName + '.';
        }

        SObject sObj = recordId.getSobjectType().newSObject(recordId);
        sObj.put('Uploaded_Documents__c', uploadedDocs);
        sObj.put('Formatted_Uploaded_Docs__c', getFormattedDocs(uploadedDocs));
        update sObj;
    }

    private static String getFormattedDocs(String uploadedDoc){
        List<String> listOfDoc = new List<String>();

        if(uploadedDoc.contains('\n')){
            listOfDoc = uploadedDoc.split('\n');
        } else {
            listOfDoc.add(uploadedDoc);
        }

        Integer index = 1;
        String formattedDoc = '';
        for(String doc : listOfDoc){
            formattedDoc = formattedDoc + doc.removeStart(String.valueOf(index++) + '. ').replace('.', '; ');
        }
        return formattedDoc.removeEnd('; ');
    }

    private static Map<String,String> getCodeVsLabel(Document_Request__c docRequest){
        Map<String,String> codeVsLabel = new Map<String,String>();
        if(String.isBlank(docRequest.Other_Documents__c)){
            return codeVsLabel;
        }

        List<String> splitedOtherDocuments = new List<String>();
        String otherDocuments = docRequest.Other_Documents__c;

        if(otherDocuments.contains(',')){
            splitedOtherDocuments = otherDocuments.split(',');
        } else {
            splitedOtherDocuments.add(otherDocuments);
        }
        
        for (String otherDoc : splitedOtherDocuments) {
            String formatedValue = otherDoc.trim().toUpperCase().replace(' ', '_');
            if(!codeVsLabel.containsKey(formatedValue)){
                codeVsLabel.put(formatedValue, otherDoc.trim());
            }
        }
        return codeVsLabel;
    }

    private static Map<String,String> getPicklistValueVsLabel(){
        Map<String,String> picklistValueVsLabel = new Map<String,String>();
        
        for(Schema.PicklistEntry docType : Schema.getGlobalDescribe().get('Document_Request__c').getDescribe().fields.getMap().get('Document_Types__c').getDescribe().getPicklistValues()){
            if(!picklistValueVsLabel.containsKey(docType.getValue())){
                picklistValueVsLabel.put(docType.getValue().trim().toUpperCase().replace(' ', '_'), docType.getLabel());
            }
        }
        return picklistValueVsLabel;
    }

    private static Document_Request__c getDocRequestRecord(Id recordId){
        return [SELECT Id, Uploaded_Documents__c, Other_Documents__c FROM Document_Request__c WHERE Id =: recordId LIMIT 1];
    }

    private static void errorHandling(Exception ex){
        Logger.error(ex.getMessage(), ex);
        Logger.saveLog();
        
        if(ex.getTypeName() == 'System.StringException' && ex.getMessage() == 'String length exceeds maximum: 6000000'){
            RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.BAD_REQUEST);
            resp.setMessage('Max file size allowed 4MB');
            RI_ApiResponseHelper.setResponse(resp);
            return;
        } 
        RI_ErrorResponse resp = new RI_ErrorResponse(ex);
        resp.setMessage('Log__c.TransactionId__c: ' + Logger.getTransactionId());
        RI_ApiResponseHelper.setResponse(resp);
    }

    private static void insertContentDocumentLink(Id linkedEntityId, Id contentDocumentId){
        ContentDocumentLink conDocLink = new ContentDocumentLink();
        conDocLink.LinkedEntityId = linkedEntityId;
        conDocLink.ContentDocumentId = contentDocumentId;
        conDocLink.ShareType = 'V';
        conDocLink.Visibility = 'AllUsers';
        if (Schema.sObjectType.ContentDocumentLink.isCreateable()) {
            insert conDocLink;
        }
    }

    @HttpDelete
    global static void doDelete(){
        try{
            Logger.info('DeleteFile Request: ' + RestContext.request.requestURI);
            RestRequest request = RestContext.request;
            Id cVersionId = (Id)(request.requestURI.substring(request.requestURI.lastIndexOf('/') + 1));
            if(cVersionId != null){
                List<ContentVersion> cVersion = new List<ContentVersion>();
                cVersion = [SELECT ContentDocumentId FROM ContentVersion WHERE Id =: cVersionId LIMIT 1];
                if(!cVersion.isEmpty()){
                    List<ContentDocument> cDocument = new List<ContentDocument>();
                    cDocument = [SELECT Id FROM ContentDocument WHERE Id =: cVersion[0].ContentDocumentId LIMIT 1];
                    if(!cDocument.isEmpty() && Schema.sObjectType.ContentDocument.isDeletable()){
                        delete cDocument;
                        RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.OK);
                        resp.setMessage('File deleted');
                        resp.setData(new Map<String, Id>{'deletedContentVersionId' => cVersionId});
                        RI_ApiResponseHelper.setResponse(resp);
                    }
                }
            }
            Logger.saveLog(); 
        } 
        catch (Exception ex) {
            errorHandling(ex);
        }
    }
}