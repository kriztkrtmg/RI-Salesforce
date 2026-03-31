/**
 * @description Search bar component for Quote Assist Pipeline
 * @author      Renegade
 * @group       Quote Assist Pipeline
 */
import { LightningElement, api } from 'lwc';

const DEBOUNCE_DELAY = 300;

export default class QuoteAssistPipelineSearchBar extends LightningElement {
    @api searchTerm = '';

    _debounceTimer = null;

    disconnectedCallback() {
        clearTimeout(this._debounceTimer);
    }

    handleSearch(event) {
        const value = event.target.value;
        this.searchTerm = value;

        clearTimeout(this._debounceTimer);
        // eslint-disable-next-line @lwc/lwc/no-async-operation
        this._debounceTimer = setTimeout(() => {
            this.dispatchSearchEvent();
        }, DEBOUNCE_DELAY);
    }

    handleClearSearch() {
        this.searchTerm = '';
        clearTimeout(this._debounceTimer);
        this.dispatchSearchEvent();
    }

    dispatchSearchEvent() {
        this.dispatchEvent(
            new CustomEvent('search', {
                detail: { searchTerm: (this.searchTerm || '').trim() },
            })
        );
    }
}
