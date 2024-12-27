import { LightningElement, api, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import getRelatedTasksEventsAndFiles from '@salesforce/apex/RI_AppointmentRequestDataController.getRelatedTasksEventsAndFiles';

export default class RI_AppointmentRequestDetails extends NavigationMixin(LightningElement) {
    @api recordId;
    relatedData = { Tasks: [], Events: [], Files: [] };

    // Flags to track if data is non-empty
    allRecordsNonEmpty = false;
    taskNonEmpty = false;
    eventNonEmpty = false;
    fileNonEmpty = false;

    taskColumns = [
        { label: 'Related To', fieldName: 'requestUrl', type: 'url', typeAttributes: { label: { fieldName: 'RequestName' }, target: '_blank' } },
        { label: 'Task', fieldName: 'taskUrl', type: 'url', typeAttributes: { label: { fieldName: 'Subject' }, target: '_blank' } },
        { label: 'Status', fieldName: 'Status', type: 'text' },
        { label: 'Priority', fieldName: 'Priority', type: 'text' },
        { label: 'Due Date', fieldName: 'ActivityDate', type: 'date' },
        { label: 'Owner', fieldName: 'OwnerName', type: 'text' }
    ];

    eventColumns = [
        { label: 'Related To', fieldName: 'requestUrl', type: 'url', typeAttributes: { label: { fieldName: 'RequestName' }, target: '_blank' } },
        { label: 'Event', fieldName: 'eventUrl', type: 'url', typeAttributes: { label: { fieldName: 'Subject' }, target: '_blank' } },
        { label: 'Start Date Time', fieldName: 'ActivityDateTime', type: 'datetime' },
        { label: 'End Date Time', fieldName: 'EndDateTime', type: 'datetime' },
        { label: 'Location', fieldName: 'Location', type: 'text' },
        { label: 'Description', fieldName: 'Description', type: 'text' },
        { label: 'Owner', fieldName: 'OwnerName', type: 'text' }
    ];

    fileColumns = [
        { label: 'Related To', fieldName: 'requestUrl', type: 'url', typeAttributes: { label: { fieldName: 'RequestName' }, target: '_blank' } },
        { label: 'File Name', fieldName: 'fileUrl', type: 'url', typeAttributes: { label: { fieldName: 'FileName' }, target: '_blank' } },
        { label: 'File Type', fieldName: 'FileType', type: 'text' },
        { label: 'Owner', fieldName: 'OwnerName', type: 'text' }
    ];

    @wire(getRelatedTasksEventsAndFiles, { appointmentId: '$recordId' })
    wiredRelatedData({ error, data }) {
        if (data) {
            this.setRelatedData(data);
        } else if (error) {
            console.error('Error retrieving related data', error);
        }
    }

    setRelatedData(data) {
        // Process tasks, events, and files
        const tasks = this.processTasksAndEvents(data.Tasks);
        const events = this.processTasksAndEvents(data.Events);
        const files = this.processFiles(data.Files);

        // Set relatedData
        this.relatedData = { Tasks: tasks, Events: events, Files: files };

        // Set flags based on data availability (non-empty check)
        this.taskNonEmpty = tasks.length > 0;
        this.eventNonEmpty = events.length > 0;
        this.fileNonEmpty = files.length > 0;

        // Set allRecordsNonEmpty flag if all data arrays are non-empty
        this.allRecordsNonEmpty = this.taskNonEmpty || this.eventNonEmpty || this.fileNonEmpty;
    }

    processTasksAndEvents(items) {
        if (!Array.isArray(items)) return [];
        return items.map(item => ({
            ...item,
            RequestName: item.What ? item.What.Name : null,
            requestUrl: item.What ? `/lightning/r/Request__c/${item.WhatId}/view` : null,
            taskUrl: item.Id ? `/lightning/r/Task/${item.Id}/view` : null,
            eventUrl: item.Id ? `/lightning/r/Event/${item.Id}/view` : null,
            OwnerName: item.Owner ? item.Owner.Name : 'Unknown'
        }));
    }

    processFiles(items) {
        if (!Array.isArray(items)) return [];
        return items.map(item => {
            const isSNote = item.ContentDocument && item.ContentDocument.FileType === 'SNOTE';
            return {
                ...item,
                RequestName: item.LinkedEntity ? item.LinkedEntity.Name : null,
                requestUrl: item.LinkedEntityId
                    ? `/lightning/r/Request__c/${item.LinkedEntityId}/view`
                    : null,
                fileUrl: item.ContentDocument
                    ? isSNote
                        ? `/lightning/o/ContentNote/home?recordId=${item.ContentDocument.Id}`
                        : `/lightning/r/ContentDocument/${item.ContentDocument.Id}/view`
                    : null,
                FileName: item.ContentDocument
                    ? `${item.ContentDocument.Title}.${item.ContentDocument.FileType ? item.ContentDocument.FileType.toLowerCase() : ''}`
                    : 'Unknown File',
                FileType: item.ContentDocument ? item.ContentDocument.FileType : 'Unknown',
                OwnerName: item.ContentDocument && item.ContentDocument.Owner
                    ? item.ContentDocument.Owner.Name
                    : 'Unknown'
            };
        });
    }
}
