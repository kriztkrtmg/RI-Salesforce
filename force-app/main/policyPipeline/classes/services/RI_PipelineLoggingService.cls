/**
 * @description       : Service class for handling logging operations
 * @author            : Sankalpa KC
 * @group             : 
 * @last modified on  : 06-17-2025
 * @last modified by  : Sankalpa KC
**/
@SuppressWarnings('PMD.ApexCRUDViolation')
public with sharing class RI_PipelineLoggingService {
    public static void createLog(RI_PipelineLoggerDto loggerDto) {
        try {
        RI_Log__c logEntry = addLog(loggerDto);
        insert logEntry;
        } catch (Exception e) {
            throw new AuraHandledException('Error creating log: ' + e.getMessage());
        }
    }

    private static RI_Log__c addLog(RI_PipelineLoggerDto loggerDto) {
        RI_Log__c logEntry = new RI_LoggingBuilder()
            .setAction(loggerDto.action)
            .setRecordId(loggerDto.recordId)
            .setPolicy(loggerDto.policyId)
            .setSObjectType(loggerDto.sObjectType)
            .setApiPath(loggerDto.apiPath)
            .setStatus(loggerDto.status)
            .setDescription(loggerDto.description)
            .setUser(UserInfo.getUserId())
            .setOwnerId(UserInfo.getUserId())
            .build();
        return logEntry;
    }
}