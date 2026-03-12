import { LightningElement, api, track } from "lwc";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import generateHtmlContentForProposalPages from "@salesforce/apex/RI_ProposalVisualForcePageHelper.generateHtmlContentForProposalPages";
import createTemplate from "@salesforce/apex/RI_DocuSealTemplateController.createTemplate";

/**
 * @description Reusable proposal preview modal that generates VF page previews as slides.
 *              Accepts a map of policyId -> [proposalIds] so it works for both
 *              single-policy (ri_quickProposal) and multi-policy (ri_quickCreateProposal) flows.
 *
 * Usage:
 *   <c-ri_proposal-preview-modal
 *       policies-and-proposals={policiesAndProposalsMap}
 *       contact-id={contactId}
 *       onpreviewcomplete={handlePreviewComplete}
 *       onpreviewclose={handlePreviewClose}
 *   ></c-ri_proposal-preview-modal>
 *
 * Events fired:
 *   - previewcomplete: { detail: { selectedSlides: [...] } }
 *   - previewclose: no payload
 */
export default class Ri_proposalPreviewModal extends LightningElement {
	// ============================================================
	// API Properties
	// ============================================================

	/**
	 * Map of policyId -> list of proposalIds.
	 * Single policy example:  { "a0W...": ["a5y..."] }
	 * Multi policy example:   { "a0W...": ["a5y..."], "a0X...": ["a5z..."] }
	 */
	@api contactId;

	_policiesAndProposals = null;
	@api
	get policiesAndProposals() {
		return this._policiesAndProposals;
	}
	set policiesAndProposals(value) {
		this._policiesAndProposals = value;
		// When value is set to a non-null map, trigger preview generation
		if (value && Object.keys(value).length > 0) {
			this.slides = [];
			this.selectedSlidesArray = [];
			this.generatePreview();
		} else {
			// Null or empty — reset and hide
			this.showModal = false;
		}
	}

	// ============================================================
	// Tracked Properties
	// ============================================================

	@track showModal = false;
	@track isLoading = false;
	@track slides = [];
	selectedSlidesArray = [];

	// ============================================================
	// Private Methods
	// ============================================================

	async generatePreview() {
		this.isLoading = true;
		this.dispatchEvent(new CustomEvent("loadingchange", { detail: { isLoading: true } }));

		// If slides are already cached, just show the modal
		if (this.slides.length > 0) {
			this.isLoading = false;
			this.dispatchEvent(new CustomEvent("loadingchange", { detail: { isLoading: false } }));
			this.showModal = true;
			return;
		}

		const policiesAndProposals = this._policiesAndProposals;
		if (!policiesAndProposals || Object.keys(policiesAndProposals).length === 0) {
			this.isLoading = false;
			this.dispatchEvent(new CustomEvent("loadingchange", { detail: { isLoading: false } }));
			return;
		}

		try {
			// Step 1: Generate HTML content from VF pages via Apex
			// result is a Map<String, String> — Apex Maps do NOT preserve insertion order,
			// so we define the expected page order here in the LWC
			const result = await generateHtmlContentForProposalPages({
				policiesAndProposals: policiesAndProposals,
				contactId: this.contactId
			});

			if (!result) {
				throw new Error("Failed to generate preview content.");
			}

			// Define expected page order — Apex Map keys are unordered,
			// so we enforce the correct slide sequence here
			const PAGE_ORDER = [
				"heading",
				"commitment",
				"quoteSummary",
				"riskOverview",
				"appointedCarriers",
				"crossSell",
				"thankYou"
			];

			// Build ordered keys: for each page type, find matching keys in result.
			// quoteSummary may have multiple keys (quoteSummary_<policyId>) for multi-policy.
			const resultKeys = Object.keys(result);
			const orderedPageKeys = [];
			for (const pageName of PAGE_ORDER) {
				if (pageName === "quoteSummary") {
					// Exact match first (single-policy), then prefixed matches (multi-policy)
					if (result[pageName] !== undefined) {
						orderedPageKeys.push(pageName);
					}
					const prefixed = resultKeys.filter(
						(k) => k.startsWith("quoteSummary_")
					);
					orderedPageKeys.push(...prefixed);
				} else if (result[pageName] !== undefined) {
					orderedPageKeys.push(pageName);
				}
			}

			// Step 2: Create preview image templates for each page (in parallel)
			const templatePromises = orderedPageKeys.map((key) =>
				createTemplate({
					templateName: key,
					htmlContent: result[key],
					folderName: "Renegade Proposals Preview Page",
					additionalConfig: null
				})
					.then((templateResult) => {
						const parsedResult = JSON.parse(templateResult);
						if (parsedResult.documents && parsedResult.documents.length > 0) {
							return {
								key,
								name: parsedResult.name,
								imageUrl: parsedResult.documents[0].preview_image_url
							};
						}
						throw new Error("No documents found in the template result.");
					})
					.catch((error) => {
						console.error("Error creating template for page:", key, error);
						this.showToast(
							"Error",
							error.body?.message || error.message || "An error occurred.",
							"error"
						);
						return null;
					})
			);

			// Step 3: Wait for all template calls, build slides in original page order
			const results = await Promise.allSettled(templatePromises);

			// Build a lookup from key -> result, then iterate in original order
			const resultsByKey = new Map();
			for (const settled of results) {
				if (settled.status === "fulfilled" && settled.value) {
					resultsByKey.set(settled.value.key, settled.value);
				}
			}

			this.slides = [];
			for (const key of orderedPageKeys) {
				const entry = resultsByKey.get(key);
				if (entry) {
					this.slides.push({
						image: entry.imageUrl,
						imageId: entry.name
					});
				}
			}

			if (this.slides.length > 0) {
				this.showModal = true;
			} else {
				// No slides generated — fire complete immediately so caller can proceed
				this.firePreviewComplete();
			}
		} catch (error) {
			console.error("Error in generatePreview:", error);
			this.showToast("Error", error.body?.message || error.message || "An error occurred.", "error");
		} finally {
			this.isLoading = false;
			this.dispatchEvent(new CustomEvent("loadingchange", { detail: { isLoading: false } }));
		}
	}

	// ============================================================
	// Event Handlers
	// ============================================================

	handleAllSlideEvents(event) {
		if (event.detail.selectedSlides !== null) {
			this.selectedSlidesArray = event.detail.selectedSlides;
		}
	}

	handleDone() {
		this.showModal = false;
		this.firePreviewComplete();
	}

	handleClose() {
		this.showModal = false;
		this.dispatchEvent(new CustomEvent("previewclose"));
	}

	// ============================================================
	// Helper Methods
	// ============================================================

	firePreviewComplete() {
		this.dispatchEvent(
			new CustomEvent("previewcomplete", {
				detail: { selectedSlides: this.selectedSlidesArray }
			})
		);
	}

	showToast(title, message, variant) {
		this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
	}
}
