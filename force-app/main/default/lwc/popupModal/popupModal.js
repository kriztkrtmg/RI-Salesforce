import { LightningElement, api, track } from 'lwc';

export default class PopupModal extends LightningElement {
    @api isOpen = false;
    @api 
    get isLoading() {
        return this._isLoading;
    }
    set isLoading(value) {
        this._isLoading = value;
    }
    _isLoading = false;
    
    @api loadingMessage = 'Loading...';
    
    // Size variants: 'extra-small', 'small', 'medium', 'large', 'xlarge', 'auto'
    @api 
    get size() {
        return this._size;
    }
    set size(value) {
        const validSizes = ['extra-small', 'small', 'medium', 'large', 'xlarge', 'auto'];
        this._size = validSizes.includes(value) ? value : 'small';
    }
    _size = 'small';

    @api allowOverflow = false;
    
    @track isClosing = false;
    @track isOpening = false;
    scrollPosition = 0;
    previousIsOpen = false;

    get backdropClass() {
        return `custom-backdrop ${this.isOpen ? 'open' : ''} ${this.isClosing ? 'closing' : ''} ${this.isOpening ? 'opening' : ''}`;
    }

    get containerClass() {
        const overflow = this.allowOverflow ? 'overflow-visible' : '';
        return `modal-container ${this.isOpen ? 'open' : ''} ${this.isClosing ? 'closing' : ''} ${this.isOpening ? 'opening' : ''} ${this._size} ${overflow}`;
    }

    renderedCallback() {
        // Opened just now
        if (this.isOpen && !this.previousIsOpen) {
            this.isOpening = true;
            this.scrollPosition = window.scrollY;
            this.disableBodyScroll();
            clearTimeout(this.openTimeout);
            this.openTimeout = setTimeout(() => {
                this.isOpening = false;
            }, 300);
        }

        // Closed just now
        if (!this.isOpen && this.previousIsOpen) {
            this.enableBodyScroll();
        }

        // Save current state
        this.previousIsOpen = this.isOpen;
    }

    // Method to disable body scrolling
    disableBodyScroll() {
        document.body.style.overflow = 'hidden';
        document.body.style.position = 'fixed';
        document.body.style.top = `-${this.scrollPosition}px`;
        document.body.style.width = '100%';
        document.body.style.height = '100%';
    }

    // Method to re-enable body scrolling
    enableBodyScroll() {
        document.body.style.removeProperty('overflow');
        document.body.style.removeProperty('position');
        document.body.style.removeProperty('top');
        document.body.style.removeProperty('width');
        document.body.style.removeProperty('height');
        // Restore scroll position
        window.scrollTo(0, this.scrollPosition);
    }

    @api scrollContentToTop() {
        const content = this.template.querySelector('.modal-content');
        if (content) {
            content.scrollTo({ top: 0, behavior: 'smooth' });
        }
    }

    @api handleClose() {
        this.isClosing = true;
        setTimeout(() => {
            this.isClosing = false;
            this.dispatchEvent(new CustomEvent('closemodal'));
        }, 300);
    }

    handleBackdropClick(event) {
        if (event.target.classList.contains('custom-backdrop')) {
            this.handleClose();
        }
    }

    disconnectedCallback() {
        // Ensure scroll is restored if component is destroyed while modal is open
        this.enableBodyScroll();
        // Clear any pending timeouts
        clearTimeout(this.openTimeout);
    }
}