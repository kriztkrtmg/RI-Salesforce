import { LightningElement, api } from 'lwc';
import { createRecord } from 'lightning/uiRecordApi';

export default class Ri_CreateLog extends LightningElement {
    @api
    log(params = {}) {
        const {
            action,
            objectType,
            apiPath,
            status,
            description,
            numberOfRecords,
            ownerId,
            recordId,
            sObjectType,
            user,
            account,
            contact,
            policy
        } = params;

        console.log('Input Parameters:', params);

        const logEntry = {};

        if (action) logEntry.Action__c = action;
        if (objectType) logEntry.objectType = objectType;
        if (apiPath) logEntry.API_Path__c = apiPath;
        if (status) logEntry.Status__c = status;
        if (description) logEntry.Description__c = description;
        if (numberOfRecords !== undefined) logEntry.Number_of_Records__c = numberOfRecords;
        if (ownerId) logEntry.OwnerId = ownerId;
        if (recordId) logEntry.Record_ID__c = recordId;
        if (sObjectType) logEntry.SObject_Type__c = sObjectType;
        if (user) logEntry.User__c = user;
        if (account) logEntry.Account__c = account;
        if (contact) logEntry.Contact__c = contact;
        if (policy) logEntry.Policy__c = policy;

        const recordInput = {
            apiName: 'RI_Log__c',
            fields: logEntry
        };

        createRecord(recordInput)
            .then(result => {
                console.log('Log record created with Id:', result.id);
            })
            .catch(error => {
                console.error('Error creating log record:', error);
            });
    }
}
