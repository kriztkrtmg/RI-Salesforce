import { LightningElement, api, track, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import getRecommendations from '@salesforce/apex/RI_AthenaRecommendationController.getRecommendations';
import saveFenrisAssetsToAccount from '@salesforce/apex/RI_AthenaQuotingController.saveFenrisAssetsToAccount';
import saveCrossSellHomeProperty from '@salesforce/apex/RI_AthenaQuotingController.saveCrossSellHomeProperty';
import createAccountOrPolicy from '@salesforce/apex/RI_QuickProposal.createAccountOrPolicy';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import POLICY_ACCOUNT_FIELD from '@salesforce/schema/VRNA__Policy__c.VRNA__Account__c';

const MODAL_LOADING_DELAY_MS = 1800;

const CONFIDENCE_THRESHOLDS = { high: 75, medium: 50 };

/**
 * Single source of truth for HOME/Flood details: each row’s `rowKey` matches _buildHomeDetail output;
 * `sourceKeys` are raw `property` JSON keys merged into that row — extras renderer skips them (no duplicate labels).
 */
const HOME_DETAIL_FIELD_SPECS = [
	{
		rowKey: 'property_type',
		label: 'Property Type',
		sourceKeys: ['property_type', 'propertyType', 'use_type', 'useType']
	},
	{ rowKey: 'year_built', label: 'Year Built', sourceKeys: ['year_built', 'yearBuilt'] },
	{
		rowKey: 'square_footage',
		label: 'Square Footage',
		sourceKeys: ['living_area_sqft', 'livingAreaSqft', 'total_area', 'totalArea', 'square_footage', 'squareFootage', 'sqft']
	},
	{ rowKey: 'lot_size', label: 'Lot Size (sq ft)', sourceKeys: ['lot_size', 'lotSize'] },
	{ rowKey: 'bedrooms', label: 'Bedrooms', sourceKeys: ['bedrooms'] },
	{
		rowKey: 'bathrooms',
		label: 'Bathrooms',
		sourceKeys: ['bathrooms', 'partial_bathrooms', 'half_bathrooms', 'full_bathrooms']
	},
	{ rowKey: 'total_rooms', label: 'Total rooms', sourceKeys: ['total_rooms'] },
	{ rowKey: 'building_condition', label: 'Building Condition', sourceKeys: ['building_condition', 'buildingCondition'] },
	{ rowKey: 'building_quality', label: 'Building Quality', sourceKeys: ['building_quality', 'buildingQuality'] },
	{ rowKey: 'construction_type', label: 'Construction', sourceKeys: ['construction_type', 'constructionType'] },
	{ rowKey: 'roof_type', label: 'Roof Type', sourceKeys: ['roof_type', 'roofType'] },
	{ rowKey: 'roof_covering', label: 'Roof Covering', sourceKeys: ['roof_covering', 'roofCovering'] },
	{ rowKey: 'air_conditioning', label: 'Air Conditioning', sourceKeys: ['air_conditioning', 'airConditioning'] },
	{ rowKey: 'heating_type', label: 'Heating', sourceKeys: ['heating_type', 'heatingType'] },
	{ rowKey: 'garage_type', label: 'Garage', sourceKeys: ['garage_type', 'garageType'] },
	{ rowKey: 'garage_num_cars', label: 'Garage spaces', sourceKeys: ['garage_num_cars', 'garageNumCars'] },
	{ rowKey: 'owner_name', label: 'Owner of record', sourceKeys: ['owner_name', 'ownerName'] },
	{ rowKey: 'buildings', label: 'Buildings', sourceKeys: ['buildings'] },
	{ rowKey: 'basement', label: 'Basement', sourceKeys: ['basement'] },
	{ rowKey: 'owner_occupied', label: 'Owner Occupied', sourceKeys: ['owner_occupied', 'ownerOccupied'] },
	{ rowKey: 'units', label: 'Units', sourceKeys: ['units'] },
	{ rowKey: 'stories', label: 'Stories', sourceKeys: ['stories'] },
	{ rowKey: 'pool', label: 'Pool', sourceKeys: ['pool'] },
	{ rowKey: 'flood_zone', label: 'Flood Zone', sourceKeys: ['flood_zone', 'floodZone'] },
	{ rowKey: 'estimated_value', label: 'Est. Value', sourceKeys: ['estimated_value', 'estimatedValue', 'value'] }
];

const HOME_DETAIL_FIELD_ORDER = HOME_DETAIL_FIELD_SPECS.map((s) => [s.rowKey, s.label]);
const HOME_DETAIL_CONSUMED_SOURCE_KEYS = new Set(HOME_DETAIL_FIELD_SPECS.flatMap((s) => s.sourceKeys));

const OPEN_QUOTING_SESSION_KEY = 'VRNA_crossSellOpenQuotingPolicyId';

/** Fenris product key -> VRNA__Policy__c.VRNA__Policy_Type__c (for createAccountOrPolicy) */
const PRODUCT_TO_POLICY_TYPE = {
	auto: 'Personal Auto',
	home: 'Homeowners',
	flood: 'Flood',
	umbrella: 'Personal Umbrella',
	accident: 'Accident',
	animal_liability: 'Animal Liability',
	condominium: 'Condominium',
	dwelling_fire: 'Dwelling Fire',
	earthquake: 'Earthquake',
	excess_flood: 'Excess Flood',
	excess_liability: 'Excess Liability',
	fine_arts: 'Fine Arts',
	glass: 'Glass',
	golf_cart: 'Golf Cart',
	home_protection: 'Home Protection',
	hurricane: 'Hurricane',
	identity_theft: 'Identity Theft',
	installation_builders_risk: 'Installation / Builders Risk',
	mobile_homeowners: 'Mobile Homeowners',
	manufactured_homes: 'Manufactured Homes',
	motorcycle: 'Motorcycle',
	personal_premises_liability: 'Personal & Premises Liability',
	personal_cyber_liability: 'Personal Cyber Liability',
	personal_inland_marine: 'Personal Inland Marine',
	personal_liability: 'Personal Liability',
	personal_package: 'Personal Package',
	pet_insurance: 'Pet Insurance',
	recreational_vehicles: 'Recreational Vehicles',
	roadside_assistance: 'Roadside Assistance',
	scheduled_property: 'Scheduled Property',
	small_farm_ranch: 'Small Farm/Ranch',
	surety: 'Surety',
	travel: 'Travel',
	valuable_papers: 'Valuable Papers',
	watercraft: 'Watercraft',
	wind_policies: 'Wind Policies',
	yacht: 'Yacht',
	renters: 'Renters',
	life: 'Life'
};

export default class RiPolicyRecommendations extends NavigationMixin(LightningElement) {
	/** Backing field for context; setter must not run recommendations before sibling @api props are applied. */
	_context = '';

	@api
	get context() {
		return this._context;
	}
	set context(value) {
		const prevQc = this._isQuickCreateContextValue(this._context);
		this._context = value == null ? '' : value;
		const nextQc = this._isQuickCreateContextValue(this._context);
		if (this.isConnected && !this._recordId && this._accountId && prevQc !== nextQc) {
			Promise.resolve().then(() => this._loadRecommendationsIfAccountOnly());
		}
	}

	_accountId;
	@api
	get accountId() {
		return this._accountId;
	}
	set accountId(value) {
		this._accountId = value;
		// Do not load here synchronously: context may not be set yet (LWC does not guarantee @api assignment order).
		if (this.isConnected && !this._recordId) {
			Promise.resolve().then(() => this._loadRecommendationsIfAccountOnly());
		}
	}
	@api policyId = null;

	@track recommendations = [];
	@track currentProducts = [];
	@track isLoading = true;
	@track errorMessage = null;
	_lastAccountId = null;
	_lastPolicyId = null;

	// Modal state
	@track isModalOpen = false;
	@track isModalLoading = false;
	@track _modalRecId = null;
	/** When set, modal shows this message (and spinner) instead of content during Start Quoting flow */
	@track modalSubmitStatus = null;
	@track modalSubmitVariant = 'info';
	@track modalVehicles = [];
	@track modalDrivers = [];
	@track modalHomeDetails = {};
	@track modalRenterDetails = {};
	@track genericSections = [];

	/** Quick Create: which recommendation panels are collapsed (panelId -> true). Default all expanded. */
	@track _collapsedPanelIds = {};
	/** Quick Create: removed vehicle/driver ids per rec (recId -> { vehicles: { vId: true }, drivers: { dId: true } }). */
	@track _qcRemovedItems = {};
	/** When set, modal auto-triggers Start Quoting after loading (e.g. from Quick Create inline panel) */
	_inlineStartQuotingRecId = null;
	/** Quick Create: rec id while "Add Policy" is in progress (shows loading on that panel's button). */
	@track _creatingPolicyRecId = null;

	/** Record / policy widget : section collapsed ( hidden content ) Open by default. Quick create ignores this  */
	@track _widgetSectionCollapsed = false;

	// Inline status banner (replaces page-level toasts)
	@track _statusMessage = null;
	@track _statusVariant = 'success';
	_statusTimer = null;

	_rawResponseData = null;

	_recordId;
	@api
	get recordId() {
		return this._recordId;
	}
	set recordId(value) {
		this._recordId = value;
		if (!value) this.isLoading = false;
	}

	get effectiveRecordId() {
		return this._recordId && String(this._recordId).length > 0 ? this._recordId : null;
	}

	/** Policy page: hide when no recommendations. Quick Create: show while loading, then hide when no recommendations. */
	get shouldShowComponents() {
		if (this.isQuickCreateContext && this.accountId)
			return this.isLoading || (this.recommendations && this.recommendations.length > 0);
		return this.recommendations && this.recommendations.length > 0;
	}

	get isQuickCreateContext() {
		return this._isQuickCreateContextValue(this._context);
	}

	_isQuickCreateContextValue(ctx) {
		return (ctx || '').toString().toLowerCase() === 'quickcreate';
	}

	/** Record/policy widget content visibility (Quick Create always expanded). */
	get showWidgetCollapsibleContent() {
		if (this.isQuickCreateContext) return true;
		return !this._widgetSectionCollapsed;
	}

	get isWidgetSectionExpanded() {
		return !this._widgetSectionCollapsed;
	}

	get widgetSectionChevron() {
		return this._widgetSectionCollapsed ? 'utility:chevrondown' : 'utility:chevronup';
	}

	handleToggleWidgetSection() {
		if (this.isQuickCreateContext) return;
		this._widgetSectionCollapsed = !this._widgetSectionCollapsed;
	}

	handleWidgetSectionKeydown(event) {
		if (this.isQuickCreateContext) return;
		if (event.key === 'Enter' || event.key === ' ') {
			event.preventDefault();
			this.handleToggleWidgetSection();
		}
	}

	/** True when body content (cards or inline panels) should be visible. Quick Create has no section-level collapse. */
	get showBodyContent() {
		return true;
	}

	/** Inline detail view models for Quick Create (one per recommendation); only used when context is QuickCreate. */
	get quickCreateDetailPanels() {
		if (!this.isQuickCreateContext || !Array.isArray(this.recommendations)) return [];
		const collapsed = this._collapsedPanelIds || {};
		const creatingId = this._creatingPolicyRecId || null;
		const qcRemoved = this._qcRemovedItems || {};
		return this.recommendations.map((rec) => {
			const vm = this._getDetailViewModel(rec);
			const recRemoved = qcRemoved[rec.id] || {};
			const vehicles = (vm.vehicles || []).map((v) => ({
				...v,
				removed: !!(recRemoved.vehicles && recRemoved.vehicles[v.id])
			}));
			const drivers = (vm.drivers || []).map((d) => ({
				...d,
				removed: !!(recRemoved.drivers && recRemoved.drivers[d.id])
			}));
			const isCollapsed = !!collapsed[rec.id];
			const activeVehiclesCount = vehicles.filter((v) => !v.removed).length;
			const activeDriversCount = drivers.filter((d) => !d.removed).length;
			return {
				...vm,
				propensityPercent: vm.propensityPercent != null ? vm.propensityPercent : Math.round((rec.propensity_score ?? 0) * 100),
				vehicles,
				drivers,
				vehiclesCount: activeVehiclesCount,
				driversCount: activeDriversCount,
				isCollapsed,
				isPanelExpanded: !isCollapsed,
				caretLabel: isCollapsed ? 'Expand' : 'Collapse',
				caretSvgClass: isCollapsed ? 'qc-caret-svg qc-caret-collapsed' : 'qc-caret-svg',
				isCreating: creatingId === rec.id
			};
		});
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
		if (this._recordId) {
			return;
		}
		if (!this._accountId) {
			this.isLoading = false;
			this.recommendations = [];
			this.currentProducts = [];
			this.errorMessage = null;
			if (this.isQuickCreateContext) this._dispatchSuggestedLobsChanged();
			return;
		}
		// Defer until after all initial @api values from the parent are committed (especially context for Quick Create).
		Promise.resolve().then(() => this._loadRecommendationsIfAccountOnly());
	}

	/**
	 * Loads recommendations when the widget is used with accountId only (e.g. Quick Create). Policy record pages use @wire instead.
	 */
	_loadRecommendationsIfAccountOnly() {
		if (this._recordId) {
			return;
		}
		if (!this._accountId) {
			this.isLoading = false;
			this.recommendations = [];
			this.currentProducts = [];
			this.errorMessage = null;
			if (this.isQuickCreateContext) this._dispatchSuggestedLobsChanged();
			return;
		}
		this.loadRecommendationsWithIds(this._accountId, this.policyId || null);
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
			if (this.isQuickCreateContext) this._dispatchSuggestedLobsChanged();
			return;
		}
		this._lastAccountId = accountId;
		this._lastPolicyId = policyId || null;
		this.isLoading = true;
		this.errorMessage = null;
		getRecommendations({
			accountId,
			policyId: policyId || null,
			source: this.isQuickCreateContext ? 'newBusiness' : 'policy'
		})
			.then((jsonStr) => {
				this.errorMessage = null;
				const parsed = JSON.parse(jsonStr);
				const data = parsed?.data ?? {};
				this._rawResponseData = data;
				const recs = data.recommendations ?? [];
				// ─── FIX: flatten supporting_details into each rec and keep _sd reference ───
				this.recommendations = (Array.isArray(recs) ? recs : [])
					.filter((r) => r && r.eligible !== false)
					.map((r, idx) => {
						const sd = r.supporting_details || {};
						const p = String(r.product || '').toLowerCase();
						const showStartQuotingOnCard = ['auto', 'home', 'flood'].includes(p);
						return {
							...r,
							...sd,       // flatten so vehicle_count, net_worth, has_teen_driver etc. are top-level for template bindings
							_sd: sd,     // keep a clean reference for _populate* methods
							id: r.product + '_' + idx,
							propensityPercent: Math.round((r.propensity_score ?? 0) * 100),
							priorityClass: (r.priority || '').toLowerCase().replace(/_/g, '-'),
							premiumFormatted: this.formatCurrency(r.estimated_premium),
							savingsFormatted: this.formatCurrency(r.estimated_savings),
							cardButtonLabel: showStartQuotingOnCard ? 'Start Quoting' : 'View Details'
						};
					});
				this.currentProducts = data.current_products ?? [];
				this.isLoading = false;
				if (this.isQuickCreateContext) this._dispatchSuggestedLobsChanged();
			})
			.catch((err) => {
				this.recommendations = [];
				this.currentProducts = [];
				this.isLoading = false;
				this.errorMessage = err.body?.message || err.message || 'Failed to load recommendations.';
				if (this.isQuickCreateContext) this._dispatchSuggestedLobsChanged();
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
		if (val == null || val === '') return '\u2014';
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

	get isAccountContext() {
		if (this.context && this.context.toLowerCase() === 'account') return true;
		if (!this._lastPolicyId && this._lastAccountId) return true;
		return false;
	}

	// ─── Inline status banner ───

	get hasStatus() {
		return this._statusMessage != null;
	}

	get statusBannerClass() {
		return 'status-banner status-banner_' + (this._statusVariant || 'success');
	}

	_showStatus(message, variant = 'success', autoHideMs = 5000) {
		if (this._statusTimer) {
			clearTimeout(this._statusTimer);
		}
		this._statusMessage = message;
		this._statusVariant = variant;
		if (autoHideMs > 0) {
			// eslint-disable-next-line @lwc/lwc/no-async-operation
			this._statusTimer = setTimeout(() => {
				this._statusMessage = null;
				this._statusTimer = null;
			}, autoHideMs);
		}
	}

	handleDismissStatus() {
		if (this._statusTimer) {
			clearTimeout(this._statusTimer);
			this._statusTimer = null;
		}
		this._statusMessage = null;
	}

	// ─── Card list getter ───
	get cardList() {
		return this.recommendations.map((r, idx) => {
			const pct = r.propensityPercent != null ? r.propensityPercent : 0;
			const p = String(r.product || '').toLowerCase();
			const svgPrefix = 'ri_rec_' + idx + '_';
			return {
				...r,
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
		const map = {
			auto: 'standard:car',
			home: 'standard:home',
			flood: 'standard:home',
			umbrella: 'standard:insurance',
			life: 'utility:heart',
			renters: 'standard:home'
		};
		return map[p] || 'standard:product';
	}

	// ─── Modal logic ───

	get modalRec() {
		if (!this._modalRecId) return {};
		const rec = this.recommendations.find((r) => r.id === this._modalRecId);
		if (!rec) return {};
		const pct = rec.propensityPercent != null ? rec.propensityPercent : 0;
		const teenDriver = rec.has_teen_driver;
		return {
			...rec,
			productDisplayName: this.capitalizeProduct(rec.product),
			progressStyle: `width: ${Math.min(100, Math.max(0, pct))}%`,
			has_teen_driver_display: teenDriver === true || teenDriver === 'true' ? 'Yes' : teenDriver === false || teenDriver === 'false' ? 'No' : teenDriver
		};
	}

	get modalLikelihoodLabel() {
		const pct = this.modalRec?.propensityPercent ?? 0;
		if (pct >= 75) return 'High likelihood to convert';
		if (pct >= 40) return 'Medium likelihood to convert';
		return 'Low likelihood to convert';
	}

	// ─── Product-type-aware modal getters ───
	get _modalProduct() {
		return String(this.modalRec?.product || '').toLowerCase();
	}

	get isModalProductAuto() {
		return this._modalProduct === 'auto';
	}

	get isModalProductUmbrella() {
		return this._modalProduct === 'umbrella';
	}

	get isModalProductHome() {
		const p = this._modalProduct;
		return p === 'home' || p === 'flood';
	}

	get isModalProductRenters() {
		return this._modalProduct === 'renters';
	}

	/** Modal primary action label: "Add Opportunity" for Life/Umbrella (View Details flow), "Start Quoting" for Home/Auto/Flood. */
	get modalStartQuotingButtonLabel() {
		const p = this._modalProduct;
		return p === 'life' || p === 'umbrella' ? 'Add Opportunity' : 'Start Quoting';
	}

	get hasSupportingDetails() {
		const r = this.modalRec;
		return !!(r.vehicle_count || r.has_teen_driver || r.net_worth);
	}

	get isModalStartQuotingDisabled() {
		return this.isModalLoading || !!this.modalSubmitStatus;
	}

	get hasHomeDetails() {
		return this.modalHomeDetailRows.length > 0;
	}

	get modalHomeDetailRows() {
		if (!this._modalRecId) return [];
		const rec = this.recommendations.find((r) => r.id === this._modalRecId);
		return rec ? this._buildHomeDetailRowsForRec(rec) : [];
	}

	get hasRenterDetails() {
		const r = this.modalRenterDetails || {};
		return Object.values(r).some((v) => v != null && v !== '');
	}

	get hasGenericSections() {
		return this.genericSections && this.genericSections.length > 0;
	}

	get hasModalVehicles() {
		return this.modalVehicles && this.modalVehicles.length > 0;
	}

	get hasModalDrivers() {
		return this.modalDrivers && this.modalDrivers.length > 0;
	}

	get modalVehiclesCount() {
		return (this.modalVehicles || []).filter((v) => !v.removed).length;
	}

	get modalDriversCount() {
		return (this.modalDrivers || []).filter((d) => !d.removed).length;
	}

	handleOpenModal(event) {
		const recId = event.currentTarget?.dataset?.id;
		if (!recId) return;
		this._modalRecId = recId;
		this.isModalOpen = true;
		this.isModalLoading = true;
		this.modalVehicles = [];
		this.modalDrivers = [];
		this.modalHomeDetails = {};
		this.modalRenterDetails = {};
		this.genericSections = [];

		// eslint-disable-next-line @lwc/lwc/no-async-operation
		setTimeout(() => {
			this._populateModalData(recId);
			this.isModalLoading = false;
			if (this._inlineStartQuotingRecId === recId) {
				this._inlineStartQuotingRecId = null;
				this.handleStartQuoting();
			}
		}, MODAL_LOADING_DELAY_MS);
	}

	handleCloseModal() {
		this.isModalOpen = false;
		this._modalRecId = null;
		this._inlineStartQuotingRecId = null;
		this.modalSubmitStatus = null;
		this.modalVehicles = [];
		this.modalDrivers = [];
		this.modalHomeDetails = {};
		this.modalRenterDetails = {};
		this.genericSections = [];
	}

	_setModalStatus(message, variant = 'info') {
		this.modalSubmitStatus = message;
		this.modalSubmitVariant = variant;
	}

	_populateModalData(recId) {
		const rec = this.recommendations.find((r) => r.id === recId);
		if (!rec) return;

		const product = String(rec.product || '').toLowerCase();

		if (product === 'auto') {
			this._populateAutoData(rec);
		} else if (product === 'umbrella') {
			// Umbrella uses the dedicated Supporting Details template only
		} else if (product === 'home' || product === 'flood') {
			this._populateHomeData(rec);
		} else if (product === 'renters') {
			this._populateRenterData(rec);
		} else {
			this._populateGenericDetails(rec);
		}
	}

	// ─── FIX: all _populate* methods now read from rec._sd ───

	_populateAutoData(rec) {
		const sd = rec._sd || {};
		const vehicles = sd.vehicles || rec.vehicles || [];
		const drivers = sd.drivers || rec.drivers || [];

		this.modalVehicles = vehicles.map((v, i) => {
			const year = v.year || '';
			const make = v.make || '';
			const model = v.model || '';
			const rawConf = v.confidence != null ? Number(v.confidence) : null;
			const conf = rawConf != null ? (rawConf <= 1 ? Math.round(rawConf * 100) : Math.round(rawConf)) : null;

			const vin = v.vin || v.VIN || v.vehicle_identification_number || null;

			let ownership = v.ownership || v.ownership_type || v.ownershipType || v.lease_status || v.leaseStatus || null;
			if (!ownership && v.lease_indicator === true) {
				ownership = 'Leased';
			} else if (!ownership && v.lease_indicator === false) {
				ownership = 'Owned';
			}

			const metaParts = [];
			if (vin) {
				metaParts.push('VIN: ' + vin);
			}
			if (ownership) {
				metaParts.push(ownership);
			}

			const confClass = this._confidenceClass(conf);
			return {
				id: 'v_' + i,
				display: `${year} ${make} ${model}`.trim() || 'Vehicle ' + (i + 1),
				vin: vin,
				ownership: ownership,
				metaLine: metaParts.length > 0 ? metaParts.join(' \u2022 ') : null,
				confidence: conf,
				confidenceLabel: conf != null ? conf + '% confidence' : '',
				confidenceClass: confClass,
				confidenceBadgeClass: 'modal-confidence modal-confidence_' + confClass,
				removed: false,
				_raw: v
			};
		});

		this.modalDrivers = drivers.map((d, i) => {
			const firstName = d.first_name || d.firstName || '';
			const lastName = d.last_name || d.lastName || '';
			return {
				id: 'd_' + i,
				display: `${firstName} ${lastName}`.trim() || 'Driver ' + (i + 1),
				gender: this._normalizeDisplayValue(d.gender || null),
				age: this._normalizeDisplayValue(d.age != null ? String(d.age) : null),
				marital_status: this._normalizeDisplayValue(d.marital_status || d.maritalStatus || null),
				removed: false,
				_raw: d
			};
		});
	}

	_populateHomeData(rec) {
		this.modalHomeDetails = this._buildHomeDetail(rec);
		this.genericSections = this._buildHomeSupportingSections(rec);
	}

	/** Valuation + mortgage blocks from Athena/Fenris supporting_details (not part of flat property grid). */
	_buildHomeSupportingSections(rec) {
		const sd = rec._sd || {};
		const sections = [];
		if (sd.valuation && typeof sd.valuation === 'object') {
			const s = this._buildObjectSection('valuation', sd.valuation);
			if (s.hasItems) sections.push(s);
		}
		if (sd.mortgage && typeof sd.mortgage === 'object') {
			const s = this._buildObjectSection('mortgage', sd.mortgage);
			if (s.hasItems) sections.push(s);
		}
		return sections;
	}

	_homeDetailRowsFromObject(h) {
		if (!h) return [];
		const rows = [];
		for (const [key, label] of HOME_DETAIL_FIELD_ORDER) {
			const v = h[key];
			if (v != null && v !== '') rows.push({ key, label, value: v });
		}
		return rows;
	}

	_getHomePropertySection(rec) {
		const sd = rec?._sd || {};
		return sd.home_details || sd.property || sd.home || {};
	}

	/** Skip nested objects in property payload; allow primitives and arrays of primitives (e.g. hobbies if ever on property). */
	_homeDetailIsExtraValueDisplayable(val) {
		if (val == null || val === '') return false;
		if (typeof val === 'object' && !Array.isArray(val)) return false;
		if (Array.isArray(val)) {
			if (val.length === 0) return false;
			return !val.some((x) => x != null && typeof x === 'object');
		}
		return true;
	}

	_buildHomeExtraPropertyRows(home) {
		if (!home || typeof home !== 'object') return [];
		const rows = [];
		for (const key of Object.keys(home)) {
			if (HOME_DETAIL_CONSUMED_SOURCE_KEYS.has(key)) continue;
			const val = home[key];
			if (!this._homeDetailIsExtraValueDisplayable(val)) continue;
			const value = this._formatValue(val);
			if (value === '') continue;
			rows.push({ key: 'extra_' + key, label: this._formatLabel(key), value });
		}
		rows.sort((a, b) => a.label.localeCompare(b.label, undefined, { sensitivity: 'base' }));
		return rows;
	}

	/** Ordered known fields + any additional primitive fields from API property object. */
	_buildHomeDetailRowsForRec(rec) {
		if (!rec) return [];
		const h = this._buildHomeDetail(rec);
		const ordered = this._homeDetailRowsFromObject(h);
		const home = this._getHomePropertySection(rec);
		return [...ordered, ...this._buildHomeExtraPropertyRows(home)];
	}

	_formatBathrooms(home) {
		if (!home) return null;
		const full = home.bathrooms ?? home.full_bathrooms;
		const partial = home.partial_bathrooms ?? home.half_bathrooms;
		const parts = [];
		if (full != null && full !== '') parts.push(`${full} full`);
		if (partial != null && partial !== '' && Number(partial) > 0) parts.push(`${partial} half`);
		if (!parts.length) return null;
		return this._normalizeDisplayValue(parts.join(', '));
	}

	_populateRenterData(rec) {
		const sd = rec._sd || {};
		const renter = sd.renter_details || sd.rental || sd.renter || {};
		this.modalRenterDetails = {
			property_type: this._normalizeDisplayValue(renter.property_type || renter.propertyType || null),
			unit_type: this._normalizeDisplayValue(renter.unit_type || renter.unitType || null)
		};
	}

	_populateGenericDetails(rec) {
		const details = rec._sd || {};
		const sections = [];

		const skipTopLevel = new Set([
			'vehicles', 'fenris_vehicles', 'drivers', 'fenris_drivers',
			'home_details', 'property', 'home', 'renter_details', 'rental', 'renter'
		]);

		for (const [key, val] of Object.entries(details)) {
			if (skipTopLevel.has(key) || val == null || val === '') continue;

			if (Array.isArray(val) && val.length > 0 && typeof val[0] === 'object') {
				sections.push(this._buildMemberSection(key, val));
			} else if (typeof val === 'object' && !Array.isArray(val)) {
				sections.push(this._buildObjectSection(key, val));
			} else {
				const existing = sections.find((s) => s.key === '_general');
				const item = {
					key,
					label: this._formatLabel(key),
					value: this._formatValue(val)
				};
				if (existing) {
					existing.items.push(item);
				} else {
					sections.unshift({
						key: '_general',
						title: 'DETAILS',
						items: [item],
						hasItems: true,
						members: [],
						hasMembers: false
					});
				}
			}
		}

		this.genericSections = sections.filter(
			(s) => (s.items && s.items.length > 0) || (s.members && s.members.length > 0)
		);
	}

	/**
	 * Builds a single recommendation's detail view model for Quick Create inline panels.
	 * Returns product display fields plus product-specific data (vehicles, drivers, homeDetails, etc.).
	 */
	_getDetailViewModel(rec) {
		if (!rec) return {};
		const product = String(rec.product || '').toLowerCase();
		const pct = rec.propensityPercent != null ? rec.propensityPercent : 0;
		const teenDriver = rec.has_teen_driver;
		const likelihoodLabel =
			pct >= 75 ? 'High likelihood to convert' : pct >= 40 ? 'Medium likelihood to convert' : 'Low likelihood to convert';

		const base = {
			...rec,
			productDisplayName: this.capitalizeProduct(rec.product),
			progressStyle: `width: ${Math.min(100, Math.max(0, pct))}%`,
			likelihoodLabel,
			has_teen_driver_display:
				teenDriver === true || teenDriver === 'true' ? 'Yes' : teenDriver === false || teenDriver === 'false' ? 'No' : teenDriver,
			showStartQuoting: ['auto', 'home', 'flood'].includes(product),
			cardButtonLabel: ['auto', 'home', 'flood'].includes(product) ? 'Start Quoting' : 'View Details',
			actionButtonLabel: this._getQuickCreateActionLabel(product),
			isAuto: product === 'auto',
			isUmbrella: product === 'umbrella',
			isHome: product === 'home' || product === 'flood',
			isRenters: product === 'renters'
		};

		if (product === 'auto') {
			const { vehicles, drivers } = this._buildAutoDetail(rec);
			base.vehicles = vehicles;
			base.drivers = drivers;
			base.hasVehicles = vehicles.length > 0;
			base.hasDrivers = drivers.length > 0;
			base.vehiclesCount = vehicles.length;
			base.driversCount = drivers.length;
		} else if (product === 'umbrella') {
			base.hasSupportingDetails = !!(rec.vehicle_count || rec.has_teen_driver != null || rec.net_worth);
		} else if (product === 'home' || product === 'flood') {
			base.homeDetails = this._buildHomeDetail(rec);
			base.homeDetailRows = this._buildHomeDetailRowsForRec(rec);
			base.hasHomeDetails = base.homeDetailRows.length > 0;
			base.genericSections = this._buildHomeSupportingSections(rec);
			base.hasGenericSections = (base.genericSections || []).length > 0;
		} else if (product === 'renters') {
			base.renterDetails = this._buildRenterDetail(rec);
			base.hasRenterDetails = Object.values(base.renterDetails || {}).some((v) => v != null && v !== '');
		} else {
			base.genericSections = this._buildGenericDetailSections(rec);
			base.hasGenericSections = (base.genericSections || []).length > 0;
		}
		return base;
	}

	_buildAutoDetail(rec) {
		const sd = rec._sd || {};
		const vehicles = (sd.vehicles || rec.vehicles || []).map((v, i) => {
			const year = v.year || '';
			const make = v.make || '';
			const model = v.model || '';
			const rawConf = v.confidence != null ? Number(v.confidence) : null;
			const conf = rawConf != null ? (rawConf <= 1 ? Math.round(rawConf * 100) : Math.round(rawConf)) : null;
			const vin = v.vin || v.VIN || v.vehicle_identification_number || null;
			let ownership = v.ownership || v.ownership_type || v.ownershipType || v.lease_status || v.leaseStatus || null;
			if (!ownership && v.lease_indicator === true) ownership = 'Leased';
			else if (!ownership && v.lease_indicator === false) ownership = 'Owned';
			const metaParts = [];
			if (vin) metaParts.push('VIN: ' + vin);
			if (ownership) metaParts.push(ownership);
			const confClass = this._confidenceClass(conf);
			return {
				id: 'v_' + i,
				display: `${year} ${make} ${model}`.trim() || 'Vehicle ' + (i + 1),
				metaLine: metaParts.length > 0 ? metaParts.join(' \u2022 ') : null,
				confidence: conf,
				confidenceLabel: conf != null ? conf + '% confidence' : '',
				confidenceBadgeClass: 'modal-confidence modal-confidence_' + confClass,
				_raw: v
			};
		});
		const drivers = (sd.drivers || rec.drivers || []).map((d, i) => ({
			id: 'd_' + i,
			display: `${d.first_name || d.firstName || ''} ${d.last_name || d.lastName || ''}`.trim() || 'Driver ' + (i + 1),
			gender: this._normalizeDisplayValue(d.gender || null),
			age: this._normalizeDisplayValue(d.age != null ? String(d.age) : null),
			marital_status: this._normalizeDisplayValue(d.marital_status || d.maritalStatus || null),
			_raw: d
		}));
		return { vehicles, drivers };
	}

	_buildHomeDetail(rec) {
		const sd = rec._sd || {};
		const home = sd.home_details || sd.property || sd.home || {};
		const livingSq =
			home.living_area_sqft ?? home.livingAreaSqft ?? home.total_area ?? home.totalArea ?? null;
		const sqft = home.square_footage ?? home.squareFootage ?? home.sqft ?? livingSq;
		const propType =
			home.property_type || home.propertyType || home.use_type || home.useType || null;
		return {
			property_type: this._normalizeDisplayValue(propType),
			year_built:
				home.year_built != null || home.yearBuilt != null
					? this._normalizeDisplayValue(String(home.year_built ?? home.yearBuilt))
					: null,
			square_footage: sqft != null && sqft !== '' ? this._normalizeDisplayValue(String(sqft)) : null,
			lot_size:
				home.lot_size != null || home.lotSize != null
					? this._normalizeDisplayValue(String(home.lot_size ?? home.lotSize))
					: null,
			bedrooms:
				home.bedrooms != null ? this._normalizeDisplayValue(String(home.bedrooms)) : null,
			bathrooms: this._formatBathrooms(home),
			total_rooms:
				home.total_rooms != null ? this._normalizeDisplayValue(String(home.total_rooms)) : null,
			building_condition: this._normalizeDisplayValue(
				home.building_condition || home.buildingCondition || null
			),
			building_quality: this._normalizeDisplayValue(
				home.building_quality || home.buildingQuality || null
			),
			roof_type: this._normalizeDisplayValue(home.roof_type || home.roofType || null),
			roof_covering: this._normalizeDisplayValue(home.roof_covering || home.roofCovering || null),
			construction_type: this._normalizeDisplayValue(
				home.construction_type || home.constructionType || null
			),
			air_conditioning: this._normalizeDisplayValue(
				home.air_conditioning || home.airConditioning || null
			),
			heating_type: this._normalizeDisplayValue(home.heating_type || home.heatingType || null),
			garage_type: this._normalizeDisplayValue(home.garage_type || home.garageType || null),
			garage_num_cars:
				home.garage_num_cars != null || home.garageNumCars != null
					? this._normalizeDisplayValue(String(home.garage_num_cars ?? home.garageNumCars))
					: null,
			owner_name: this._normalizeDisplayValue(home.owner_name || home.ownerName || null),
			buildings:
				home.buildings != null ? this._normalizeDisplayValue(String(home.buildings)) : null,
			basement: this._normalizeDisplayValue(home.basement || null),
			owner_occupied: this._normalizeDisplayValue(home.owner_occupied || home.ownerOccupied || null),
			units: home.units != null ? this._normalizeDisplayValue(String(home.units)) : null,
			estimated_value: this._normalizeDisplayValue(
				home.estimated_value || home.estimatedValue || home.value || null
			),
			flood_zone: this._normalizeDisplayValue(home.flood_zone || home.floodZone || null),
			pool: this._normalizeDisplayValue(home.pool != null ? String(home.pool) : null),
			stories: this._normalizeDisplayValue(home.stories != null ? String(home.stories) : null)
		};
	}

	_buildRenterDetail(rec) {
		const sd = rec._sd || {};
		const renter = sd.renter_details || sd.rental || sd.renter || {};
		return {
			property_type: this._normalizeDisplayValue(renter.property_type || renter.propertyType || null),
			unit_type: this._normalizeDisplayValue(renter.unit_type || renter.unitType || null)
		};
	}

	_buildGenericDetailSections(rec) {
		const details = rec._sd || {};
		const sections = [];
		const skipTopLevel = new Set([
			'vehicles', 'fenris_vehicles', 'drivers', 'fenris_drivers',
			'home_details', 'property', 'home', 'renter_details', 'rental', 'renter'
		]);
		for (const [key, val] of Object.entries(details)) {
			if (skipTopLevel.has(key) || val == null || val === '') continue;
			if (Array.isArray(val) && val.length > 0 && typeof val[0] === 'object') {
				sections.push(this._buildMemberSection(key, val));
			} else if (typeof val === 'object' && !Array.isArray(val)) {
				sections.push(this._buildObjectSection(key, val));
			} else {
				const existing = sections.find((s) => s.key === '_general');
				const item = { key, label: this._formatLabel(key), value: this._formatValue(val) };
				if (existing) existing.items.push(item);
				else
					sections.unshift({
						key: '_general',
						title: 'DETAILS',
						items: [item],
						hasItems: true,
						members: [],
						hasMembers: false
					});
			}
		}
		return sections.filter((s) => (s.items && s.items.length > 0) || (s.members && s.members.length > 0));
	}

	_buildObjectSection(key, obj) {
		const items = [];
		for (const [k, v] of Object.entries(obj)) {
			if (v == null || v === '') continue;
			if (typeof v === 'object' && !Array.isArray(v)) {
				for (const [nk, nv] of Object.entries(v)) {
					if (nv != null && nv !== '') {
						items.push({ key: k + '_' + nk, label: this._formatLabel(nk), value: this._formatValue(nv) });
					}
				}
			} else {
				items.push({ key: k, label: this._formatLabel(k), value: this._formatValue(v) });
			}
		}
		return {
			key,
			title: this._formatLabel(key).toUpperCase(),
			items,
			hasItems: items.length > 0,
			members: [],
			hasMembers: false
		};
	}

	_buildMemberSection(key, arr) {
		const members = arr.map((item, i) => {
			const firstName = this._normalizeDisplayValue(item.first_name || item.firstName || '');
			const lastName = this._normalizeDisplayValue(item.last_name || item.lastName || '');
			const name = `${firstName} ${lastName}`.trim() || 'Member ' + (i + 1);
			const metaParts = [];
			const dob = this._normalizeDisplayValue(item.date_of_birth || item.dateOfBirth || null);
			const age = this._normalizeDisplayValue(item.age != null ? item.age + ' yrs' : null);
			const gender = this._normalizeDisplayValue(item.gender || null);
			const relationship = this._normalizeDisplayValue(item.relationship || null);
			if (dob) metaParts.push('DOB: ' + dob);
			if (age) metaParts.push(age);
			if (gender) metaParts.push(gender);
			if (relationship) metaParts.push(relationship);
			return { key: key + '_' + i, name, meta: metaParts.join(' \u00B7 ') };
		});
		return {
			key,
			title: this._formatLabel(key).toUpperCase(),
			items: [],
			hasItems: false,
			members,
			hasMembers: members.length > 0
		};
	}

	_formatLabel(key) {
		return key.replace(/_/g, ' ').replace(/\b\w/g, (c) => c.toUpperCase());
	}

	_formatValue(val) {
		val = this._normalizeDisplayValue(val);
		if (val === true) return 'Yes';
		if (val === false) return 'No';
		if (Array.isArray(val)) return val.join(', ');
		return String(val);
	}

	/** UI-only normalization: show "-" instead of unknown placeholders. */
	_normalizeDisplayValue(val) {
		if (val == null) return val;
		if (typeof val !== 'string') return val;
		const trimmed = val.trim();
		if (!trimmed) return '';
		const normalized = trimmed.toLowerCase();
		if (normalized === 'unknown' || normalized === 'n/a' || normalized === 'na' || normalized === 'not available') {
			return '-';
		}
		return trimmed;
	}

	_confidenceClass(pct) {
		if (pct == null) return 'low';
		if (pct >= CONFIDENCE_THRESHOLDS.high) return 'high';
		if (pct >= CONFIDENCE_THRESHOLDS.medium) return 'medium';
		return 'low';
	}

	handleRemoveItem(event) {
		const id = event.currentTarget.dataset.idx;
		const type = event.currentTarget.dataset.type;
		if (type === 'vehicle') {
			this.modalVehicles = this.modalVehicles.map((v) => (v.id === id ? { ...v, removed: true } : v));
		} else {
			this.modalDrivers = this.modalDrivers.map((d) => (d.id === id ? { ...d, removed: true } : d));
		}
	}

	handleRestoreItem(event) {
		const id = event.currentTarget.dataset.idx;
		const type = event.currentTarget.dataset.type;
		if (type === 'vehicle') {
			this.modalVehicles = this.modalVehicles.map((v) => (v.id === id ? { ...v, removed: false } : v));
		} else {
			this.modalDrivers = this.modalDrivers.map((d) => (d.id === id ? { ...d, removed: false } : d));
		}
	}

	/** Quick Create: mark vehicle or driver as removed for a recommendation panel. */
	handleQCRemoveItem(event) {
		const recId = event.currentTarget.dataset.recId;
		const id = event.currentTarget.dataset.idx;
		const type = event.currentTarget.dataset.type;
		if (!recId || !id || !type) return;
		const recRemoved = this._qcRemovedItems[recId] || { vehicles: {}, drivers: {} };
		if (type === 'vehicle') {
			this._qcRemovedItems = {
				...this._qcRemovedItems,
				[recId]: { ...recRemoved, vehicles: { ...recRemoved.vehicles, [id]: true } }
			};
		} else {
			this._qcRemovedItems = {
				...this._qcRemovedItems,
				[recId]: { ...recRemoved, drivers: { ...recRemoved.drivers, [id]: true } }
			};
		}
	}

	/** Quick Create: restore (un-remove) vehicle or driver. */
	handleQCRestoreItem(event) {
		const recId = event.currentTarget.dataset.recId;
		const id = event.currentTarget.dataset.idx;
		const type = event.currentTarget.dataset.type;
		if (!recId || !id || !type) return;
		const recRemoved = this._qcRemovedItems[recId] || { vehicles: {}, drivers: {} };
		if (type === 'vehicle') {
			const vehicles = { ...recRemoved.vehicles };
			delete vehicles[id];
			this._qcRemovedItems = { ...this._qcRemovedItems, [recId]: { ...recRemoved, vehicles } };
		} else {
			const drivers = { ...recRemoved.drivers };
			delete drivers[id];
			this._qcRemovedItems = { ...this._qcRemovedItems, [recId]: { ...recRemoved, drivers } };
		}
	}

	/** Quick Create only: "Add [Product] Policy" for every product; Policy page keeps Start Quoting / View Details. */
	_getQuickCreateActionLabel(product) {
		const p = String(product || '').toLowerCase();
		if (p === 'auto') return 'Add Auto Opportunity';
		if (p === 'home') return 'Add Homeowners Opportunity';
		if (p === 'flood') return 'Add Flood Opportunity';
		if (p === 'umbrella') return 'Add Umbrella Opportunity';
		if (p === 'life') return 'Add Life Opportunity';
		if (p === 'renters') return 'Add Renters Opportunity';
		const name = (product && this.capitalizeProduct(product)) || 'Opportunity';
		return `Add ${name} Opportunity`;
	}

	handleTogglePanel(event) {
		event.stopPropagation();
		const id = event.currentTarget?.dataset?.panelId;
		if (!id) return;
		this._collapsedPanelIds = { ...this._collapsedPanelIds, [id]: !this._collapsedPanelIds[id] };
	}

	handleInlineViewDetails(event) {
		const recId = event.currentTarget?.dataset?.recId;
		if (recId) this.handleOpenModal({ currentTarget: { dataset: { id: recId } } });
	}

	handleInlineStartQuoting(event) {
		const recId = event.currentTarget?.dataset?.recId;
		if (!recId) return;
		this._inlineStartQuotingRecId = recId;
		this.handleOpenModal({ currentTarget: { dataset: { id: recId } } });
	}

	/** Quick Create only: create policy and add to Opportunity Information (no redirect, no modal). */
	async handleQuickCreateAddPolicy(event) {
		const recId = event.currentTarget?.dataset?.recId;
		if (!recId || !this.isQuickCreateContext) return;
		const rec = this.recommendations.find((r) => r.id === recId);
		if (!rec || !rec.product) return;
		const product = String(rec.product || '').toLowerCase();
		const sd = rec._sd || {};
		let vehicles, drivers;
		if (product === 'auto') {
			const { vehicles: vList, drivers: dList } = this._buildAutoDetail(rec);
			const qcRemoved = this._qcRemovedItems[recId] || {};
			vehicles = vList
				.filter((v) => !qcRemoved.vehicles || !qcRemoved.vehicles[v.id])
				.map((v) => v._raw);
			drivers = dList
				.filter((d) => !qcRemoved.drivers || !qcRemoved.drivers[d.id])
				.map((d) => d._raw);
		} else {
			vehicles = (sd.vehicles || rec.vehicles || []).map((v) => v);
			drivers = (sd.drivers || rec.drivers || []).map((d) => d);
		}
		this._creatingPolicyRecId = recId;
		this.dispatchEvent(
			new CustomEvent('lobaddstart', { bubbles: true, composed: true, detail: { product } })
		);
		try {
			const homeSd = product === 'home' || product === 'flood' ? sd : null;
			const result = await this._createPolicyOnly(this._lastAccountId, product, vehicles, drivers, homeSd);
			if (result && result.policyId) {
				this.dispatchEvent(
					new CustomEvent('lobadded', {
						bubbles: true,
						composed: true,
						detail: { policyId: result.policyId, policyType: result.policyType }
					})
				);
				/* Remove this recommendation from the list so it no longer shows in Suggested LOBs */
				this.recommendations = this.recommendations.filter((r) => r.id !== recId);
				if (this.isQuickCreateContext) this._dispatchSuggestedLobsChanged();
			}
		} finally {
			this._creatingPolicyRecId = null;
			this.dispatchEvent(new CustomEvent('lobaddcomplete', { bubbles: true, composed: true }));
		}
	}

	/** Notify Quick Create parent whether Suggested LOBs section should be visible (has any recommendations). */
	_dispatchSuggestedLobsChanged() {
		const hasRecommendations = this.recommendations && this.recommendations.length > 0;
		this.dispatchEvent(
			new CustomEvent('suggestedlobschanged', {
				bubbles: true,
				composed: true,
				detail: { hasRecommendations }
			})
		);
	}

	/**
	 * Creates a cross-sell policy (and saves auto assets if needed). Returns { policyId, policyType } or null.
	 * Does not navigate or set modal status.
	 */
	async _createPolicyOnly(accountId, product, vehicles, drivers, supportingDetails) {
		if (!accountId) return null;
		const policyType = PRODUCT_TO_POLICY_TYPE[product];
		if (!policyType) return null;
		const effectiveDate = new Date().toISOString().slice(0, 10);
		const accountData = {
			AccountId: accountId,
			VRNA__Policy_Type__c: policyType,
			Creation_Source__c: 'Cross-sell'
		};
		let newPolicyId;
		try {
			newPolicyId = await createAccountOrPolicy({ accountData });
		} catch (err) {
			const msg = err.body?.message || err.message || 'Unknown error';
			this.dispatchEvent(
				new ShowToastEvent({ title: 'Error', message: msg, variant: 'error' })
			);
			return null;
		}
		if (!newPolicyId) return null;
		if (product === 'auto' && (vehicles.length > 0 || drivers.length > 0)) {
			try {
				await saveFenrisAssetsToAccount({
					accountId,
					vehiclesJson: vehicles.length > 0 ? JSON.stringify(vehicles) : null,
					driversJson: drivers.length > 0 ? JSON.stringify(drivers) : null
				});
			} catch (err) {
				// Non-blocking: policy was created
			}
		}
		const sd = supportingDetails && typeof supportingDetails === 'object' ? supportingDetails : null;
		if ((product === 'home' || product === 'flood') && sd && Object.keys(sd).length > 0) {
			try {
				await saveCrossSellHomeProperty({
					accountId,
					policyId: newPolicyId,
					supportingDetailsJson: JSON.stringify(sd)
				});
			} catch (err) {
				// Non-blocking: policy was created
			}
		}
		return { policyId: newPolicyId, policyType };
	}

	handleStartQuoting() {
		const rec = this.modalRec;
		if (!rec || !rec.product) return;

		const product = String(rec.product || '').toLowerCase();
		const activeVehicles = (this.modalVehicles || []).filter((v) => !v.removed).map((v) => v._raw);
		const activeDrivers = (this.modalDrivers || []).filter((d) => !d.removed).map((d) => d._raw);

		// Life and Umbrella: add opportunity only, show success, stay on page (no navigation)
		if (product === 'life' || product === 'umbrella') {
			this._addOpportunityAndStay(product, activeVehicles, activeDrivers);
			return;
		}
		// Auto, Home, Flood: create policy, redirect to new policy page with start quoting modal open
		this._createPolicyThenQuote(product, activeVehicles, activeDrivers);
	}

	/**
	 * Life/Umbrella only: creates opportunity (policy) and stays on current page with success toast.
	 */
	async _addOpportunityAndStay(product, vehicles, drivers) {
		const accountId = this._lastAccountId;
		if (!accountId) {
			this._setModalStatus('Account is required to add opportunity.', 'warning');
			return;
		}
		this._setModalStatus('Adding opportunity\u2026', 'info');
		const result = await this._createPolicyOnly(accountId, product, vehicles, drivers, null);
		if (!result || !result.policyId) {
			this._setModalStatus('Could not add opportunity.', 'warning');
			return;
		}
		this.handleCloseModal();
		this.dispatchEvent(
			new ShowToastEvent({
				title: 'Success',
				message: 'Opportunity has been added.',
				variant: 'success'
			})
		);
		// Reload so recommendations refresh and the added opportunity is removed from the list
		setTimeout(() => window.location.reload(), 1500);
	}

	/**
	 * Auto/Home/Flood: creates policy, then navigates to new policy page with openQuoting state
	 * so the policy header opens the start quoting modal and launches quoting tool.
	 */
	async _createPolicyThenQuote(product, vehicles, drivers) {
		const accountId = this._lastAccountId;
		if (!accountId) {
			this._setModalStatus('Account is required to start quoting.', 'warning');
			return;
		}
		this._setModalStatus('Adding opportunity\u2026', 'info');
		const modalRecFull = this.recommendations.find((r) => r.id === this._modalRecId);
		const homeSupportingDetails =
			modalRecFull && (product === 'home' || product === 'flood') ? modalRecFull._sd : null;
		const result = await this._createPolicyOnly(accountId, product, vehicles, drivers, homeSupportingDetails);
		if (!result || !result.policyId) {
			this._setModalStatus('Could not add opportunity.', 'warning');
			return;
		}
		this._setModalStatus(
			`Opening quoting for ${this.capitalizeProduct(product)} Insurance\u2026`,
			'success'
		);
		try {
			sessionStorage.setItem(OPEN_QUOTING_SESSION_KEY, result.policyId);
		} catch (e) {
			/*ignore*/
		}
		this[NavigationMixin.Navigate]({
			type: 'standard__recordPage',
			attributes: {
				recordId: result.policyId,
				objectApiName: 'VRNA__Policy__c',
				actionName: 'view'
			},
			state: { openQuoting: '1', c__openQuoting: '1' }
		});
	}
}