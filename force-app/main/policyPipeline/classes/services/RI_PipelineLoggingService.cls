/**
 * @description       : Service class for handling logging operations
 * @author            : Sankalpa KC
 * @group             :
 * @last modified on  : 06-18-2025
 * @last modified by  : Sankalpa KC
 **/
public with sharing class RI_PipelineLoggingService {
    /**
     * @description Creates a log entry
     * @param loggerDto The DTO containing the log details
     */
    public static void addLog(RI_PipelineLoggerDto loggerDto) {
            RI_Log__c logEntry = buildLog(loggerDto);
            if (!Schema.sObjectType.RI_Log__c.isAccessible() && !Schema.sObjectType.RI_Log__c.isCreateable()) {
                throw new AuraHandledException('Insufficient permissions to create log');
            }
            try {
                insert logEntry;
            } catch (Exception e) {
                throw new AuraHandledException('Error creating log: ' + e.getMessage());
            }
    }

    /**
     * @description builds a log entry
     * @param loggerDto The DTO containing the log details
     * @return The log entry
     */
    private static RI_Log__c buildLog(RI_PipelineLoggerDto loggerDto) {
        RI_Log__c logEntry = new RI_LoggingBuilder()
            .setAction(loggerDto.action)
            .setPolicy(loggerDto.policyId)
            .setSObjectType(loggerDto.sObjectType)
            .setApiPath(loggerDto.apiPath)
            .setStatus(loggerDto.status)
            .setDescription(loggerDto.description)
            .setUser(UserInfo.getUserId())
            .setOwnerId(UserInfo.getUserId())
            .setNumberOfRecords(loggerDto.numberOfRecords == null ? 0 : Integer.valueOf(loggerDto.numberOfRecords))
            .build();
        return logEntry;
    }
}
