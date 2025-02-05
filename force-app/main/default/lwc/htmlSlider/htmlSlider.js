import { LightningElement, api, track } from 'lwc';

const SLIDE_ORDER = new Map([
    ["heading", 1], ["commitment", 2], ["quoteSummary", 3], 
    ["riskOverview", 4], ["appointedCarriers", 5], ["crossSell", 6], 
    ["thankYou", 7]
]);
const OPTIONAL_SLIDE = new Set(['riskOverview', 'appointedCarriers']);

export default class HtmlSlider extends LightningElement {
    @track slides = [];
    @track selectedSlideMap = new Map(); 
    @track preSelectedSlides = new Set(['heading', 'commitment', 'quoteSummary','riskOverview','appointedCarriers', 'crossSell', 'thankYou']);
    @track currentSlideIndex = 0;
    @track visibleSlides = [];
    @track visibleSlidesCount = 3; // Default, but will update dynamically

    @api dragThreshold = 50;

    _startX = 0;
    _isDragging = false;
    _htmlContents = [];

    connectedCallback() {
        this.resizeObserver = new ResizeObserver(() => {
            this.updateVisibleSlidesCount(); // ✅ Trigger on parent resize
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
            this.hasRendered = true;  // Prevents multiple executions
            this.updateVisibleSlidesCount();
            window.addEventListener('resize', this.updateVisibleSlidesCount);
        }
    }
    

    disconnectedCallback() {
        if (this.resizeObserver) {
            this.resizeObserver.disconnect();
        }
    }
    

    /**
     * Dynamically adjust the number of visible slides based on screen size
     */
    updateVisibleSlidesCount = () => {
        let grandParentContainer = this.template.host.parentNode?.parentNode;
    
    if (!grandParentContainer) {
        console.warn('[HtmlSlider] Grandparent container not found.');
        return;
    }

    let containerWidth = grandParentContainer.clientWidth;
    let slidesCount = 5; // Default for large containers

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
        console.log("container Width ",containerWidth);
    
        // ✅ Ensure the element exists before setting attributes
        Promise.resolve().then(() => {
            const slideContainer = this.template.querySelector('.slide-container');
            if (slideContainer) {
                slideContainer.setAttribute('data-visible-slides', slidesCount);
            } else {
                console.warn('[HtmlSlider] Slide container not found in updateVisibleSlidesCount');
            }
        });
    
        this.updateVisibleSlides();
        this.renderCurrentSlide();
    };
    

    @api
    get htmlContents() {
        return this._htmlContents;
    }
    @api
    get selectedSlideCount(){
        return Array.from(this.selectedSlideMap.keys()).length;
    }

    @api get isFirstSlide() {
        return this.currentSlideIndex === 0;
    }
    
    @api get isLastSlide() {
        return this.currentSlideIndex === this.slides.length - 1;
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

    _initializeSlides(contents) {
        if (!contents || !Array.isArray(contents) || contents.length === 0) {
            console.error('[HtmlSlider] No valid slides provided:', contents);
            return;
        }
    
        this.slides = contents.map((content, index) => ({
            id: `slide-${index}`,
            imageId: content.imageId || `unknown-${index}`,
            html: content.image ? `<img src="${content.image}" alt="${content.imageId}" height="300" width="230">` : '',
            order: SLIDE_ORDER.get(content.imageId) || 99,
            selectable: content.selectable !== false,
            slideClassValue: '',
            indicatorClassValue: ''
        })).sort((a, b) => a.order - b.order);
    
        // Ensure selectedSlideMap is correctly initialized
        this.preSelectedSlides.forEach(imageId => {
            if (!this.selectedSlideMap.has(imageId)) {
                this.selectedSlideMap.set(imageId, 0); 
            }
        });
    
        // Update selectedSlideMap indices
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
    
        const startIndex = this.currentSlideIndex; // Start from the current slide, no centering
        this.visibleSlides = this.slides.slice(startIndex, startIndex + this.visibleSlidesCount);
    
        // Ensure the visible slides don't exceed the array length
        if (this.visibleSlides.length < this.visibleSlidesCount) {
            this.visibleSlides = this.slides.slice(-this.visibleSlidesCount);
        }
    
        this._updateSlideClasses();
    }
    

    renderCurrentSlide() {
        setTimeout(() => {
            const slideElements = this.template.querySelectorAll('.html-preview[data-slide-id]');
            slideElements.forEach((el, index) => {
                const slide = this.visibleSlides[index];
    
                // Prevent unnecessary overwrites (Only update if needed)
                if (slide && el && el.innerHTML.trim() !== slide.html.trim()) {
                    el.innerHTML = slide.html || '';
                    el.offsetHeight; // Forces reflow to apply changes smoothly
                }
            });
        }, 0);
    }

    _navigate(direction) {
        const newIndex = this.currentSlideIndex + direction;
    
        // Prevent navigation beyond the first and last slides
        // Prevent unnecessary updates when clicking beyond valid indexes
        if (newIndex < 0 || newIndex >= this.slides.length || newIndex === this.currentSlideIndex) {
            return;
        }

        this.currentSlideIndex = newIndex;

        // Check if the new index actually changes the visible slides
        const newVisibleSlides = this.slides.slice(newIndex, newIndex + this.visibleSlidesCount);

        // Only update if the visible slides are different (prevents flicker)
        if (JSON.stringify(this.visibleSlides) !== JSON.stringify(newVisibleSlides)) {
            this.visibleSlides = newVisibleSlides;
            this.updateVisibleSlides();
            this._updateSlideClasses();
            this.renderCurrentSlide();
        }
    }
    

    navigatePrev() { this._navigate(-1); }
    navigateNext() { this._navigate(1); }

    getSlideClass(imageId, index) {
        return [
            'slide',
            index === this.currentSlideIndex ? 'active' : '',
            this.selectedSlideMap.has(imageId) ? 'selected' : ''
        ].filter(Boolean).join(' ');
    }

    getIndicatorClass(slide) {
        return slide.imageId === this.slides[this.currentSlideIndex]?.imageId ? 'indicator active' : 'indicator';
    }

    handleSlideClick(event) {
        const imageId = event.currentTarget.dataset.imageId;
        const clickedIndex = parseInt(event.currentTarget.dataset.index, 10);

        // Only allow toggling if the slide is in OPTIONAL_SLIDE
        if (!OPTIONAL_SLIDE.has(imageId)) {
            return; // Prevents selection change for non-optional slides
        }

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

    handleIndicatorClick(event) {
        const index = parseInt(event.target.dataset.index, 10);
        if (this.slides[index]?.selectable) {
            this.currentSlideIndex = index;
            this.updateVisibleSlides();
            this.renderCurrentSlide();
        }
    }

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
