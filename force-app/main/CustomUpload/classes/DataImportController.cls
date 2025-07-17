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

            // Split CSV data into lines
            List<String> csvFileLines = data.split('\n');

            return csvFileLines;
        } catch (Exception e) {
            throw new AuraHandledException('Error processing CSV data: ' + e.getMessage());
        }
    }
    
    @AuraEnabled(cacheable=true)
    public static List<SObjectDescribe> getCreatableObjects() {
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
        Schema.DescribeSObjectResult objectDescribe = Schema.getGlobalDescribe().get(objectName).getDescribe();
        List<SObjectFieldDescribe> fieldsList = new List<SObjectFieldDescribe>();
        for(Schema.SObjectField field : objectDescribe.fields.getMap().values()) {
            Schema.DescribeFieldResult fieldDescribe = field.getDescribe();
            if(fieldDescribe.isCreateable()) {
                fieldsList.add(new SObjectFieldDescribe(fieldDescribe.getLabel(), fieldDescribe.getName()));
            }
        }
        return fieldsList;
    }
    
    @AuraEnabled
    public static ImportResult insertRecords(List<Map<String, Object>> records, String objectName) {
        ImportResult result = new ImportResult();
        
        List<SObject> sObjectList = new List<SObject>();
        for(Integer i = 0; i < records.size(); i++) {
            Map<String, Object> record = records[i];
            try {
                SObject sObjectRecord = (SObject)Schema.getGlobalDescribe().get(objectName).newSObject();
                for(String field : record.keySet()) {
                    sObjectRecord.put(field, record.get(field));
                }
                sObjectList.add(sObjectRecord);
            } catch (Exception e) {
                result.failedRecords.add(new RecordResult(i + 1, null, e.getMessage()));
                result.failureCount++;
            }
        }
        
        if (!sObjectList.isEmpty()) {
            try {
                insert sObjectList;
                for (Integer i = 0; i < sObjectList.size(); i++) {
                    result.successfulRecords.add(new RecordResult(i + 1, sObjectList[i].Id, 'Success'));
                    result.successCount++;
                }
            } catch (Exception e) {
                // If bulk insert fails, all records failed
                for (Integer i = 0; i < sObjectList.size(); i++) {
                    result.failedRecords.add(new RecordResult(i + 1, null, e.getMessage()));
                    result.failureCount++;
                }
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