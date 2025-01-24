import { LightningElement, api, track } from 'lwc';

export default class HtmlSlider extends LightningElement {
    // Private internal storage for slides
    _htmlContents = [];

    // Tracked properties
    @track slides = [];
    @track currentSlideIndex = 0;
    @track visibleSlides = [];

    // Configuration properties
    @api visibleSlidesCount = 3;
    @api dragThreshold = 50;

    // Drag state
    _startX = 0;
    _isDragging = false;

    /**
     * Getter for htmlContents
     * @returns {Array} Current HTML contents
     */
    get htmlContents() {
        return this._htmlContents;
    }

    /**
     * Setter for htmlContents
     * @param {Array} contents - Array of slide content objects
     */
    @api
    set htmlContents(contents) {
        
        // Validate input
        if (!Array.isArray(contents)) {
            console.error('[HtmlSlider] Invalid input: htmlContents must be an array');
            return;
        }
        
        this._htmlContents = contents;

        try {
            // Transform contents
            this.slides = contents.map((content, index) => ({
                id: `slide-${index}`,
                html: content.content || '',
                selectable: content.selectable !== false,
                indicatorClassValue: this.getIndicatorClass(index),
                slideClassValue: this.getSlideClass(index)
            }));

            // Reset current slide index
            this.currentSlideIndex = 0;

            // Initialize visible slides
            this.updateVisibleSlides();

            // Log debugging information
            this._logSliderState('HTML Contents Set');

            // Ensure rendering
            this.renderCurrentSlide();
        } catch (error) {
            console.log('[HtmlSlider] Error setting HTML contents',JSON.stringify(error));
            console.error('[HtmlSlider] Error processing HTML contents', error);
        }
    }

    /**
     * Comprehensive logging method
     * @param {string} message - Log message
     */
    _logSliderState(message) {
        console.group(`[HtmlSlider] ${message}`);
        console.log('Total Slides:', this.slides.length);
        console.log('Visible Slides:', this.visibleSlides.length);
        console.log('Current Slide Index:', this.currentSlideIndex);
        console.log('Slide Details:', this.slides.map(slide => slide.id));
        console.groupEnd();
    }

    /**
     * Update visible slides for infinite scrolling
     */
    updateVisibleSlides() {
        const totalSlides = this.slides.length;
        
        if (totalSlides === 0) {
            this.visibleSlides = [];
            return;
        }

        // Update ALL slides with correct indicator classes
        this.slides = this.slides.map((slide, index) => ({
            ...slide,
            indicatorClassValue: this.getIndicatorClass(index)
        }));

        const startIndex = this.currentSlideIndex - Math.floor(this.visibleSlidesCount / 2);
        
        this.visibleSlides = Array.from({ length: this.visibleSlidesCount }, (_, i) => {
            const actualIndex = (startIndex + i + totalSlides) % totalSlides;
            const slide = this.slides[actualIndex];
            
            // Update slide class with selection state
            return {
                ...slide,
                slideClassValue: this.getSlideClass(
                    i, 
                    actualIndex === this.currentSlideIndex
                )
            };
        });

        this._logSliderState('Visible Slides Updated');
    }

    /**
     * Render current slide content
     */
    renderCurrentSlide() {
        try {
            const slideElements = this.template.querySelectorAll('.html-preview[data-slide-id]');
            
            slideElements.forEach((el, index) => {
                const slide = this.visibleSlides[index];
                if (slide && el) {
                    el.innerHTML = slide.html || '';
                    // Optional: Force reflow
                    el.offsetHeight;
                }
            });

            console.log('[HtmlSlider] Current Slide Rendered', {
                slideIndex: this.currentSlideIndex,
                visibleSlidesCount: this.visibleSlides.length
            });
        } catch (error) {
            console.error('[HtmlSlider] Slide Rendering Error', {
                error,
                visibleSlides: this.visibleSlides
            });
        }
    }

    /**
     * Lifecycle hook for post-render updates
     */
    renderedCallback() {
        // Set CSS variable dynamically
        const slidesWrapper = this.template.querySelector('.slides');
        if (slidesWrapper) {
            slidesWrapper.style.setProperty('--visible-slides', this.visibleSlidesCount);
        }

        this.renderCurrentSlide();
    }

    /**
     * Get slide class based on state
     * @param {number} index - Slide index
     * @param {boolean} isSelected - Whether the slide is selected
     */
    getSlideClass(index, isSelected = false) {
        const isActive = index === Math.floor(this.visibleSlidesCount / 2);
        return [
            'slide',
            isActive ? 'active' : '',
            isSelected ? 'selected' : ''
        ].filter(Boolean).join(' ');
    }

    /**
     * Get indicator class based on state
     */
    getIndicatorClass(index) {
        console.log('Indicator Class Calculation:', {
            currentIndex: this.currentSlideIndex,
            checkingIndex: index,
            isActive: index === this.currentSlideIndex
        });

        return [
            'indicator',
            index === this.currentSlideIndex ? 'active' : ''
        ].filter(Boolean).join(' ');
    }

    /**
     * Navigation methods
     */
    navigatePrev() {
        this.currentSlideIndex = 
            this.currentSlideIndex > 0 
                ? this.currentSlideIndex - 1 
                : this.slides.length - 1;

        // Update slides with correct indicator classes
        this.slides = this.slides.map((slide, index) => ({
            ...slide,
            indicatorClassValue: this.getIndicatorClass(index)
        }));

        this.updateVisibleSlides();
        this.renderCurrentSlide();
        this._dispatchSlideChangeEvent();
    }

    navigateNext() {
        this.currentSlideIndex = 
            (this.currentSlideIndex + 1) % this.slides.length;
         // Update slides with correct indicator classes
        this.slides = this.slides.map((slide, index) => ({
            ...slide,
            indicatorClassValue: this.getIndicatorClass(index)
        }));
        this.updateVisibleSlides();
        this.renderCurrentSlide();
        this._dispatchSlideChangeEvent();
    }

    /**
     * Drag event handlers
     */
    handleMouseDown(event) {
        event.preventDefault();
        this._startX = event.clientX;
        this._isDragging = true;
    }

    handleMouseMove(event) {
        if (!this._isDragging) return;

        const currentX = event.clientX;
        const diffX = this._startX - currentX;

        if (Math.abs(diffX) > this.dragThreshold) {
            diffX > 0 ? this.navigateNext() : this.navigatePrev();
            this._isDragging = false;
        }
    }

    handleMouseUp(event) {
        event.preventDefault();
        this._isDragging = false;
    }

    /**
     * Slide interaction handlers
     */
    handleSlideClick(event) {
        const clickedIndex = parseInt(event.currentTarget.dataset.index, 10);
        const slide = this.visibleSlides[clickedIndex];

        console.group('Slide Click Handler');
        console.log('Clicked Index:', clickedIndex);
        console.log('Visible Slides:', this.visibleSlides);
        console.log('Current Slide Index Before:', this.currentSlideIndex);
    

        if (slide && slide.selectable) {
            // Calculate the absolute index in the slides array
            const absoluteIndex = this.slides.findIndex(s => s.id === slide.id);

            if (absoluteIndex !== -1) {
                // Update current slide index
                this.currentSlideIndex = absoluteIndex;

                // Update slides with selection state
                this.slides = this.slides.map((s, index) => ({
                    ...s,
                    slideClassValue: this.getSlideClass(
                        index, 
                        index === absoluteIndex
                    )
                }));

                // Update visible slides
                this.updateVisibleSlides();
                
                // Render the current slide
                this.renderCurrentSlide();
                
                // Dispatch events
                this._dispatchSlideChangeEvent();
                this._dispatchEvent('slideselect', { 
                    slide: this.slides[absoluteIndex], 
                    index: absoluteIndex 
                });

                // Log selection for debugging
                console.log('Slide Selected:', {
                    index: absoluteIndex,
                    slide: this.slides[absoluteIndex]
                });
            }
        }
        console.groupEnd();

    }

    handleIndicatorClick(event) {
        const index = parseInt(event.target.dataset.index, 10);
        const slide = this.slides[index];

        if (slide.selectable) {
            this.currentSlideIndex = index;

              // Update all slides with indicator classes
            this.slides = this.slides.map((slide, slideIndex) => ({
                ...slide,
                indicatorClassValue: this.getIndicatorClass(slideIndex)
            }));

            this.updateVisibleSlides();
            this.renderCurrentSlide();
            this._dispatchSlideChangeEvent();
        }
    }

    /**
     * Event dispatchers
     */
    _dispatchSlideChangeEvent() {
        console.group('Slide Change Event');
        console.log('Current Slide Index:', this.currentSlideIndex);
        console.log('Total Slides:', this.slides.length);
        console.log('Slides State:', this.slides.map((slide, index) => ({
            index,
            indicatorClass: slide.indicatorClassValue
        })));
        console.groupEnd();
        this._dispatchEvent('slidechange', { 
            currentSlide: this.slides[this.currentSlideIndex],
            index: this.currentSlideIndex 
        });
    }

    _dispatchEvent(eventName, detail) {
        this.dispatchEvent(new CustomEvent(eventName, {
            detail,
            bubbles: true,
            composed: true
        }));

        console.log(`Event Dispatched: ${eventName}`, detail);
    }
}