import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import generateHtmlContentForProposalPages from '@salesforce/apex/RI_ProposalVisualForcePageHelper.generateHtmlContentForProposalPages';
import createTemplate from '@salesforce/apex/RI_DocuSealTemplateController.createTemplate';

const PAGE_ORDER = ['heading', 'commitment', 'quoteSummary', 'riskOverview', 'appointedCarriers', 'crossSell', 'thankYou'];

/**
 * @description Quick Create inline proposal preview step.
 *              Renders page thumbnails via htmlSlider without modal chrome.
 *              The parent (ri_quickCreateProposal) owns the header, tooltip, and footer buttons.
 *
 * @api policiesAndProposals - Map<policyId, proposalId[]> — triggers slide generation when set
 * @api contactId           - Contact ID passed to Apex for personalised page content
 * @api getSelectedSlides() - Returns the currently selected slide keys array
 *
 * Events fired:
 *   loadingchange: { detail: { isLoading: boolean } }
 */
export default class Ri_quickProposalPreviewModal extends LightningElement {
    // ============================================================
    // API Properties
    // ============================================================

    _contactId = null;

    @api
    get contactId() {
        return this._contactId;
    }
    set contactId(value) {
        this._contactId = value;
        // policiesAndProposals arrived first but generatePreview() bailed waiting for contactId — retry now
        if (value && this._policiesAndProposals && Object.keys(this._policiesAndProposals).length > 0 && !this.hasSlides && !this.isLoading) {
            this.slides = [];
            this.selectedSlidesArray = [];
            this.generatePreview();
        }
    }

    _policiesAndProposals = null;

    @api
    get policiesAndProposals() {
        return this._policiesAndProposals;
    }
    set policiesAndProposals(value) {
        this._policiesAndProposals = value;
        if (value && Object.keys(value).length > 0) {
            this.slides = [];
            this.selectedSlidesArray = [];
            this.generatePreview();
        }
    }

    // ============================================================
    // Tracked Properties
    // ============================================================

    @track isLoading = false;
    @track slides = [];
    selectedSlidesArray = [];

    // ============================================================
    // Getters
    // ============================================================

    get hasSlides() {
        return this.slides && this.slides.length > 0;
    }

    get pagesSelectedLabel() {
        if (!this.hasSlides) return '';
        return `Pages Selected: ${this.selectedSlidesArray.length}/${this.slides.length}`;
    }

    // ============================================================
    // Preview Generation (mirrors ri_proposalPreviewModal logic)
    // ============================================================

    async generatePreview() {
        this.isLoading = true;
        this.dispatchEvent(new CustomEvent('loadingchange', { detail: { isLoading: true } }));

        const policiesAndProposals = this._policiesAndProposals;
        if (!policiesAndProposals || Object.keys(policiesAndProposals).length === 0) {
            this.isLoading = false;
            this.dispatchEvent(new CustomEvent('loadingchange', { detail: { isLoading: false } }));
            return;
        }

        // contactId is required by the Apex method — defer until it resolves from the wire
        if (!this._contactId) {
            this.isLoading = false;
            this.dispatchEvent(new CustomEvent('loadingchange', { detail: { isLoading: false } }));
            return; // contactId setter will re-trigger generatePreview() when it arrives
        }

        try {
            // Step 1: Generate HTML content from VF pages
            const result = await generateHtmlContentForProposalPages({
                policiesAndProposals,
                contactId: this._contactId
            });

            if (!result) {
                throw new Error('Failed to generate preview content.');
            }

            // Build ordered page keys (Apex Maps are unordered)
            const resultKeys = Object.keys(result);
            const orderedPageKeys = [];
            for (const pageName of PAGE_ORDER) {
                if (pageName === 'quoteSummary' || pageName === 'riskOverview') {
                    if (result[pageName] !== undefined) orderedPageKeys.push(pageName);
                    const prefixed = resultKeys.filter(k => k.startsWith(pageName + '_'));
                    orderedPageKeys.push(...prefixed);
                } else if (result[pageName] !== undefined) {
                    orderedPageKeys.push(pageName);
                }
            }

            // Step 2: Create DocuSeal preview images in parallel
            const templatePromises = orderedPageKeys.map(key =>
                createTemplate({
                    templateName: key,
                    htmlContent: result[key],
                    folderName: 'Renegade Proposals Preview Page',
                    additionalConfig: null
                })
                    .then(templateResult => {
                        const parsed = JSON.parse(templateResult);
                        if (parsed.documents && parsed.documents.length > 0) {
                            return { key, name: parsed.name, imageUrl: parsed.documents[0].preview_image_url };
                        }
                        throw new Error('No documents found in the template result.');
                    })
                    .catch(error => {
                        console.error('Error creating template for page:', key, error);
                        this.dispatchEvent(
                            new ShowToastEvent({
                                title: 'Error',
                                message: error.body?.message || error.message || 'An error occurred.',
                                variant: 'error'
                            })
                        );
                        return null;
                    })
            );

            // Step 3: Wait for all and build slide array in original order
            const results = await Promise.allSettled(templatePromises);
            const resultsByKey = new Map();
            for (const settled of results) {
                if (settled.status === 'fulfilled' && settled.value) {
                    resultsByKey.set(settled.value.key, settled.value);
                }
            }

            this.slides = [];
            for (const key of orderedPageKeys) {
                const entry = resultsByKey.get(key);
                if (entry) {
                    this.slides.push({ image: entry.imageUrl, imageId: entry.name });
                }
            }
        } catch (error) {
            console.error('Error in generatePreview:', error);
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Error',
                    message: error.body?.message || error.message || 'An error occurred.',
                    variant: 'error'
                })
            );
        } finally {
            this.isLoading = false;
            this.dispatchEvent(new CustomEvent('loadingchange', { detail: { isLoading: false } }));
        }
    }

    // ============================================================
    // Event Handlers
    // ============================================================

    handleSlideChange(event) {
        if (event.detail.selectedSlides !== null) {
            this.selectedSlidesArray = event.detail.selectedSlides;
        }
    }

    // ============================================================
    // Public Methods
    // ============================================================

    /**
     * Returns the currently selected slide keys array.
     * Called by the parent when the "Create Proposal" footer button is clicked.
     */
    @api
    getSelectedSlides() {
        return this.selectedSlidesArray;
    }
}
