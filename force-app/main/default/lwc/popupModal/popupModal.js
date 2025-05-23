import { LightningElement, api, track } from 'lwc';

export default class PopupModal extends LightningElement {
    @api isOpen = false;
    @api width; // Optional width parameter (e.g., "800px", "50vw", "600px")
    @track isClosing = false;
    @track isOpening = false;
    scrollPosition = 0;

    get backdropClass() {
        return `custom-backdrop ${this.isOpen ? 'open' : ''} ${this.isClosing ? 'closing' : ''} ${this.isOpening ? 'opening' : ''}`;
    }

    get containerClass() {
        return `modal-container ${this.isOpen ? 'open' : ''} ${this.isClosing ? 'closing' : ''} ${this.isOpening ? 'opening' : ''}`;
    }

    // Computed style for custom width
    get containerStyle() {
        const modalWidth = this.width || '700px';
        return `width: ${modalWidth};`;
    }

    renderedCallback() {
        if (this.isOpen && !this.isClosing) {
            this.isOpening = true;
            // Save current scroll position
            this.scrollPosition = window.scrollY;
            // Apply styles to prevent scrolling
            this.disableBodyScroll();
            setTimeout(() => {
                this.isOpening = false;
            }, 300);
        } else if (!this.isOpen && !this.isOpening) {
            // Re-enable scrolling
            this.enableBodyScroll();
        }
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

    handleClose() {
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
    }
}