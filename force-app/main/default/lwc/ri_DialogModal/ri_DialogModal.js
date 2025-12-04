import { LightningElement, api, track } from 'lwc';

export default class Ri_DialogModal extends LightningElement {
    @api isOpen = false;
    
    // Size variants: 'small', 'medium', 'large'
    @api 
    get size() {
        return this._size;
    }
    set size(value) {
        const validSizes = ['xsmall', 'small', 'medium', 'large', 'xlarge'];
        this._size = validSizes.includes(value) ? value : 'medium';
    }
    _size = 'medium';
    
    @track isClosing = false;
    @track isOpening = false;
    scrollPosition = 0;
    previousIsOpen = false;

    get backdropClass() {
        return `dialog-backdrop ${this.isOpen ? 'open' : ''} ${this.isClosing ? 'closing' : ''} ${this.isOpening ? 'opening' : ''}`;
    }

    get containerClass() {
        return `dialog-container ${this.isOpen ? 'open' : ''} ${this.isClosing ? 'closing' : ''} ${this.isOpening ? 'opening' : ''} size-${this._size}`;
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
            }, 250);
        }

        // Closed just now
        if (!this.isOpen && this.previousIsOpen) {
            this.enableBodyScroll();
        }

        this.previousIsOpen = this.isOpen;
    }

    disableBodyScroll() {
        document.body.style.overflow = 'hidden';
        document.body.style.position = 'fixed';
        document.body.style.top = `-${this.scrollPosition}px`;
        document.body.style.width = '100%';
        document.body.style.height = '100%';
    }

    enableBodyScroll() {
        document.body.style.removeProperty('overflow');
        document.body.style.removeProperty('position');
        document.body.style.removeProperty('top');
        document.body.style.removeProperty('width');
        document.body.style.removeProperty('height');
        window.scrollTo(0, this.scrollPosition);
    }

    handleClose() {
        this.isClosing = true;
        setTimeout(() => {
            this.isClosing = false;
            this.dispatchEvent(new CustomEvent('closemodal'));
        }, 250);
    }

    handleBackdropClick(event) {
        if (event.target.classList.contains('dialog-backdrop')) {
            this.handleClose();
        }
    }

    disconnectedCallback() {
        this.enableBodyScroll();
        clearTimeout(this.openTimeout);
    }
}