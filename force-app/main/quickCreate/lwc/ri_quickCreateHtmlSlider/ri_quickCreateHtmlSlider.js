import { LightningElement, api, track } from 'lwc';

const SLIDE_ORDER = new Map([
    ['heading', 1],
    ['commitment', 2],
    ['quoteSummary', 3],
    ['riskOverview', 4],
    ['appointedCarriers', 5],
    ['crossSell', 6],
    ['thankYou', 7]
]);
const OPTIONAL_SLIDE = new Set(['riskOverview', 'appointedCarriers']);

function isOptionalSlide(imageId) {
    if (OPTIONAL_SLIDE.has(imageId)) return true;
    for (const name of OPTIONAL_SLIDE) {
        if (imageId.startsWith(name + '_')) return true;
    }
    return false;
}

function getSlideOrder(imageId) {
    if (SLIDE_ORDER.has(imageId)) {
        return SLIDE_ORDER.get(imageId);
    }
    for (const [key, order] of SLIDE_ORDER) {
        if (imageId.startsWith(key + '_')) {
            return order;
        }
    }
    return 99;
}

function isPreSelected(imageId, preSelectedSet) {
    if (preSelectedSet.has(imageId)) {
        return true;
    }
    for (const name of preSelectedSet) {
        if (imageId.startsWith(name + '_')) {
            return true;
        }
    }
    return false;
}

/**
 * @description Quick Create variant of htmlSlider.
 *              Identical behaviour but does NOT render the built-in
 *              "Pages selected: X/Y" label — the parent owns that label.
 */
export default class Ri_quickCreateHtmlSlider extends LightningElement {
    @track slides = [];
    @track selectedSlideMap = new Map();
    @track preSelectedSlides = new Set([
        'heading',
        'commitment',
        'quoteSummary',
        'riskOverview',
        'appointedCarriers',
        'crossSell',
        'thankYou'
    ]);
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
            this.resizeObserver.observe(this.template.host);
        });
    }

    renderedCallback() {
        if (!this.hasRendered) {
            this.hasRendered = true;
            this.updateVisibleSlidesCount();
        }
        this.renderCurrentSlide();
    }

    disconnectedCallback() {
        if (this.resizeObserver) {
            this.resizeObserver.disconnect();
        }
    }

    updateVisibleSlidesCount = () => {
        const containerWidth = this.template.host.clientWidth || 0;

        let slidesCount;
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
            }
        });
    };

    @api
    get htmlContents() {
        return this._htmlContents;
    }

    @api
    get selectedSlideCount() {
        return Array.from(this.selectedSlideMap.keys()).length;
    }

    set htmlContents(contents) {
        if (!Array.isArray(contents)) {
            console.error('[ri_quickCreateHtmlSlider] Invalid input: htmlContents must be an array');
            return;
        }

        this._htmlContents = contents;
        this._initializeSlides(contents);
        this._dispatchSlideInitializationEvent();
        this.renderCurrentSlide();
    }

    _initializeSlides(contents) {
        if (!contents || !Array.isArray(contents) || contents.length === 0) {
            console.error('[ri_quickCreateHtmlSlider] No valid slides provided:', contents);
            return;
        }

        this.slides = contents
            .map((content, index) => {
                return {
                    id: `slide-${index}`,
                    imageId: content.imageId || `unknown-${index}`,
                    html: content.image
                        ? `<img src="${content.image}" alt="${content.imageId}" height="300" width="300">`
                        : '',
                    image: content.image,
                    order: getSlideOrder(content.imageId),
                    slideClassValue: ''
                };
            })
            .sort((a, b) => a.order - b.order);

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
        if (this.isLongPressTriggered) {
            this.isLongPressTriggered = false;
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
        const slide = this.slides.find((s) => s.imageId === imageId);

        if (!slide || !slide.image) return;

        this.longPressTimeout = setTimeout(() => {
            this.isPreviewVisible = true;
            this.previewImage = slide.image;
            this.isLongPressTriggered = true;
        }, 300);
    }

    handleLongPressEnd() {
        clearTimeout(this.longPressTimeout);
    }

    closePreview() {
        this.isPreviewVisible = false;
    }

    _dispatchSlideChangeEvent() {
        this.dispatchEvent(
            new CustomEvent('slidechange', {
                detail: { selectedSlides: Array.from(this.selectedSlideMap.keys()) },
                bubbles: true,
                composed: true
            })
        );
    }

    _dispatchSlideInitializationEvent() {
        this.dispatchEvent(
            new CustomEvent('slideinitialize', {
                detail: { selectedSlides: Array.from(this.selectedSlideMap.keys()) },
                bubbles: true,
                composed: true
            })
        );
    }
}
