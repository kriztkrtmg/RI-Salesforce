import { LightningElement, api } from 'lwc';
import userId from '@salesforce/user/Id';
import saveUserFilters from '@salesforce/apex/RI_PipelineCacheController.saveUserFilters';
import loadUserFilters from '@salesforce/apex/RI_PipelineCacheController.loadUserFilters';
import logEvent from '@salesforce/apex/RI_SpotlightAnalyticsLogger.logEvent';

const URGENCY_COLORS = {
    Info: '#3b82f6',
    Warning: '#f59e0b',
    Critical: '#ef4444',
};

const PIPELINE_DEFAULTS = {
    Prospect: {
        title: 'Prospect Pipeline',
        description:
            'Manage every prospect in one place and turn opportunities into closed deals.',
    },
    Cancellation: {
        title: 'Cancellation Pipeline',
        description: 'Pending and recent cancellations.',
    },
    Renewal: {
        title: 'Renewal Pipeline',
        description: 'Upcoming and expired renewals.',
    },
};

// Pipeline-cache "pipeline name" used to store the user's dismissed-banner map.
// Stored under cache key `SpotlightDismiss<userId>` in the `pipelines` Org partition.
const DISMISS_PIPELINE_NAME = 'SpotlightDismiss';

export default class RiSpotlightBanner extends LightningElement {
    @api pipeline;
    @api filterLabel;
    @api filterCopy;
    @api urgency;
    @api learnMoreUrl;

    _filterKey;
    _dismissed = false;

    @api
    get filterKey() {
        return this._filterKey;
    }
    set filterKey(value) {
        if (value !== this._filterKey) {
            this._filterKey = value;
            this._dismissed = false;
            if (value) {
                this.loadDismissedState(value);
            }
        }
    }

    @api
    resetDismiss() {
        this._dismissed = false;
    }

    async loadDismissedState(filterKey) {
        try {
            const dismissed = await this.readDismissedMap();
            if (
                filterKey === this._filterKey &&
                dismissed[filterKey] === true
            ) {
                this._dismissed = true;
            }
        } catch (e) {
            // Cache miss or call failure — leave _dismissed=false.
        }
    }

    async readDismissedMap() {
        if (!userId) return {};
        const result = await loadUserFilters({
            userId,
            pipelineName: DISMISS_PIPELINE_NAME,
        });
        if (!result || !result.success || !result.data) return {};
        try {
            const parsed = JSON.parse(result.data);
            return parsed && typeof parsed === 'object' ? parsed : {};
        } catch (e) {
            return {};
        }
    }

    async persistDismissedFilterKey(filterKey) {
        if (!userId || !filterKey) return;
        try {
            const dismissed = await this.readDismissedMap();
            if (dismissed[filterKey] === true) return; // already stored
            dismissed[filterKey] = true;
            await saveUserFilters({
                userId,
                filterData: JSON.stringify(dismissed),
                pipelineName: DISMISS_PIPELINE_NAME,
            });
        } catch (e) {
            // Non-fatal — UI dismissal stands even if persistence fails.
        }
    }

    get hasActiveFilter() {
        return Boolean(this.filterLabel);
    }

    get isVisible() {
        return !this._dismissed;
    }

    get title() {
        if (this.hasActiveFilter) {
            return this.filterLabel;
        }
        return this.pipelineDefaults.title;
    }

    get description() {
        if (this.hasActiveFilter) {
            return this.filterCopy || '';
        }
        return this.pipelineDefaults.description;
    }

    get effectiveLearnMoreUrl() {
        return this.learnMoreUrl || '';
    }

    get hasLearnMore() {
        return !!this.learnMoreUrl;
    }

    get pipelineDefaults() {
        return (
            PIPELINE_DEFAULTS[this.pipeline] || {
                title: 'Pipeline',
                description: '',
            }
        );
    }

    get color() {
        if (!this.hasActiveFilter) {
            return URGENCY_COLORS.Warning;
        }
        return URGENCY_COLORS[this.urgency] || URGENCY_COLORS.Warning;
    }

    get bannerStyle() {
        const color = this.color;
        if (!this.hasActiveFilter) {
            return (
                'background: linear-gradient(135deg, #fffbeb, #fff5f5); ' +
                'border-color: #fde68a;'
            );
        }
        return (
            `background: linear-gradient(135deg, ${color}0d, ${color}1a); ` +
            `border-color: ${color}40;`
        );
    }

    get accentStyle() {
        return `background: ${this.color};`;
    }

    get headingStyle() {
        return `color: ${this.color};`;
    }

    handleDismiss() {
        this._dismissed = true;
        if (this._filterKey) {
            this.persistDismissedFilterKey(this._filterKey);
        }
        this.fireAnalytics('banner_dismissed');
        this.dispatchEvent(
            new CustomEvent('bannerdismiss', {
                bubbles: true,
                composed: true,
            })
        );
    }

    handleLearnMoreClick() {
        this.fireAnalytics('learn_more_clicked');
    }

    fireAnalytics(eventName) {
        logEvent({
            eventName,
            filterKey: this.filterKey || null,
            pipeline: this.pipeline || null,
            urgency: this.urgency || null,
            recordId: null,
        }).catch(() => {
            // Analytics failures must not disrupt the UX.
        });
    }
}
