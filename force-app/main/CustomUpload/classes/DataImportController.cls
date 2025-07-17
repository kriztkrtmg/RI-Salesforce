public with sharing class DataImportController {
    
    @AuraEnabled
    public static List<String> loadCSVData(String documentId){
        try {
            // Validate input
            if (String.isEmpty(documentId)) {
                throw new AuraHandledException('Document ID cannot be null or empty.');
            }

            // Query to get ContentVersion based on ContentDocumentId
            ContentVersion contentVersionObj = [SELECT Id, VersionData FROM ContentVersion
                                                WHERE ContentDocumentId = :documentId
                                                LIMIT 1];

            // Convert Blob to String
            String data = contentVersionObj.VersionData.toString();
            System.debug('CSV Data: ' + data);

            // Split CSV data into lines
            List<String> csvFileLines = data.split('\n');
            System.debug('CSV Lines: ' + csvFileLines);

            return csvFileLines;
        } catch (Exception e) {
            System.debug('Error Line Number: ' + e.getLineNumber());
            System.debug('Error Cause: ' + e.getCause());
            throw new AuraHandledException('Error processing CSV data: ' + e.getMessage());
        }
    }
    
    @AuraEnabled(cacheable=true)
    public static List<SObjectDescribe> getCreatableObjects() {
        System.debug('getCreatableObjects called');
        List<SObjectDescribe> creatableObjects = new List<SObjectDescribe>();
        for(Schema.SObjectType objectType : Schema.getGlobalDescribe().values()) {
            Schema.DescribeSObjectResult describeResult = objectType.getDescribe();
            if(describeResult.isCreateable() && !describeResult.isCustomSetting()) {
                creatableObjects.add(new SObjectDescribe(describeResult.getLabel(), describeResult.getName()));
            }
        }
        return creatableObjects;
    }
    
    @AuraEnabled(cacheable=true)
    public static List<SObjectFieldDescribe> getFieldsForObject(String objectName) { 
        // Validate object name
        if (String.isEmpty(objectName)) {
            throw new AuraHandledException('Object name cannot be null or empty.');
        }
        
        // Check if object exists
        if (!Schema.getGlobalDescribe().containsKey(objectName)) {
            throw new AuraHandledException('Object ' + objectName + ' does not exist.');
        }
        
        Schema.DescribeSObjectResult objectDescribe = Schema.getGlobalDescribe().get(objectName).getDescribe();
        
        // Check if object is creatable
        if (!objectDescribe.isCreateable()) {
            throw new AuraHandledException('Object ' + objectName + ' is not creatable.');
        }
        
        List<SObjectFieldDescribe> fieldsList = new List<SObjectFieldDescribe>();
        for(Schema.SObjectField field : objectDescribe.fields.getMap().values()) {
            Schema.DescribeFieldResult fieldDescribe = field.getDescribe();
            if(fieldDescribe.isCreateable()) {
                fieldsList.add(new SObjectFieldDescribe(fieldDescribe.getLabel(), fieldDescribe.getName()));
            }
        }
        System.debug('Fields found for ' + objectName + ': ' + fieldsList.size());
        return fieldsList;
    }
    
    @AuraEnabled
    public static ImportResult insertRecords(List<Map<String, Object>> records, String objectName) {
        ImportResult result = new ImportResult();
        
        // Validate object name
        if (String.isEmpty(objectName)) {
            throw new AuraHandledException('Object name cannot be null or empty.');
        }
        
        // Check if object exists
        if (!Schema.getGlobalDescribe().containsKey(objectName)) {
            throw new AuraHandledException('Object ' + objectName + ' does not exist.');
        }
        
        Schema.DescribeSObjectResult objectDescribe = Schema.getGlobalDescribe().get(objectName).getDescribe();
        
        // Check if object is creatable
        if (!objectDescribe.isCreateable()) {
            throw new AuraHandledException('Object ' + objectName + ' is not creatable.');
        }
        
        // Process records individually
        for(Integer i = 0; i < records.size(); i++) {
            Map<String, Object> record = records[i];
            try {
                SObject sObjectRecord = (SObject)Schema.getGlobalDescribe().get(objectName).newSObject();
                
                // Set field values
                for(String field : record.keySet()) {
                    sObjectRecord.put(field, record.get(field));
                }
                
                // Insert single record
                insert sObjectRecord;
                
                // Add to successful records
                result.successfulRecords.add(new RecordResult(i + 1, sObjectRecord.Id, 'Success'));
                result.successCount++;
                
            } catch (Exception e) {
                // Add to failed records with error details
                String errorMessage = e.getMessage();
                if (errorMessage.contains('FIELD_CUSTOM_VALIDATION_EXCEPTION')) {
                    errorMessage = 'Validation Error: ' + errorMessage;
                } else if (errorMessage.contains('REQUIRED_FIELD_MISSING')) {
                    errorMessage = 'Required Field Missing: ' + errorMessage;
                }
                
                result.failedRecords.add(new RecordResult(i + 1, null, errorMessage));
                result.failureCount++;
            }
        }
        
        return result;
    }
    
    // Wrapper class for import results
    public class ImportResult {
        @AuraEnabled public List<RecordResult> successfulRecords = new List<RecordResult>();
        @AuraEnabled public List<RecordResult> failedRecords = new List<RecordResult>();
        @AuraEnabled public Integer successCount = 0;
        @AuraEnabled public Integer failureCount = 0;
        @AuraEnabled public Integer totalCount = 0;
        
        public ImportResult() {
            this.totalCount = 0;
        }
    }
    
    // Wrapper class for individual record results
    public class RecordResult {
        @AuraEnabled public Integer rowNumber;
        @AuraEnabled public String recordId;
        @AuraEnabled public String message;
        
        public RecordResult(Integer rowNumber, String recordId, String message) {
            this.rowNumber = rowNumber;
            this.recordId = recordId;
            this.message = message;
        }
    }
} 