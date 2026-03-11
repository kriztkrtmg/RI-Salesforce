import { LightningElement, api, track, wire } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import getRecommendations from '@salesforce/apex/RI_AthenaRecommendationController.getRecommendations';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import POLICY_ACCOUNT_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Account__c';

export default class RiPolicyRecommendations extends LightningElement {
	/** Optional override: "account" | "policy". If not set, record type is auto-detected from recordId. */
	@api context = '';
	_accountId;
	@api
	get accountId() {
		return this._accountId;
	}
	set accountId(value) {
		this._accountId = value;
		if (value && this._recordId == null) this.loadRecommendationsWithIds(value, this.policyId || null);
	}
	@api policyId = null;

	@track recommendations = [];
	@track currentProducts = [];
	@track isLoading = true;
	@track errorMessage = null;
	@track expandedId = null;
	_lastAccountId = null;
	_lastPolicyId = null;

	_recordId;
	@api
	get recordId() {
		return this._recordId;
	}
	set recordId(value) {
		this._recordId = value;
		if (!value) this.isLoading = false;
	}

	/** When recordId is set, wire runs. Policy field on Policy → data. On Account → error, so we treat as account. */
	get effectiveRecordId() {
		return this._recordId && String(this._recordId).length > 0 ? this._recordId : null;
	}

	get shouldShowComponents() {
		return this.recommendations && this.recommendations.length > 0;
	}

	@wire(getRecord, { recordId: '$effectiveRecordId', fields: [POLICY_ACCOUNT_FIELD] })
	wiredRecord({ error, data }) {
		if (!this.effectiveRecordId) return;
		if (data) {
			const accId = getFieldValue(data, POLICY_ACCOUNT_FIELD);
			if (accId) {
				this.errorMessage = null;
				this.loadRecommendationsWithIds(accId, this._recordId);
			} else {
				this.errorMessage = 'No account on policy.';
				this.isLoading = false;
			}
			return;
		}
		if (error) {
			this.errorMessage = null;
			this.loadRecommendationsWithIds(this._recordId, null);
		}
	}

	connectedCallback() {
		if (this.accountId && !this._recordId) this.loadRecommendationsWithIds(this.accountId, this.policyId || null);
		else if (!this._recordId && !this.accountId) this.isLoading = false;
	}

	get hasAccountId() {
		const id = this.accountId || this.recordId;
		return id != null && String(id).length > 0;
	}

	@api
	refresh() {
		if (this._lastAccountId) this.loadRecommendationsWithIds(this._lastAccountId, this._lastPolicyId);
		else this.loadRecommendations();
	}

	loadRecommendations() {
		const accId = this.accountId || this.recordId;
		const polId = this.policyId || null;
		this.loadRecommendationsWithIds(accId, polId);
	}

	loadRecommendationsWithIds(accountId, policyId) {
		if (!accountId) {
			this.isLoading = false;
			this.recommendations = [];
			this.currentProducts = [];
			this.errorMessage = null;
			return;
		}
		this._lastAccountId = accountId;
		this._lastPolicyId = policyId || null;
		this.isLoading = true;
		this.errorMessage = null;
		getRecommendations({ accountId, policyId: policyId || null })
			.then((jsonStr) => {
				this.errorMessage = null;
				const parsed = JSON.parse(jsonStr);
				const data = parsed?.data ?? {};
				const recs = data.recommendations ?? [];
				this.recommendations = (Array.isArray(recs) ? recs : [])
					.filter((r) => r && r.eligible !== false)
					.map((r, idx) => ({
						...r,
						id: r.product + '_' + idx,
						propensityPercent: Math.round((r.propensity_score ?? 0) * 100),
						priorityClass: (r.priority || '').toLowerCase().replace(/_/g, '-'),
						premiumFormatted: this.formatCurrency(r.estimated_premium),
						savingsFormatted: this.formatCurrency(r.estimated_savings)
					}));
				this.currentProducts = data.current_products ?? [];
				this.isLoading = false;
			})
			.catch((err) => {
				this.recommendations = [];
				this.currentProducts = [];
				this.isLoading = false;
				this.errorMessage = err.body?.message || err.message || 'Failed to load recommendations.';
				this.dispatchEvent(
					new ShowToastEvent({
						title: 'Error',
						message: this.errorMessage,
						variant: 'error',
						mode: 'sticky'
					})
				);
			});
	}

	formatCurrency(val) {
		if (val == null || val === '') return '—';
		const n = Number(val);
		if (isNaN(n)) return String(val);
		return new Intl.NumberFormat('en-US', { style: 'currency', currency: 'USD', maximumFractionDigits: 0 }).format(n);
	}

	get hasRecommendations() {
		return this.recommendations && this.recommendations.length > 0;
	}

	get hasError() {
		return this.errorMessage != null && this.errorMessage.length > 0;
	}

	get currentProductsLabel() {
		if (!this.currentProducts || this.currentProducts.length === 0) return '';
		return 'Current products: ' + this.currentProducts.join(', ');
	}

	handleViewDetails(event) {
		const id = event.currentTarget?.dataset?.id;
		this.expandedId = this.expandedId === id ? null : id;
	}

	get cardList() {
		return this.recommendations.map((r, idx) => {
			const isExpanded = this.expandedId === r.id;
			const pct = r.propensityPercent != null ? r.propensityPercent : 0;
			const p = String(r.product || '').toLowerCase();
			const svgPrefix = 'ri_rec_' + idx + '_';
			return {
				...r,
				isExpanded,
				viewDetailsLabel: isExpanded ? 'Hide' : 'View Details',
				productDisplayName: this.capitalizeProduct(r.product),
				productIcon: this.getProductIcon(r.product),
				progressStyle: `width: ${Math.min(100, Math.max(0, pct))}%`,
				isAuto: p === 'auto',
				isFlood: p === 'flood',
				isUmbrella: p === 'umbrella',
				showDefaultIcon: p !== 'auto' && p !== 'flood' && p !== 'umbrella',
				svgPrefix,
				svgClipId: svgPrefix + 'clip',
				svgClipPathUrl: 'url(#' + svgPrefix + 'clip)'
			};
		});
	}

	capitalizeProduct(product) {
		if (!product || typeof product !== 'string') return '';
		return product.charAt(0).toUpperCase() + product.slice(1).toLowerCase();
	}

	getProductIcon(product) {
		if (!product) return 'standard:product';
		const p = String(product).toLowerCase();
		// Map product to icon name: car (auto), house (home/flood), insurance (umbrella), heart (life)
		const map = {
			auto: 'standard:car',
			home: 'standard:home',
			flood: 'standard:home', // house; shows house with water
			umbrella: 'standard:insurance', // excess liability / umbrella
			life: 'utility:heart', // life insurance; renders reliably
			renters: 'standard:home'
		};
		return map[p] || 'standard:product';
	}
}