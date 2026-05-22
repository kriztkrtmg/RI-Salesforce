import { LightningElement, api } from 'lwc';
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

// sessionStorage key holding the per-tab dismissed-filter map.
// Cleared automatically when the browser tab closes — session-scoped only.
const DISMISS_STORAGE_KEY = 'ri_spotlightDismissed';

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
            this._dismissed = value
                ? readDismissedMap()[value] === true
                : false;
        }
    }

    @api
    resetDismiss() {
        this._dismissed = false;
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
            persistDismissedFilterKey(this._filterKey);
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

// Module-private helpers — sessionStorage holds one shared map keyed by filterKey.
function readDismissedMap() {
    try {
        const raw = sessionStorage.getItem(DISMISS_STORAGE_KEY);
        if (!raw) return {};
        const parsed = JSON.parse(raw);
        return parsed && typeof parsed === 'object' ? parsed : {};
    } catch (e) {
        return {};
    }
}

function persistDismissedFilterKey(filterKey) {
    try {
        const dismissed = readDismissedMap();
        if (dismissed[filterKey] === true) return;
        dismissed[filterKey] = true;
        sessionStorage.setItem(DISMISS_STORAGE_KEY, JSON.stringify(dismissed));
    } catch (e) {
        // Non-fatal — UI dismissal still works in-memory for the rest of the page.
    }
}
