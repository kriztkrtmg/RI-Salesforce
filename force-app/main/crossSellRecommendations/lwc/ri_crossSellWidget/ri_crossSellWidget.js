import { LightningElement, api, wire, track } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import { NavigationMixin } from 'lightning/navigation';
import getRecommendations from '@salesforce/apex/RI_CrossSellController.getRecommendations';
import POLICY_ACCOUNT_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Account__c';

const POLICY_ICON_MAP = {
    AUTO: 'standard:vehicle',
    'PERSONAL AUTO': 'standard:vehicle',
    HOME: 'standard:home',
    HOMEOWNERS: 'standard:home',
    FLOOD: 'standard:flow',
    UMBRELLA: 'standard:shield',
    'WORKERS COMPENSATION': 'standard:case_wrap_up',
    'GENERAL LIABILITY': 'standard:case_milestone',
    'COMMERCIAL AUTO': 'standard:vehicle'
};

const PRIORITY_CLASS_MAP = {
    CRITICAL: 'priority-badge priority-critical',
    HIGH: 'priority-badge priority-high',
    MEDIUM: 'priority-badge priority-medium',
    LOW: 'priority-badge priority-low'
};

const BEST_TIME_LABELS = {
    AT_RENEWAL: 'At Renewal',
    IMMEDIATELY: 'Immediately',
    AT_NEXT_CONTACT: 'At Next Contact'
};

export default class RiCrossSellWidget extends NavigationMixin(LightningElement) {
    @api recordId;
    @api accountId;
    @api showStartQuoting;

    @track recommendations = [];
    @track isLoading = false;
    @track hasError = false;
    @track errorMessage;
    @track showDetailModal = false;
    @track selectedRecommendation = null;

    get shouldShowStartQuoting() {
        return this.showStartQuoting !== false;
    }

    _resolvedAccountId;

    @wire(getRecord, { recordId: '$recordId', fields: [POLICY_ACCOUNT_FIELD] })
    wiredPolicy({ error, data }) {
        if (data) {
            this._resolvedAccountId = getFieldValue(data, POLICY_ACCOUNT_FIELD);
            this.loadRecommendations();
        } else if (error) {
            if (this.recordId && this.recordId.startsWith('001')) {
                this._resolvedAccountId = this.recordId;
                this.loadRecommendations();
            }
        }
    }

    connectedCallback() {
        if (this.accountId && !this.recordId) {
            this._resolvedAccountId = this.accountId;
            this.loadRecommendations();
        }
    }

    get effectiveAccountId() {
        return this._resolvedAccountId || this.accountId;
    }

    get hasRecommendations() {
        return this.recommendations && this.recommendations.length > 0;
    }

    get showEmptyState() {
        return !this.isLoading && !this.hasError && !this.hasRecommendations;
    }

    get formattedRecommendations() {
        return this.recommendations.map((rec) => {
            const coverageUpper = (rec.coverage_type || '').toUpperCase();
            const priorityUpper = (rec.priority || '').toUpperCase();
            const daysText = rec.days_until_best_time > 0
                ? ' (' + rec.days_until_best_time + ' days)'
                : '';
            const bestTimeLabel = BEST_TIME_LABELS[rec.best_time_to_act] || rec.best_time_to_act;

            return {
                ...rec,
                key: rec.coverage_type,
                displayCoverageType: this.formatCoverageType(rec.coverage_type),
                policyIcon: POLICY_ICON_MAP[coverageUpper] || 'standard:record',
                priorityClass: PRIORITY_CLASS_MAP[priorityUpper] || 'priority-badge priority-low',
                priorityLabel: this.capitalize(rec.priority),
                bestTimeToActLabel: bestTimeLabel + daysText,
                likelihoodBarStyle: 'width: ' + rec.likelihood_to_convert + '%',
                estMonthlyPremiumFormatted: this.formatCurrency(rec.estimated_monthly_premium),
                estSavingsFormatted: this.formatCurrency(rec.estimated_annual_savings / 12)
            };
        });
    }

    async loadRecommendations() {
        if (!this.effectiveAccountId) {
            return;
        }
        this.isLoading = true;
        this.hasError = false;
        try {
            this.recommendations = await getRecommendations({
                accountId: this.effectiveAccountId
            });
        } catch (error) {
            this.hasError = true;
            this.errorMessage = error.body
                ? error.body.message
                : (error.message || 'Failed to load recommendations');
        } finally {
            this.isLoading = false;
        }
    }

    handleViewDetails(event) {
        const coverageType = event.currentTarget.dataset.rec;
        this.selectedRecommendation = this.recommendations.find(
            (r) => r.coverage_type === coverageType
        );
        this.showDetailModal = true;
    }

    handleModalClose() {
        this.showDetailModal = false;
        this.selectedRecommendation = null;
    }

    handleStartQuoting(event) {
        this.showDetailModal = false;
        const coverageType = event.detail.coverageType;
        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: {
                url: '/lightning/n/Quick_Submission?accountId=' + this.effectiveAccountId + '&coverageType=' + coverageType
            }
        });
    }

    formatCoverageType(type) {
        if (!type) {
            return '';
        }
        return type
            .split(/[_\s]+/)
            .map((word) => word.charAt(0).toUpperCase() + word.slice(1).toLowerCase())
            .join(' ');
    }

    formatCurrency(value) {
        if (value == null) {
            return '$0';
        }
        return new Intl.NumberFormat('en-US', {
            style: 'currency',
            currency: 'USD',
            minimumFractionDigits: 0,
            maximumFractionDigits: 0
        }).format(value);
    }

    capitalize(str) {
        if (!str) {
            return '';
        }
        return str.charAt(0).toUpperCase() + str.slice(1).toLowerCase();
    }
}
