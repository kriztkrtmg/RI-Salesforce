import { LightningElement, api } from 'lwc';

export default class Ri_filterSearchSelect extends LightningElement {
    @api placeholder = 'Select...';

    _options = [];
    @api
    get options() {
        return this._options;
    }
    set options(value) {
        this._options = value || [];
    }

    searchTerm = '';
    debouncedSearchTerm = '';
    isOpen = false;
    modalTop = 0;
    modalLeft = 0;
    modalWidth = 0;

    _handleOutsideClick;
    _handleReposition;
    _rafId;
    _debounceTimer;

    constructor() {
        super();
        this._handleOutsideClick = this.handleOutsideClick.bind(this);
        this._handleReposition = this.repositionModal.bind(this);
    }

    connectedCallback() {
        document.addEventListener('click', this._handleOutsideClick, true);
    }

    disconnectedCallback() {
        document.removeEventListener('click', this._handleOutsideClick, true);
        this.removeRepositionListeners();
        clearTimeout(this._debounceTimer);
    }

    get filteredOptions() {
        const term = this.debouncedSearchTerm.toLowerCase();
        if (!term) {
            return this._options;
        }
        return this._options.filter((option) =>
            option.label.toLowerCase().includes(term)
        );
    }

    get hasFilteredOptions() {
        return this.filteredOptions.length > 0;
    }

    get ariaExpanded() {
        return this.isOpen ? 'true' : 'false';
    }

    get modalStyle() {
        return `top:${this.modalTop}px;left:${this.modalLeft}px;width:${this.modalWidth}px;`;
    }

    updateModalPosition() {
        const trigger = this.template.querySelector('.select-trigger');
        if (trigger) {
            const rect = trigger.getBoundingClientRect();
            this.modalTop = rect.bottom + 4;
            this.modalLeft = rect.left;
            this.modalWidth = rect.width;
        }
    }

    repositionModal() {
        if (!this.isOpen) return;
        if (this._rafId) {
            cancelAnimationFrame(this._rafId);
        }
        this._rafId = requestAnimationFrame(() => {
            this.updateModalPosition();
            this._rafId = null;
        });
    }

    addRepositionListeners() {
        window.addEventListener('scroll', this._handleReposition, true);
        window.addEventListener('resize', this._handleReposition);
    }

    removeRepositionListeners() {
        window.removeEventListener('scroll', this._handleReposition, true);
        window.removeEventListener('resize', this._handleReposition);
        if (this._rafId) {
            cancelAnimationFrame(this._rafId);
            this._rafId = null;
        }
    }

    handleTriggerClick() {
        if (this.isOpen) {
            this.closeDropdown();
            return;
        }

        this.updateModalPosition();
        this.searchTerm = '';
        this.debouncedSearchTerm = '';
        this.isOpen = true;
        this._triggerClicked = true;
        this.addRepositionListeners();

        // eslint-disable-next-line @lwc/lwc/no-async-operation
        setTimeout(() => {
            this._triggerClicked = false;
            const input = this.template.querySelector('.search-input');
            if (input) {
                input.focus();
            }
        }, 0);
    }

    handleSearchInput(event) {
        this.searchTerm = event.target.value;
        clearTimeout(this._debounceTimer);
        // eslint-disable-next-line @lwc/lwc/no-async-operation
        this._debounceTimer = setTimeout(() => {
            this.debouncedSearchTerm = this.searchTerm;
        }, 350);
    }

    handleSelectOption(event) {
        event.preventDefault();
        const value = event.currentTarget.dataset.value;
        const label = event.currentTarget.dataset.label;

        this.dispatchEvent(
            new CustomEvent('selectoption', {
                detail: { value, label },
            })
        );

        this.closeDropdown();
    }

    handleOutsideClick(event) {
        if (!this.isOpen || this._triggerClicked) return;

        const path = event.composedPath();
        const trigger = this.template.querySelector('.select-trigger');
        if (path.includes(trigger) || path.includes(this.template.host)) return;

        this.closeDropdown();
    }

    closeDropdown() {
        this.searchTerm = '';
        this.debouncedSearchTerm = '';
        clearTimeout(this._debounceTimer);
        this.isOpen = false;
        this.removeRepositionListeners();
    }
}
