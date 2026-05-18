import { LightningElement, wire, track, api } from 'lwc';
import { refreshApex } from '@salesforce/apex';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getSubmissions from '@salesforce/apex/RI_DocuSealSubmissionController.getSubmissions';
import getDocumentUrls from '@salesforce/apex/RI_DocuSealSubmissionController.getDocumentUrls';
import recallSubmission from '@salesforce/apex/RI_DocuSealSubmissionController.recallSubmission';

export default class RiSubmissionHistoryViewer extends LightningElement {

    @api recordId;
    @track submissions;
    @track error;
    @track documentUrlsMapList = new Map(); // Store URLs for each submission
    @track sortDirection = 'asc'; // Initialize sort direction
    @track sortBy; // Initialize sort by field
    wiredSubmissionsResult;

    @track searchTerm = '';
    @track filteredSubmissions = [];
    @track allSubmissions = []; // To store the original data

    @wire(getSubmissions, { parentId: '$recordId' })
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
                        downloadFiles = this.getRowActions(this.documentUrlsMapList, submission.Completed_Document_URL__c);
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

                const submissionWithData = {
                    ...submission,
                    lastEventDate: this.formatDate(lastEventDate),
                    showDeclineReason: submission.Status__c === 'Declined',
                    downloadFiles,
                    hasDownloadFiles: downloadFiles.length > 0
                };

                return {
                    ...submissionWithData,
                    rowActions: this.getRowActionsForSubmission(submissionWithData)
                };
            }));

            this.allSubmissions = this.submissions;
            // Initial filter (which will show all data if no search term)
            this.filterData();
            this.error = undefined;

        } else if (error) {
            this.error = error;
            this.submissions = undefined;
        }
    }

    getRowActions(documentUrlsMapList, completedFormUrl) {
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
        if(completedFormUrl){
            uniqueFiles.set('Completed Form', {
                label: 'Download Completed Form with Audit Trail',
                name: 'download',
                value: completedFormUrl,
                iconName: 'utility:download'
            });
        }

        return Array.from(uniqueFiles.values());
    }

    /**
     * @description Generates row actions for each submission including rescind functionality
     * @param submission The submission record
     * @return Array of row actions
     */
    getRowActionsForSubmission(submission) {
        const actions = [];

        // Add rescind action for submissions that are sent but not completed/declined/cancelled
        if (submission.Status__c === 'Sent' || submission.Status__c === 'Viewed' || submission.Status__c === 'Opened') {
            actions.push({
                label: 'Recall',
                name: 'recall',
                iconName: 'utility:close',
                disabled: false
            });
        }

        // Add download actions if available
        if (submission.downloadFiles && submission.downloadFiles.length > 0) {
            actions.push(...submission.downloadFiles);
        }

        return actions;
    }

    determineLastEventDate(submission) {
        if (submission.Declined_At__c) {return submission.Declined_At__c;}
        if (submission.Completed_At__c) {return submission.Completed_At__c;}
        if (submission.Opened_At__c) {return submission.Opened_At__c;}
        if (submission.Status__c === 'Awaiting') {return submission.CreatedDate;}
        if (submission.Status__c === 'Cancelled') {return submission.Completed_At__c;}
        return submission.Sent_At__c;
    }

    formatDate(dateString) {
        if (!dateString) return '';
        const date = new Date(dateString);
        const options = {
            hour: '2-digit',
            minute: '2-digit',
            day: '2-digit',
            month: 'long',
            year: '2-digit'
        };
        return date.toLocaleString('en-US', options);
    }

    get columns() {
        const columns = [
            {
                label: 'Template Name',
                fieldName: 'Template_Name__c',
                sortable: true,
                wrapText: true
            },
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
                label: 'Recipient Email',
                fieldName: 'Recipient_Email__c',
                sortable: true
            },
            {
                label: 'Last Event Date',
                fieldName: 'lastEventDate' ,
                sortable: true
            }
        ];

        if (this.allSubmissions?.some(sub => sub.Status__c === 'Declined')) {
            columns.push({
                label: 'Decline Reason',
                fieldName: 'Decline_Reason__c',
                hideDefaultActions: true,
                sortable: true
            });
        }
        // Add actions column if there are any submissions with actions
        if (this.allSubmissions?.some(sub => sub.rowActions && sub.rowActions.length > 0)) {
            columns.push({
                type: 'action',
                typeAttributes: {
                    rowActions: { fieldName: 'rowActions' },
                    menuAlignment: 'auto'
                }
            });
        }
        return columns;
    }

    handleSort(event) {
        // If clicking the same column, toggle the direction
        if (this.sortBy === event.detail.fieldName) {
            this.sortDirection = this.sortDirection === 'asc' ? 'desc' : 'asc';
        } else {
            // New column clicked, start with ascending
            this.sortBy = event.detail.fieldName;
            this.sortDirection = 'asc';
        }
        this.sortData();
    }
    sortData() {
        const cloneData = [...this.submissions];
        cloneData.sort((a, b) => {
            const aValue = this.getSortValue(a[this.sortBy]);
            const bValue = this.getSortValue(b[this.sortBy]);

            const isAsc = this.sortDirection === 'asc';
            if (aValue > bValue) {
                return isAsc ? 1 : -1;
            }
            if (aValue < bValue) {
                return isAsc ? -1 : 1;
            }
            return 0;  // values are equal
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
        const row = event.detail.row;

        if (action.name === 'download' && action.value) {
            try {
                // Open URL in new tab
                window.open(action.value, '_blank', 'noopener,noreferrer');
            } catch (error) {
                console.error('@@Error opening URL:', error);
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Error',
                        message: 'Error downloading document',
                        variant: 'error'
                    })
                );
            }
        } else if (action.name === 'recall') {
            this.handleRecallSubmission(row);
        }
    }

    /**
     * @description Handles the recall submission action
     * @param submission The submission record to recall
     */
    async handleRecallSubmission(submission) {
        try {
            await recallSubmission({ submissionId: submission.Submission_ID__c });
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Success',
                    message: 'Submission recalled successfully',
                    variant: 'success'
                })
            );
            // Refresh the data to show updated status
            await this.handleRefresh();
        } catch (error) {
            console.error('@@Error recalling submission:', error);
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Error',
                    message: error.body?.message || 'Error recalling submission',
                    variant: 'error'
                })
            );
        }
    }

    handleSearch(event) {
        this.searchTerm = event.target.value;
        this.filterData();
    }

    filterData() {
        if (this.searchTerm) {
            this.submissions = this.allSubmissions.filter(record =>
                record.Document_Type__c?.toLowerCase().includes(this.searchTerm.toLowerCase())
            );
        } else {
            // If no search term, show all records
            this.submissions = [...this.allSubmissions];
        }

        // If there was a sort applied, maintain it
        if (this.sortBy && this.sortDirection) {
            this.sortData();
        }
    }

    get hasSubmissions() {
        return this.submissions && this.submissions.length > 0;
    }
}