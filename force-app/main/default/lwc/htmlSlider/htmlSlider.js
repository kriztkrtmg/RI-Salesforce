import { LightningElement, api, track } from 'lwc';

const SLIDE_ORDER = new Map([
    ["heading", 1], ["commitment", 2], ["quoteSummary", 3],
    ["riskOverview", 4], ["appointedCarriers", 5], ["crossSell", 6],
    ["thankYou", 7]
]);
const OPTIONAL_SLIDE = new Set(['riskOverview', 'appointedCarriers']);

/**
 * Returns true if a slide is optional (toggleable).
 * Matches exact names and prefix patterns (e.g. "riskOverview_a0W...").
 */
function isOptionalSlide(imageId) {
    if (OPTIONAL_SLIDE.has(imageId)) return true;
    for (const name of OPTIONAL_SLIDE) {
        if (imageId.startsWith(name + '_')) return true;
    }
    return false;
}

/**
 * Returns the sort order for a slide imageId.
 * Supports exact matches (e.g. "quoteSummary") and prefix matches
 * for multi-policy keys (e.g. "quoteSummary_a0W...").
 */
function getSlideOrder(imageId) {
    if (SLIDE_ORDER.has(imageId)) {
        return SLIDE_ORDER.get(imageId);
    }
    // Check prefix match — e.g. "quoteSummary_a0W..." → matches "quoteSummary" order
    for (const [key, order] of SLIDE_ORDER) {
        if (imageId.startsWith(key + "_")) {
            return order;
        }
    }
    return 99;
}

/**
 * Returns true if a slide should be pre-selected.
 * Matches exact names and prefix patterns (e.g. "quoteSummary_a0W...").
 */
function isPreSelected(imageId, preSelectedSet) {
    if (preSelectedSet.has(imageId)) {
        return true;
    }
    for (const name of preSelectedSet) {
        if (imageId.startsWith(name + "_")) {
            return true;
        }
    }
    return false;
}

export default class HtmlSlider extends LightningElement {
    @track slides = [];
    @track selectedSlideMap = new Map(); 
    @track preSelectedSlides = new Set(['heading', 'commitment', 'quoteSummary','riskOverview','appointedCarriers', 'crossSell', 'thankYou']);
    @track visibleSlidesCount = 3; 

    @track isPreviewVisible = false; 
    @track previewImage = '';  
    longPressTimeout;
    @track isLongPressTriggered = false;

    @api dragThreshold = 50;
    _htmlContents = [];

    connectedCallback() {
        this.resizeObserver = new ResizeObserver(() => {
            this.updateVisibleSlidesCount();
        });

        Promise.resolve().then(() => {
            let grandParentContainer = this.template.host.parentNode?.parentNode;
            if (grandParentContainer) {
                this.resizeObserver.observe(grandParentContainer);
            }
        });
    }

    renderedCallback() {
        if (!this.hasRendered) {
            this.hasRendered = true;  
            this.updateVisibleSlidesCount();
            window.addEventListener('resize', this.updateVisibleSlidesCount);
        }
        this.renderCurrentSlide();
    }

    disconnectedCallback() {
        if (this.resizeObserver) {
            this.resizeObserver.disconnect();
        }
    }

    updateVisibleSlidesCount = () => {
        let grandParentContainer = this.template.host.parentNode?.parentNode;
    
        if (!grandParentContainer) {
            console.warn('[HtmlSlider] Grandparent container not found.');
            return;
        }

        let containerWidth = grandParentContainer.clientWidth;
        let slidesCount = 5; 

        if (containerWidth >= 1600) {
            slidesCount = 7;
        } else if (containerWidth >= 1024) {
            slidesCount = 5;
        } else if (containerWidth >= 710) {
            slidesCount = 3;
        } else if (containerWidth >= 600) {
            slidesCount = 2;
        } else {
            slidesCount = 1;
        }

        this.visibleSlidesCount = slidesCount;

        Promise.resolve().then(() => {
            const slideContainer = this.template.querySelector('.slide-container');
            if (slideContainer) {
                slideContainer.setAttribute('data-visible-slides', slidesCount);
            } else {
                console.warn('[HtmlSlider] Slide container not found in updateVisibleSlidesCount');
            }
        });
    };

    @api
    get htmlContents() {
        return this._htmlContents;
    }
    
    @api
    get selectedSlideCount(){
        return Array.from(this.selectedSlideMap.keys()).length;
    }
    set htmlContents(contents) {
        if (!Array.isArray(contents)) {
            console.error('[HtmlSlider] Invalid input: htmlContents must be an array');
            return;
        }

        this._htmlContents = contents;
        this._initializeSlides(contents);
        this._dispatchSlideInitializationEvent();
        this.renderCurrentSlide();
    }

    _initializeSlides(contents) {
        if (!contents || !Array.isArray(contents) || contents.length === 0) {
            console.error('[HtmlSlider] No valid slides provided:', contents);
            return;
        }

        this.slides = contents.map((content, index) => {
            return {
                id: `slide-${index}`,
                imageId: content.imageId || `unknown-${index}`,
                html: content.image ? `<img src="${content.image}" alt="${content.imageId}" height="300" width="300">` : '',
                image: content.image,
                order: getSlideOrder(content.imageId),
                slideClassValue: ''
            };
        }).sort((a, b) => a.order - b.order);

        // Update selectedSlideMap indices
        this.slides.forEach((slide, index) => {
            if (isPreSelected(slide.imageId, this.preSelectedSlides)) {
                this.selectedSlideMap.set(slide.imageId, index);
            }
        });
        this._updateSlideClasses();
    }

    _updateSlideClasses() {
        this.slides = this.slides.map((slide) => {
            return {
                ...slide,
                slideClassValue: this.selectedSlideMap.has(slide.imageId) ? 'slide selected' : 'slide'
            };
        });
    }


    renderCurrentSlide() {
        setTimeout(() => {
            const slideElements = this.template.querySelectorAll('.html-preview[data-slide-id]');
            slideElements.forEach((el, index) => {
                const slide = this.slides[index];
                if (slide && el) {
                    el.innerHTML = slide.html || '';
                    el.offsetHeight; 
                }
            });
        }, 0);
    }

    handleSlideClick(event) {
        // If long-press is detected, ignore the click event
        if (this.isLongPressTriggered) {
            this.isLongPressTriggered = false; // Reset flag
            return;
        }

        const imageId = event.currentTarget.dataset.imageId;

        if (!isOptionalSlide(imageId)) {
            return;
        }

        if (this.selectedSlideMap.has(imageId)) {
            this.selectedSlideMap.delete(imageId);
        } else {
            this.selectedSlideMap.set(imageId, true);
        }

        this.selectedSlideMap = new Map(this.selectedSlideMap);
        this._updateSlideClasses();
        this.renderCurrentSlide();
        this._dispatchSlideChangeEvent();
    }

    handleLongPressStart(event) {
        const imageId = event.currentTarget.dataset.imageId;
        const slide = this.slides.find(s => s.imageId === imageId);

        if (!slide || !slide.image) return;

        // Start long-press detection
        this.longPressTimeout = setTimeout(() => {
            this.isPreviewVisible = true;
            this.previewImage = slide.image;
            this.isLongPressTriggered = true; // Set flag to prevent selection
        }, 300); // Opens preview after 300ms hold
    }

    /** Stops long-press if user releases before threshold */
    handleLongPressEnd() {
        clearTimeout(this.longPressTimeout);
    }

    /** Closes preview when user taps outside */
    closePreview() {
        this.isPreviewVisible = false;
    }

    _dispatchSlideChangeEvent() {
        this.dispatchEvent(new CustomEvent('slidechange', {
            detail: { selectedSlides: Array.from(this.selectedSlideMap.keys()) },
            bubbles: true,
            composed: true
        }));
    }
    _dispatchSlideInitializationEvent() {
        this.dispatchEvent(new CustomEvent('slideinitialize', {
            detail: { selectedSlides: Array.from(this.selectedSlideMap.keys()) },
            bubbles: true,
            composed: true
        }));
    }
}
