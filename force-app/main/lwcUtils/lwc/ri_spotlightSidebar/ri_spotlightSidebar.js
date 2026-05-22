import { LightningElement, api, wire, track } from 'lwc';
import getFiltersForPipeline from '@salesforce/apex/RI_SpotlightController.getFiltersForPipeline';
import logEvent from '@salesforce/apex/RI_SpotlightAnalyticsLogger.logEvent';

const URGENCY_COLORS = {
    Info: '#3b82f6',
    Warning: '#f59e0b',
    Critical: '#ef4444',
};

export default class RiSpotlightSidebar extends LightningElement {
    @api pipeline;

    @track _activeFilterKey = null;
    @track _filters = [];

    @wire(getFiltersForPipeline, { pipeline: '$pipeline' })
    wiredFilters({ data, error }) {
        console.log(
            '[Spotlight] wire fired for pipeline=' +
                this.pipeline +
                ' data=' +
                (data ? data.length : 'null') +
                ' error=' +
                (error ? JSON.stringify(error) : 'null')
        );
        if (data) {
            this._filters = data;
        } else if (error) {
            console.error('[Spotlight] filter load failed', error);
            this._filters = [];
        }
    }

    @api
    get activeFilterKey() {
        return this._activeFilterKey;
    }
    set activeFilterKey(value) {
        this._activeFilterKey = value || null;
    }

    @api
    reset() {
        if (this._activeFilterKey !== null) {
            this._activeFilterKey = null;
            this.dispatchChange(null, null);
        }
    }

    get hasFilters() {
        return this._filters && this._filters.length > 0;
    }

    get chips() {
        return this._filters.map((f) => {
            const color =
                URGENCY_COLORS[f.Urgency__c] || URGENCY_COLORS.Warning;
            const isActive = this._activeFilterKey === f.Filter_Key__c;
            const border = isActive
                ? `1.5px solid ${color}`
                : '1px solid #e5e7eb';
            const borderLeft = `3px solid ${isActive ? color : color + '30'}`;
            const background = isActive ? `${color}08` : '#ffffff';
            const textColor = isActive ? color : '#374151';
            return {
                filterKey: f.Filter_Key__c,
                label: f.Filter_Label__c,
                urgency: f.Urgency__c,
                isActive,
                cssClass: isActive
                    ? 'spotlight-chip spotlight-chip-active'
                    : 'spotlight-chip',
                style:
                    `border: ${border}; ` +
                    `border-left: ${borderLeft}; ` +
                    `background: ${background}; ` +
                    `color: ${textColor};`,
            };
        });
    }

    handleChipClick(event) {
        const filterKey = event.currentTarget.dataset.filterKey;
        this.toggleFilter(filterKey);
    }

    handleChipKeydown(event) {
        if (event.key === 'Enter' || event.key === ' ') {
            event.preventDefault();
            const filterKey = event.currentTarget.dataset.filterKey;
            this.toggleFilter(filterKey);
        }
    }

    toggleFilter(filterKey) {
        const isActive = this._activeFilterKey === filterKey;
        const next = isActive ? null : filterKey;
        this._activeFilterKey = next;

        const cmt = next
            ? this._filters.find((f) => f.Filter_Key__c === next)
            : null;

        if (next) {
            this.fireAnalytics('filter_selected', cmt);
        } else {
            const previousCmt = this._filters.find(
                (f) => f.Filter_Key__c === filterKey
            );
            this.fireAnalytics('filter_deselected', previousCmt);
        }

        this.dispatchChange(next, cmt);
    }

    fireAnalytics(eventName, cmt) {
        logEvent({
            eventName,
            filterKey: cmt ? cmt.Filter_Key__c : null,
            pipeline: this.pipeline || null,
            urgency: cmt ? cmt.Urgency__c : null,
            recordId: null,
        }).catch(() => {
            // Analytics is fire-and-forget. Never disrupt the UX.
        });
    }

    dispatchChange(filterKey, cmt) {
        this.dispatchEvent(
            new CustomEvent('spotlightfilterchange', {
                detail: {
                    filterKey,
                    pipeline: this.pipeline,
                    urgency: cmt ? cmt.Urgency__c : null,
                    label: cmt ? cmt.Filter_Label__c : null,
                    bannerCopy: cmt ? cmt.Banner_Content__c : null,
                    learnMoreUrl: cmt ? cmt.Learn_More_URL__c : null,
                },
                bubbles: true,
                composed: true,
            })
        );
    }
}
