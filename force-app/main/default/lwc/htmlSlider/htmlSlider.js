import { LightningElement, api, track } from 'lwc';

const SLIDE_ORDER = new Map([
    ["heading", 1], ["commitment", 2], ["quoteSummary", 3], 
    ["riskOverview", 4], ["appointedCarriers", 5], ["crossSell", 6], 
    ["thankYou", 7]
]);

export default class HtmlSlider extends LightningElement {
    @track slides = [];
    @track selectedSlideMap = new Map(); // { imageId: index }
    @track preSelectedSlides = new Set(['heading', 'commitment', 'quoteSummary', 'crossSell', 'thankYou']);
    @track currentSlideIndex = 0;
    @track visibleSlides = [];

    @api visibleSlidesCount = 3;
    @api dragThreshold = 50;

    _startX = 0;
    _isDragging = false;
    _htmlContents = [];

    /**
     * Getter & Setter for HTML contents
     */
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
    }

    /**
     * Initialize slides and pre-select based on predefined rules
     */
    _initializeSlides(contents) {
        this.slides = contents.map((content, index) => ({
            id: `slide-${index}`,
            imageId: content.imageId,
            html: `<img src="${content.image}" alt="${content.imageId}" height="300" width="230">`,
            order: SLIDE_ORDER.get(content.imageId) || 99,
            selectable: content.selectable !== false,
            slideClassValue: '',
            indicatorClassValue: ''
        })).sort((a, b) => a.order - b.order);

        // ✅ Pre-populate selectedSlideMap with preSelectedSlides, set index = 0 initially
        this.preSelectedSlides.forEach(imageId => {
            if (!this.selectedSlideMap.has(imageId)) {
                this.selectedSlideMap.set(imageId, 0); // Index unknown, will update below
            }
        });

        // ✅ After sorting, update `selectedSlideMap` with correct indices
        this.slides.forEach((slide, index) => {
            if (this.selectedSlideMap.has(slide.imageId)) {
                this.selectedSlideMap.set(slide.imageId, index);
            }
        });

        this.currentSlideIndex = 0;
        this._updateSlideClasses();
        this.updateVisibleSlides();
        this.renderCurrentSlide();
    }

    /**
     * Update slide classes (selection, active state)
     */
    _updateSlideClasses() {
        this.slides.forEach((slide, index) => {
            slide.indicatorClassValue = this.getIndicatorClass(slide);
            slide.slideClassValue = this.getSlideClass(slide.imageId, index);
        });
    }

    /**
     * Update visible slides dynamically
     */
    updateVisibleSlides() {
        if (!this.slides.length) {
            this.visibleSlides = [];
            return;
        }

        const startIndex = this.currentSlideIndex - Math.floor(this.visibleSlidesCount / 2);
        this.visibleSlides = Array.from({ length: this.visibleSlidesCount }, (_, i) => {
            const actualIndex = (startIndex + i + this.slides.length) % this.slides.length;
            return this.slides[actualIndex];
        });

        this._updateSlideClasses();
    }

    /**
     * Render current slide's content
     */
    renderCurrentSlide() {
        setTimeout(() => {
            const slideElements = this.template.querySelectorAll('.html-preview[data-slide-id]');
            slideElements.forEach((el, index) => {
                const slide = this.visibleSlides[index];
                if (slide && el) {
                    el.innerHTML = slide.html || '';
                    el.offsetHeight; // Force reflow
                }
            });
        }, 0);
    }

    /**
     * Navigation handler (Handles both previous & next navigation)
     */
    _navigate(direction) {
        this.currentSlideIndex = (this.currentSlideIndex + direction + this.slides.length) % this.slides.length;
        this.updateVisibleSlides();
        this._updateSlideClasses();
        this.renderCurrentSlide();
    }

    navigatePrev() { this._navigate(-1); }
    navigateNext() { this._navigate(1); }

    /**
     * Get slide class based on selection & active state
     */
    getSlideClass(imageId, index) {
        return [
            'slide',
            index === this.currentSlideIndex ? 'active' : '',
            this.selectedSlideMap.has(imageId) ? 'selected' : ''
        ].filter(Boolean).join(' ');
    }

    /**
     * Get indicator class based on active state
     */
    getIndicatorClass(slide) {
        return slide.imageId === this.slides[this.currentSlideIndex]?.imageId ? 'indicator active' : 'indicator';
    }

    /**
     * Handles user selection of slides
     */
    handleSlideClick(event) {
        const imageId = event.currentTarget.dataset.imageId;
        const clickedIndex = parseInt(event.currentTarget.dataset.index, 10);

        if (this.selectedSlideMap.has(imageId)) {
            this.selectedSlideMap.delete(imageId);
        } else {
            this.selectedSlideMap.set(imageId, clickedIndex);
        }

        this.selectedSlideMap = new Map(this.selectedSlideMap);
        this._updateSlideClasses();
        this.updateVisibleSlides();
        this.renderCurrentSlide();
        this._dispatchSlideChangeEvent();
    }

    /**
     * Handle indicator click (selecting a slide)
     */
    handleIndicatorClick(event) {
        const index = parseInt(event.target.dataset.index, 10);
        if (this.slides[index]?.selectable) {
            this.currentSlideIndex = index;
            this.updateVisibleSlides();
            this.renderCurrentSlide();
        }
    }

    /**
     * Handles user dragging to navigate
     */
    handleMouseDown(event) {
        event.preventDefault();
        this._startX = event.clientX;
        this._isDragging = true;
    }

    handleMouseMove(event) {
        if (!this._isDragging) return;
        const diffX = this._startX - event.clientX;
        if (Math.abs(diffX) > this.dragThreshold) {
            this._navigate(diffX > 0 ? 1 : -1);
            this._isDragging = false;
        }
    }

    handleMouseUp(event) {
        event.preventDefault();
        this._isDragging = false;
    }

    /**
     * Dispatch event for slide changes
     */
    _dispatchSlideChangeEvent() {
        this.dispatchEvent(new CustomEvent('slidechange', {
            detail: { selectedSlides: Array.from(this.selectedSlideMap.keys()) 
            },
            bubbles: true,
            composed: true
        }));
    }

    _dispatchSlideInitializationEvent() {
        this.dispatchEvent(new CustomEvent('slideinitialize', {
            detail: { selectedSlides: Array.from(this.selectedSlideMap.keys()) 
            },
            bubbles: true,
            composed: true
        }));
    }

}
