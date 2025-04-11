import { LightningElement, api } from 'lwc';
import createLogs from '@salesforce/apex/RI_LoggingController.createLogs';

export default class Ri_CreateLog extends LightningElement {
    @api
    log(params = {}) {
        const { tasks = [] } = params;

        const logsToCreate = (Array.isArray(tasks) && tasks.length > 0) ? tasks : [params];

        const records = logsToCreate.map(task => {
            return {
                Action__c: task.action,
                objectType: task.objectType,
                API_Path__c: task.apiPath,
                Status__c: task.status,
                Description__c: task.description,
                Number_of_Records__c: task.numberOfRecords,
                OwnerId: task.ownerId,
                Record_ID__c: task.recordId,
                SObject_Type__c: task.sObjectType,
                User__c: task.user,
                Account__c: task.account,
                Contact__c: task.contact,
                Policy__c: task.policy,
                Proposed_Carrier__c: task.proposedCarrier
            };
        });

        createLogs({ logs: records })
            .then(() => {
                console.log('Bulk logs created');
            })
            .catch(error => {
                console.error('Error in bulk log creation:', error);
            });
    }
}
