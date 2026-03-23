import { LightningElement, api, track, wire } from "lwc";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import USER_ID from "@salesforce/user/Id";
import createTemplate from "@salesforce/apex/RI_DocuSealTemplateController.createTemplate";
import fetchPDF from "@salesforce/apex/RI_DocuSealSubmissionController.fetchPDF";
import generateEmailPreview from "@salesforce/apex/RI_ProposalEmailHelper.generateEmailPreview";
import generatePagePreview from "@salesforce/apex/RI_ProposalVisualForcePageHelper.generatePagePreview";
import getContactsForRecord from "@salesforce/apex/RI_EmailController.getContactsForRecord";
import getSelectedDocIds from "@salesforce/apex/RI_QuickProposal.getSelectedDocIds";
import sendEmailWithFiles from "@salesforce/apex/RI_EmailController.sendEmailWithFiles";

/**
 * @description Reusable email preview, PDF generation, and send modal for proposals.
 *              Accepts policiesAndProposals map, selectedProposals, selectedSlides,
 *              contactId, and policyId (for whatId on send).
 *              Works for both single-policy (ri_quickProposal) and multi-policy (ri_quickCreateProposal).
 *
 * Usage:
 *   <c-ri_proposal-email-send-modal
 *       policies-and-proposals={policiesAndProposalsMap}
 *       selected-proposals={selectedProposalRows}
 *       selected-slides={selectedSlidesArray}
 *       policy-id={primaryPolicyId}
 *       policy-name={primaryPolicyName}
 *       account-id={accountId}
 *       onsendsuccess={handleSendSuccess}
 *       onclose={handleEmailModalClose}
 *   ></c-ri_proposal-email-send-modal>
 *
 * Events fired:
 *   - sendsuccess: no payload — email sent successfully
 *   - close: no payload — modal closed without sending
 */
export default class Ri_proposalEmailSendModal extends LightningElement {
	// ============================================================
	// API Properties
	// ============================================================

	/** Primary policy ID — used as whatId for email sending */
	@api policyId;

	/** Primary policy name — used for PDF template naming fallback */
	@api policyName;

	/** Contact name — used as the PDF file name when available */
	@api contactName;

	/** Account ID — used for logging */
	@api accountId;

	/** Whether the selected proposal is already won — blocks send if true */
	@api isProposalWon = false;

	/**
	 * Map of policyId -> list of proposalIds.
	 * Triggers the full email preview + PDF flow when set to non-null.
	 */
	_policiesAndProposals = null;
	@api
	get policiesAndProposals() {
		return this._policiesAndProposals;
	}
	set policiesAndProposals(value) {
		this._policiesAndProposals = value;
		if (value && Object.keys(value).length > 0) {
			this.resetState();
			this.initializeFlow();
		} else {
			this.showModal = false;
		}
	}

	/** Flat list of selected proposal row maps (used by email helper) */
	_selectedProposals = [];
	@api
	get selectedProposals() {
		return this._selectedProposals;
	}
	set selectedProposals(value) {
		this._selectedProposals = value || [];
	}

	/** Selected slide keys from the preview modal */
	_selectedSlides = [];
	@api
	get selectedSlides() {
		return this._selectedSlides;
	}
	set selectedSlides(value) {
		this._selectedSlides = value || [];
	}

	/** Reply-to email address (from policy producer) */
	@api replyToEmailAddress = "";

	// ============================================================
	// Tracked Properties
	// ============================================================

	@track showModal = false;
	@track isLoading = false;
	@track isSuccess = false;
	@track isError = false;
	@track isDisabledSend = true;

	@track contacts = [];
	@track selectedContactId = "";
	@track subject = "";
	@track emailBodyHtml = "";
	@track emailBodyPlain = "";
	@track introductoryComment = "";
	@track recommendationText = "";

	// Non-tracked internal state
	toEmailAddress = "";
	additionalParams = [];
	docIds = [];
	templateResponse = "";
	proposalHtmlContent = "";
	pdfBase64 = "";
	pdfFileName = "";
	base64Files = [];

	// ============================================================
	// Wire: Fetch contacts for the primary policy
	// ============================================================

	@wire(getContactsForRecord, { recordId: "$policyId" })
	wiredContacts({ data, error }) {
		if (data && data.length > 0) {
			this.contacts = data.map((contact) => ({
				label: `${contact.Name} - ${contact.Email}`,
				value: contact.Id,
				email: contact.Email
			}));
			this.selectedContactId = this.contacts[0].value;
			this.toEmailAddress = this.contacts[0].email;
		} else if (error) {
			console.error("Error fetching contacts:", error);
			this.contacts = [];
			this.selectedContactId = "";
		}
	}

	// ============================================================
	// Core Flow
	// ============================================================

	resetState() {
		this.emailBodyHtml = "";
		this.emailBodyPlain = "";
		this.subject = "";
		this.introductoryComment = "";
		this.recommendationText = "";
		this.additionalParams = [];
		this.docIds = [];
		this.templateResponse = "";
		this.proposalHtmlContent = "";
		this.pdfBase64 = "";
		this.pdfFileName = "";
		this.base64Files = [];
		this.isDisabledSend = true;
		this.isSuccess = false;
		this.isError = false;
	}

	/**
	 * Initializes the full flow: fetch doc IDs, generate email preview, generate PDF.
	 * Mirrors ri_quickProposal's handlePreviewProposalWrapper.
	 */
	async initializeFlow() {
		this.isLoading = true;
		this.showModal = true;
		this.dispatchEvent(new CustomEvent("loadingchange", { detail: { isLoading: true } }));

		try {
			// Step 1: Fetch doc IDs for proposals
			await this.fetchDocIds();

			// Step 2: Generate email preview and PDF in parallel
			await Promise.all([
				this.generateEmail(),
				this.generatePDF()
			]);
		} catch (error) {
			console.error("Error initializing email/send flow:", error);
		} finally {
			this.isLoading = false;
			this.dispatchEvent(new CustomEvent("loadingchange", { detail: { isLoading: false } }));
		}
	}

	// ============================================================
	// Doc IDs
	// ============================================================

	async fetchDocIds() {
		try {
			if (this._selectedProposals.length > 0) {
				this.docIds = await getSelectedDocIds({ quoteDetails: this._selectedProposals });
			}
		} catch (error) {
			console.warn("No Doc IDs found, continuing without:", error);
			this.docIds = [];
		}
	}

	// ============================================================
	// Email Preview Generation
	// ============================================================

	async generateEmail() {
		try {
			const result = await generateEmailPreview({
				selectedProposals: this._selectedProposals,
				additionalParams: this.additionalParams,
				policiesAndProposals: this._policiesAndProposals,
				contactId: this.selectedContactId,
				docIds: this.docIds
			});

			if (result) {
				this.isDisabledSend = false;
				this.emailBodyHtml = result.body;
				this.emailBodyPlain = result.plainBody;
				this.subject = result.subject;
				this.renderEmailBodyPreview();
			}
		} catch (error) {
			this.isDisabledSend = true;
			this.showToast("Error", "No contact found for the selected account.", "error");
			console.error("Error generating email preview:", error);
		}
	}

	renderEmailBodyPreview() {
		// Use setTimeout to allow DOM to render before querying
		// eslint-disable-next-line @lwc/lwc/no-async-operation
		setTimeout(() => {
			const div = this.template.querySelector(".email-preview");
			if (div) {
				div.innerHTML = this.emailBodyHtml;
			}
		}, 0);
	}

	// ============================================================
	// PDF Generation
	// ============================================================

	async generatePDF() {
		try {
			// Step 1: Generate merged HTML via VF page
			const htmlResult = await generatePagePreview({
				policiesAndProposals: this._policiesAndProposals,
				additionalParams: this.additionalParams,
				contactId: this.selectedContactId,
				docIds: this.docIds,
				selectedPageSections: this._selectedSlides
			});

			if (!htmlResult) {
				throw new Error("Failed to generate preview content.");
			}
			this.proposalHtmlContent = htmlResult;

			// Step 2: Create PDF template via DocuSeal
			const templateResult = await createTemplate({
				templateName: this.contactName || this.policyName || "Proposal",
				htmlContent: this.proposalHtmlContent,
				folderName: "Renegade Proposals",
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
								  </body></html>`
				}
			});

			if (templateResult) {
				const parsedResult = JSON.parse(templateResult);
				if (parsedResult.documents && parsedResult.documents.length > 0) {
					this.templateResponse = parsedResult.documents[0].url;
					this.pdfFileName = parsedResult.documents[0].filename;
					// Open PDF in new tab — matches original handlePreviewPDF behaviour
					this.showToast("Info", "The proposal PDF will download shortly...", "info");
					window.open(this.templateResponse, "_blank");
				}
			}
		} catch (error) {
			console.error("Error generating PDF:", error);
			this.showToast("Error", error.body?.message || error.message || "An error occurred.", "error");
		}
	}

	async attachPDF() {
		try {
			if (this.templateResponse) {
				this.pdfBase64 = await fetchPDF({ url: this.templateResponse });
			}
		} catch (error) {
			console.error("Error fetching PDF:", error);
		}
	}

	// ============================================================
	// Event Handlers
	// ============================================================

	handleFieldChange(event) {
		const field = event.target.name;
		const value = event.target.value;

		if (field === "selectedContactId") {
			this.selectedContactId = value;
			this.toEmailAddress = this.contacts.find((c) => c.value === value)?.email || "";
			this.regenerateEmail();
		} else if (field === "subject") {
			this.subject = value;
		} else if (field === "introductoryComment") {
			this.introductoryComment = value.replace(/^<p>|<\/p>$/g, "");
			this.additionalParams = [
				{ introductoryComment: this.introductoryComment },
				{ recommendationText: this.recommendationText }
			];
			this.regenerateEmail();
		} else if (field === "recommendationText") {
			this.recommendationText = value.replace(/^<p>|<\/p>$/g, "");
			this.additionalParams = [
				{ introductoryComment: this.introductoryComment },
				{ recommendationText: this.recommendationText }
			];
			this.regenerateEmail();
		}
	}

	/**
	 * Regenerates email preview when fields change (contact, intro, recommendation).
	 */
	async regenerateEmail() {
		this.isLoading = true;
		try {
			await this.generateEmail();
		} finally {
			this.isLoading = false;
		}
	}

	handleEmailClick() {
		const emailLauncher = this.template.querySelector("c-ri-_-outlook-launcher");
		if (emailLauncher) {
			emailLauncher.subject = this.subject;
			emailLauncher.body = this.emailBodyPlain;
			emailLauncher.to = [this.toEmailAddress];
			emailLauncher.launchOutlookEmail();
		}
	}

	async handleSend() {
		try {
			this.isLoading = true;

			if (this.isProposalWon) {
				this.showToast("Failed to send email", "The selected policy already has one proposal won.", "error");
				this.isLoading = false;
				return;
			}

			// Generate PDF if not cached
			if (!this.templateResponse) {
				await this.generatePDF();
			}

			// Attach PDF as base64
			await this.attachPDF();

			if (this.pdfBase64) {
				this.base64Files = [
					{
						fileName: this.pdfFileName,
						base64String: this.pdfBase64
					}
				];
			}

			await sendEmailWithFiles({
				request: {
					toAddress: null,
					fromAddress: "donotreply@renegadeinsurance.com",
					bccAddress: null,
					ccAddress: null,
					subject: this.subject,
					body: this.emailBodyHtml,
					templateId: null,
					whatId: this.policyId,
					contactId: this.selectedContactId,
					replyTo: this.replyToEmailAddress,
					base64Files: this.base64Files
				}
			});

			this.showToast("Success", "Proposal sent successfully!", "success");

			// Log the action
			const logs = this._selectedProposals.map((proposal) => ({
				action: "Proposal Sent",
				description: "Proposal sent to the customer: " + JSON.stringify(proposal),
				sObjectType: "VRNA__Policy__c",
				status: "Success",
				recordId: this.policyId,
				numberOfRecords: 1,
				ownerId: USER_ID,
				user: USER_ID,
				account: this.accountId,
				contact: this.selectedContactId,
				policy: this.policyId,
				proposedCarrier: proposal.Id
			}));

			this.refs.logger?.log({ tasks: logs });

			this.showModal = false;
			this.dispatchEvent(new CustomEvent("sendsuccess", { detail: { toEmail: this.toEmailAddress } }));
		} catch (error) {
			console.error("Error sending email:", error);
			this.showToast("Error", error.body?.message || error.message || "Error sending proposal.", "error");
		} finally {
			this.isLoading = false;
		}
	}

	handleClose() {
		this.showModal = false;
		this.dispatchEvent(new CustomEvent("close"));
	}

	// ============================================================
	// Helpers
	// ============================================================

	showToast(title, message, variant) {
		this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
	}
}
