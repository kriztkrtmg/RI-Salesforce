import { LightningElement, api } from 'lwc';

export default class Ri_comboxWithAutoComplete extends LightningElement {
    @api classes;
    @api label;
    @api placeholder;

    _options = [];
    @api
    get options() {
        return this._options;
    }
    set options(value) {
        this._options = value || [];
        this.applyFilter();
    }

    searchTerm = '';
    isOpen = false;

    filteredOptions = [];

    _handleOutsideClick;

    constructor() {
        super();
        this._handleOutsideClick = this.handleOutsideClick.bind(this);
    }

    connectedCallback() {
        document.addEventListener('click', this._handleOutsideClick);
    }

    disconnectedCallback() {
        document.removeEventListener('click', this._handleOutsideClick);
    }

    applyFilter() {
        const term = this.searchTerm.toLowerCase();
        this.filteredOptions = this._options.filter(
            (option) => !term || option.label.toLowerCase().includes(term)
        );
    }

    filterOptions(event) {
        this.searchTerm = event.detail.value;
        this.applyFilter();
        this.isOpen = true;
    }

    handleSelectOption(event) {
        event.preventDefault();
        this.dispatchEvent(
            new CustomEvent('selectoption', {
                detail: {
                    value: event.currentTarget.dataset.value,
                    label: event.currentTarget.dataset.label,
                },
            })
        );

        this.searchTerm = '';
        this.isOpen = false;
    }

    get noOptions() {
        return this.filteredOptions.length === 0;
    }

    get dropdownClasses() {
        let cls = 'slds-combobox slds-dropdown-trigger slds-dropdown-trigger_click';
        if (this.isOpen) {
            cls += ' slds-is-open';
        }
        return cls;
    }

    get ariaExpanded() {
        return this.isOpen ? 'true' : 'false';
    }

    handleOutsideClick(event) {
        if (!this.isOpen) return;
        if (!event.composedPath().includes(this.template.host)) {
            this.isOpen = false;
        }
    }

    handleFocus() {
        this.isOpen = true;
    }

    handleBlur() {
        // eslint-disable-next-line @lwc/lwc/no-async-operation
        setTimeout(() => {
            this.isOpen = false;
        }, 200);
    }
}
