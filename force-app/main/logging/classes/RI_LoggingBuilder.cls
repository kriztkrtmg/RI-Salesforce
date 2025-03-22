public without sharing class RI_LoggingBuilder {

    private String action;
    private String apiPath;
    private String description;
    private Integer numberOfRecords;
    private Id ownerId;
    private String recordId;
    private String sObjectType;
    private Id userId;
    private String status;

    public RI_LoggingBuilder(String action, String sObjectType) {
        this.action = action;
        this.sObjectType = sObjectType;
        this.userId = UserInfo.getUserId();
    }
    
    public RI_LoggingBuilder(Id userId) {
        this.userId = userId;
    }

    public RI_LoggingBuilder setApiPath(String apiPath) {
        this.apiPath = apiPath;
        return this;
    }

    public RI_LoggingBuilder setSatus(String status) {
        this.status = status;
        return this;
    }

    public RI_LoggingBuilder setDescription(String description) {
        this.description = description;
        return this;
    }

    public RI_LoggingBuilder setNumberOfRecords(Integer numberOfRecords) {
        this.numberOfRecords = numberOfRecords;
        return this;
    }

    public RI_LoggingBuilder setOwnerId(Id ownerId) {
        this.ownerId = ownerId;
        return this;
    }

    public RI_LoggingBuilder setRecordId(String recordId) {
        this.recordId = recordId;
        return this;
    }

    public RI_LoggingBuilder setSObjectType(String sObjectType) {
        this.sObjectType = sObjectType;
        return this;
    }

    // Method to build the RI_Log__c record
    public RI_Log__c build() {
        RI_Log__c logEntry = new RI_Log__c();
        logEntry.Name = this.action + ' - ' + DateTime.now().format();
        logEntry.Action__c = this.action;
        logEntry.API_Path__c = this.apiPath;
        logEntry.Description__c = this.description;
        logEntry.Number_of_Records__c = this.numberOfRecords;
        logEntry.OwnerId = this.ownerId;
        logEntry.Record_ID__c = this.recordId;
        logEntry.SObject_Type__c = this.sObjectType;
        logEntry.User__c = this.userId;
        logEntry.Status__c = this.status;

        return logEntry;
    }
}
