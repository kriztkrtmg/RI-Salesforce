import { LightningElement, api, track } from 'lwc';
import sendProposalEmail from '@salesforce/apex/RI_ProposalPDFController.sendProposalEmail';
import createTemplate from '@salesforce/apex/RI_DocuSealTemplateController.createTemplate';
//import sendProposalEmailToAccount from '@salesforce/apex/RI_ProposalPDFController.sendProposalEmailToAccount';



//import updateComparisonHtml from '@salesforce/apex/ProposalPDFController.sendProposalEmail';

export default class RiSmartProposalPreviewSender extends LightningElement {
    @api recordId; // Account ID
    @api selectedPolicies; // Array of { Id, Name }
    @api comparisonSummaryHtml;

    @track isSending = false;
    @track successMessage = '';
    @track errorMessage = '';
    @track proposalHtmlContent = '';
    @track selectedPolicyId = '';
    @track templateResponse = '';
    showQuoteUploaderScreen = false;
    showPreviewSenderScreen = true;
    showAccountSearchScreen = false;

    handlePreview(event) {
        this.isLoading = true; // Start loading indicator
        const policyId = event.target.dataset.id;
        console.log('This is the policy id: ' + policyId);
        console.log('This is the account id: ' + this.recordId);

        sendProposalEmail({ accountId: this.recordId, policyId })
            .then((result) => {
                let proposalPreviewDetails = new Map();
                let pagesMaps = new Map();

                try {
                    if (!result || !this.comparisonSummaryHtml) {
                        throw new Error('Failed to generate preview content.');
                    }

                    const html = this.comparisonSummaryHtml[policyId] || '';
                    
                    console.log('this is the result: ' + result);
                    console.log('this is the next comparison summary html: ' + this.comparisonSummaryHtml);

                    // this.comparisonSummaryHtml = this.comparisonSummaryHtml.replace('```html', '');
                    // this.comparisonSummaryHtml = this.comparisonSummaryHtml.replace('```', '');

                    const cleanedHtml = html.replace('```html', '').replace('```', '');

                    let updatedResult = result.replace('Comparison_Summary_HTML', cleanedHtml);

                    //result = result.replace('Comparison_Summary_HTML', this.comparisonSummaryHtml);
                    console.log('this is the next result: ' + result);
                    // this.proposalHtmlContent = result;
                    this.proposalHtmlContent = updatedResult;
                    this.handleGenerateProposalPDF();
                } catch (error) {
                    this.isLoading = false;
                    console.error('Error in createTemplate:', error);
                    this.showToast(
                        'Error',
                        error.body?.message ||
                            error.message ||
                            'An error occurred.',
                        'error'
                    );
                    return;
                }

            })
            .catch((error) => {
                console.error('Error sending email:', error);
            });
    }

    async handleGenerateProposalPDF() {
        try {
            if (this.proposalHtmlContent) {
                console.log('this is the template response: ' + this.proposalHtmlContent);
                await createTemplate({
                    templateName: this.selectedPolicyId,
                    htmlContent: this.proposalHtmlContent,
                    folderName: 'Renegade Proposals',
                    additionalConfig: {
                        html_footer: `<html><body>
										<p>
										  <span class="pageNumber" 
												style="margin-left: 15px; 
													   margin-bottom: 200px; 
													   background-color: #fff; 
													   font-size: 14px;">
										  </span>
										</p>
									  </body></html>`,
                    },
                })
                    .then((templateResult) => {
                        console.log('Template created.');
                        const parsedResult = JSON.parse(templateResult);

                        if (
                            parsedResult.documents &&
                            parsedResult.documents.length > 0
                        ) {
                            this.templateResponse =
                                parsedResult.documents[0].url;
                                window.open(this.templateResponse, "_blank");
                        } else {
                            throw new Error(
                                'No documents found in the template result.'
                            );
                        }
                    })
                    .catch((error) => {
                        console.error('Error sending email:', error);
                    });
            } else {
                console.log('this is the template response: ' + this.templateResponse);
            }
        } catch (error) {
            console.error(
                'Error while generating proposal PDF:',
                error.message
            );
        }
    }

    async handleSend() {
        this.isSending = true;
        this.successMessage = '';
        this.errorMessage = '';
    
        try {
            const result = await sendProposalEmail({
                accountId: this.recordId,
                policyId: this.selectedPolicyId
            });
            this.successMessage = result;
        } catch (error) {
            this.errorMessage = 'Error sending proposal: ' + (error.body?.message || error.message);
        } finally {
            this.isSending = false;
        }
    }

    handlePrev(){
        this.showQuoteUploaderScreen = true;
        this.showPreviewSenderScreen = false;
    }
    handleHome(){
        this.showAccountSearchScreen = true;
        this.showPreviewSenderScreen = false;
    }
}