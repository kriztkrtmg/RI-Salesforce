import { LightningElement, api, track } from 'lwc';
import sendProposalEmail from '@salesforce/apex/ProposalPDFController.sendProposalEmail';
//import updateComparisonHtml from '@salesforce/apex/ProposalPDFController.sendProposalEmail';

export default class SmartProposalPreviewSender extends LightningElement {
    @api recordId; // Account ID
    @api selectedPolicies; // Array of { Id, Name }

    @track isSending = false;
    @track successMessage = '';
    @track errorMessage = '';

    handlePreview(event) {
        const policyId = event.target.dataset.id;
        sendProposalEmail({ accountId: this.recordId, policyId })
        .then(() => {
            // After rendering the PDF server-side via Apex, open it in new tab
            window.open(`/apex/Smart_Proposal_Pages?id=${policyId}`, '_blank');
        })
        .catch(error => {
            console.error('Error rendering PDF before preview:', error);
            // Optional: Show toast or message
        });
    }

    async handleSend() {
        this.isSending = true;
        this.successMessage = '';
        this.errorMessage = '';

        try {
            await sendProposalEmail({ accountId: this.recordId });
            this.successMessage = 'Proposal sent successfully!';
        } catch (error) {
            this.errorMessage = 'Error sending proposal: ' + (error.body?.message || error.message);
        } finally {
            this.isSending = false;
        }
    }
}
