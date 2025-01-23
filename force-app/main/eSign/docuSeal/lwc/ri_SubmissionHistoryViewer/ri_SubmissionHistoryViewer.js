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
                let downloadButtons = [];
                
                if (submission.Status__c === 'Completed') {
                    try {
                        console.log('@@SubmissionID: ' + submission.Submission_ID__c);
                        console.log('@@Type: ' + submission.Document_Type__c);
                        this.documentUrlsMap = await getDocumentUrls({ submissionId: submission.Submission_ID__c });
                        downloadButtons = this.getDownloadButtons(this.documentUrlsMap); 
                    } catch (error) {
                        console.error('Error fetching document URLs:', error);
                    }
                }
                console.log('@@download: '+ JSON.stringify(downloadButtons));

                return {
                    ...submission,
                    lastEventDate: this.formatDate(lastEventDate),
                    showDeclineReason: submission.Status__c === 'Declined',
                    downloadButtons
                };
            }));
            
            this.error = undefined;
        } else if (error) {
            this.error = error;
            this.submissions = undefined;
        }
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

    getDownloadButtons(documentUrlsMap) {
        const buttons = [];
        if (documentUrlsMap.size > 0) {
            documentUrlsMap.forEach((url, name) => {
                buttons.push({
                    label: `Download ${name}`,
                    name: 'download',
                    variant: 'brand',
                    value: url,
                    disabled: submission.Status__c !== 'Completed',
                    class: 'slds-m-right_xx-small'
                });
            });
        } else {
            buttons.push({
                label: 'Download',
                name: 'download',
                variant: 'brand',
                disabled: true
            });
        }
        console.log('@@Buttons: ', JSON.stringify(buttons));
        return buttons;
    }

    get columns() {
        const columns = [            
            { label: 'Document Type', fieldName: 'Document_Type__c' },
            { label: 'Status', fieldName: 'Status__c' },
            { label: 'Last Event Date', fieldName: 'lastEventDate' },
            {
                label: 'Action',
                type: 'button-group',
                typeAttributes: {
                    buttons: { fieldName: 'downloadButtons' },
                    buttonVariant: 'brand',
                    buttonDisabled: { fieldName: 'downloadButtonsDisabled' }
                }
            }

        ];

        if (this.submissions?.some(sub => sub.Status__c === 'Declined')) {
            columns.push({ 
                label: 'Decline Reason', 
                fieldName: 'Decline_Reason__c',
                hideDefaultActions: true
            });
        }

        return columns;
    }

    handleRefresh() {
        return refreshApex(this.wiredSubmissionsResult);
    }

    handleRowAction(event) {
        const { name, value } = event.detail;
        if (name === 'download') {
            try {
                window.open(value, '_blank');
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