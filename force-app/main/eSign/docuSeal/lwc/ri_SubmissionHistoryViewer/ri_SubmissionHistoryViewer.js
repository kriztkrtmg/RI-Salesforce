import { LightningElement, wire, track, api } from 'lwc';
import { refreshApex } from '@salesforce/apex';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getSubmissions from '@salesforce/apex/RI_DocuSealSubmissionController.getSubmissions';
import getDocumentUrls from '@salesforce/apex/RI_DocuSealSubmissionController.getDocumentUrls';

export default class Ri_SubmissionHistoryViewer extends LightningElement {
    @api recordId;
    @track submissions;
    @track error;
    @track documentUrlsMap = new Map(); // Store URLs for each submission
    wiredSubmissionsResult;

    @wire(getSubmissions, { policyId: '$recordId' })
    async wiredSubmissions(result) {
        this.wiredSubmissionsResult = result;
        const { error, data } = result;
        
        if (data) {
            // First process the basic submission data
            this.submissions = await Promise.all(data.map(async submission => {
                const lastEventDate = this.determineLastEventDate(submission);
                let downloadFiles = [];
                
                if (submission.Status__c === 'Completed') {
                    try {
                        this.documentUrlsMapList = await getDocumentUrls({ submissionId: submission.Submission_ID__c });
                        downloadFiles = this.getRowActions(this.documentUrlsMapList); 
                    } catch (error) {
                        console.error('Error fetching document URLs:', error);
                    }
                }

                if (downloadFiles.length === 0) {
                    downloadFiles = [{
                        label: 'No files available',
                        name: 'download',
                        disabled: true,
                        iconName: 'utility:download'
                    }];
                }

                return {
                    ...submission,
                    lastEventDate: this.formatDate(lastEventDate),
                    showDeclineReason: submission.Status__c === 'Declined',
                    downloadFiles,
                    hasDownloadFiles: downloadFiles.length > 0
                };
            }));
            
            this.error = undefined;
        } else if (error) {
            this.error = error;
            this.submissions = undefined;
        }
    }

    getRowActions(documentUrlsMapList) {
        const uniqueFiles = new Map(); // Use Map to prevent duplicates

        if (documentUrlsMapList && documentUrlsMapList.length > 0) {
            documentUrlsMapList.forEach(documentMap => {
                Object.entries(documentMap).forEach(([key, value]) => {
                    // Only add if this file type hasn't been added yet
                    if (!uniqueFiles.has(key)) {
                        uniqueFiles.set(key, {
                            label: `Download ${key}`,
                            name: 'download',
                            value: value,
                            iconName: 'utility:download'
                        });
                    }
                });
            });
        }

        return Array.from(uniqueFiles.values());
    }

    determineLastEventDate(submission) {
        if (submission.Declined_At__c) return submission.Declined_At__c;
        if (submission.Completed_At__c) return submission.Completed_At__c;
        if (submission.Opened_At__c) return submission.Opened_At__c;
        return submission.Sent_At__c;
    }

    formatDate(dateString) {
        if (!dateString) return '';
        const date = new Date(dateString);
        const options = { 
            hour: '2-digit', 
            minute: '2-digit', 
            day: '2-digit', 
            month: '2-digit', 
            year: '2-digit' 
        };
        return date.toLocaleString('en-GB', options).replace(',', '');
    }

    get columns() {
        const columns = [            
            { 
                label: 'Document Type', 
                fieldName: 'Document_Type__c' ,
                sortable: true
            },
            { 
                label: 'Status', 
                fieldName: 'Status__c' ,
                sortable: true
            },
            { 
                label: 'Last Event Date', 
                fieldName: 'lastEventDate' ,
                sortable: true
            }
        ];

        if (this.submissions?.some(sub => sub.Status__c === 'Declined')) {
            columns.push({ 
                label: 'Decline Reason', 
                fieldName: 'Decline_Reason__c',
                hideDefaultActions: true,
                sortable: true
            });
        }
        if (this.submissions?.some(sub => sub.hasDownloadFiles)) {
            columns.push(
                {
                    type: 'action',
                    typeAttributes: { 
                    rowActions: { fieldName: 'downloadFiles' },
                    menuAlignment: 'auto'
                    }
                });
        }
        return columns;
    }

    handleSort(event) {
        this.sortBy = event.detail.fieldName;
        this.sortDirection = event.detail.sortDirection;
        this.sortData();
    }

    sortData() {
        const cloneData = [...this.submissions];
        cloneData.sort((a, b) => {
            const aValue = this.getSortValue(a[this.sortBy]);
            const bValue = this.getSortValue(b[this.sortBy]);
            
            return this.sortDirection === 'asc' ? 
                aValue > bValue ? 1 : -1 :
                bValue > aValue ? 1 : -1;
        });
        this.submissions = cloneData;
    }

    getSortValue(value) {
        // Handle different types of values for sorting
        if (value === null || value === undefined) return '';
        if (value instanceof Date) return value.getTime();
        return value.toString().toLowerCase();
    }
    
    @api handleRefresh() {
        return refreshApex(this.wiredSubmissionsResult);
    }

    handleRowAction(event) {
        const action = event.detail.action;
        
        if (action.name === 'download' && action.value) {
            try {
                // Open URL in new tab
                window.open(action.value, '_blank', 'noopener,noreferrer');
            } catch (error) {
                console.error('Error opening URL:', error);
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Error',
                        message: 'Error downloading document',
                        variant: 'error'
                    })
                );
            }
        }
    }
}