/**
 * @description Read-only Asset Related List for Pipeline and CAO Policy Drawer views.
 *              Displays Properties, Vehicles, and Drivers linked to the Policy's Account.
 *              All mutation actions (add/edit/delete) redirect to the Account record page.
 *              Implements client-side infinite scroll with fixed column headers.
 * @author Renegade
 * @group Assets
 * @jira VRNA-10038
 */
import { LightningElement, api, wire, track } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import getAssetsForPolicy from '@salesforce/apex/RI_AssetRelatedListController.getAssetsForPolicy';

/** Number of rows loaded per infinite-scroll batch */
const PAGE_SIZE = 10;

const PROPERTY_COLUMNS = [
    {
        label: 'Property Number', fieldName: 'nameUrl', type: 'url', sortable: true,
        typeAttributes: { label: { fieldName: 'name' }, target: '_blank' }
    },
    { label: 'Name', fieldName: 'detail1', type: 'text' },
    { label: 'City', fieldName: 'detail2', type: 'text' },
    { label: 'Zip Code', fieldName: 'detail3', type: 'text' },
    { label: 'Purchase Amount', fieldName: 'detail4', type: 'currency', cellAttributes: { alignment: 'left' } },
    {
        label: 'Created Date',
        fieldName: 'createdDate',
        type: 'date',
        typeAttributes: { year: 'numeric', month: 'short', day: '2-digit' }
    }
];

const VEHICLE_COLUMNS = [
    {
        label: 'Vehicle Asset Number', fieldName: 'nameUrl', type: 'url', sortable: true,
        typeAttributes: { label: { fieldName: 'name' }, target: '_blank' }
    },
    { label: 'VIN', fieldName: 'detail1', type: 'text' },
    { label: 'Year', fieldName: 'detail2', type: 'text' },
    { label: 'Make', fieldName: 'detail3', type: 'text' },
    { label: 'Model', fieldName: 'detail4', type: 'text' },
    {
        label: 'Created Date',
        fieldName: 'createdDate',
        type: 'date',
        typeAttributes: { year: 'numeric', month: 'short', day: '2-digit' }
    }
];

const DRIVER_COLUMNS = [
    {
        label: 'Driver Name', fieldName: 'nameUrl', type: 'url', sortable: true,
        typeAttributes: { label: { fieldName: 'name' }, target: '_blank' }
    },
    { label: 'First Name', fieldName: 'detail1', type: 'text' },
    { label: 'Last Name', fieldName: 'detail2', type: 'text' },
    { label: 'Date of Birth', fieldName: 'detail3', type: 'text' },
    { label: 'Gender', fieldName: 'detail4', type: 'text' },
    {
        label: 'Created Date',
        fieldName: 'createdDate',
        type: 'date',
        typeAttributes: { year: 'numeric', month: 'short', day: '2-digit' }
    }
];

export default class Ri_AssetRelatedList extends NavigationMixin(LightningElement) {
    @api recordId; // policyId

    // Full datasets (all records from Apex)
    @track _allProperties = [];
    @track _allVehicles = [];
    @track _allDrivers = [];

    // Visible datasets (sliced for infinite scroll)
    @track properties = [];
    @track vehicles = [];
    @track drivers = [];

    @track error;
    @track isLoading = true;

    accountId;

    // Section collapse state
    @track propertiesCollapsed = false;
    @track vehiclesCollapsed = false;
    @track driversCollapsed = false;

    // Column definitions (read-only — no row actions)
    propertyColumns = PROPERTY_COLUMNS;
    vehicleColumns = VEHICLE_COLUMNS;
    driverColumns = DRIVER_COLUMNS;

    // ─── Wire ───────────────────────────────────────────────────────────

    @wire(getAssetsForPolicy, { policyId: '$recordId' })
    wiredAssets({ error, data }) {
        this.isLoading = false;
        if (data) {
            this.accountId = data.accountId;
            const withUrls = data.assets.map(asset => ({
                ...asset,
                nameUrl: `/${asset.assetId}`
            }));

            this._allProperties = withUrls
                .filter(a => a.assetType === 'Property')
                .map(p => ({
                    ...p,
                    detail4: p.detail4 != null ? Number(p.detail4) : null
                }));
            this._allVehicles = withUrls.filter(a => a.assetType === 'Vehicle');
            this._allDrivers = withUrls.filter(a => a.assetType === 'Driver');

            // Load first page for each
            this.properties = this._allProperties.slice(0, PAGE_SIZE);
            this.vehicles = this._allVehicles.slice(0, PAGE_SIZE);
            this.drivers = this._allDrivers.slice(0, PAGE_SIZE);

            this.error = undefined;
        } else if (error) {
            this.error = this.reduceError(error);
            this._allProperties = [];
            this._allVehicles = [];
            this._allDrivers = [];
            this.properties = [];
            this.vehicles = [];
            this.drivers = [];
        }
    }

    // ─── Computed Properties ────────────────────────────────────────────

    get hasProperties() {
        return this._allProperties.length > 0;
    }

    get hasVehicles() {
        return this._allVehicles.length > 0;
    }

    get hasDrivers() {
        return this._allDrivers.length > 0;
    }

    get hasAnyAssets() {
        return this.hasProperties || this.hasVehicles || this.hasDrivers;
    }

    get isLoaded() {
        return !this.isLoading;
    }

    get hasNoError() {
        return !this.error;
    }

    get propertyCount() {
        return this._allProperties.length;
    }

    get vehicleCount() {
        return this._allVehicles.length;
    }

    get driverCount() {
        return this._allDrivers.length;
    }

    get showPropertiesContent() {
        return !this.propertiesCollapsed;
    }

    get showVehiclesContent() {
        return !this.vehiclesCollapsed;
    }

    get showDriversContent() {
        return !this.driversCollapsed;
    }

    get propertiesChevron() {
        return this.propertiesCollapsed ? 'utility:chevronright' : 'utility:chevrondown';
    }

    get vehiclesChevron() {
        return this.vehiclesCollapsed ? 'utility:chevronright' : 'utility:chevrondown';
    }

    get driversChevron() {
        return this.driversCollapsed ? 'utility:chevronright' : 'utility:chevrondown';
    }

    /** @description Whether infinite loading should remain active for drivers */
    get enableDriversInfiniteLoading() {
        return this.drivers.length < this._allDrivers.length;
    }

    /** @description Whether infinite loading should remain active for vehicles */
    get enableVehiclesInfiniteLoading() {
        return this.vehicles.length < this._allVehicles.length;
    }

    /** @description Whether infinite loading should remain active for properties */
    get enablePropertiesInfiniteLoading() {
        return this.properties.length < this._allProperties.length;
    }

    // ─── Infinite Scroll Handlers ────────────────────────────────────────

    /**
     * @description Loads the next page of driver records into the visible list
     */
    handleLoadMoreDrivers(event) {
        const { target } = event;
        if (this.drivers.length >= this._allDrivers.length) {
            target.enableInfiniteLoading = false;
            return;
        }
        target.isLoading = true;
        const nextPage = this._allDrivers.slice(0, this.drivers.length + PAGE_SIZE);
        // eslint-disable-next-line @lwc/lwc/no-async-operation
        setTimeout(() => {
            this.drivers = nextPage;
            target.isLoading = false;
            if (this.drivers.length >= this._allDrivers.length) {
                target.enableInfiniteLoading = false;
            }
        }, 0);
    }

    /**
     * @description Loads the next page of vehicle records into the visible list
     */
    handleLoadMoreVehicles(event) {
        const { target } = event;
        if (this.vehicles.length >= this._allVehicles.length) {
            target.enableInfiniteLoading = false;
            return;
        }
        target.isLoading = true;
        const nextPage = this._allVehicles.slice(0, this.vehicles.length + PAGE_SIZE);
        // eslint-disable-next-line @lwc/lwc/no-async-operation
        setTimeout(() => {
            this.vehicles = nextPage;
            target.isLoading = false;
            if (this.vehicles.length >= this._allVehicles.length) {
                target.enableInfiniteLoading = false;
            }
        }, 0);
    }

    /**
     * @description Loads the next page of property records into the visible list
     */
    handleLoadMoreProperties(event) {
        const { target } = event;
        if (this.properties.length >= this._allProperties.length) {
            target.enableInfiniteLoading = false;
            return;
        }
        target.isLoading = true;
        const nextPage = this._allProperties.slice(0, this.properties.length + PAGE_SIZE);
        // eslint-disable-next-line @lwc/lwc/no-async-operation
        setTimeout(() => {
            this.properties = nextPage;
            target.isLoading = false;
            if (this.properties.length >= this._allProperties.length) {
                target.enableInfiniteLoading = false;
            }
        }, 0);
    }

    // ─── Event Handlers ─────────────────────────────────────────────────

    handleToggleProperties() {
        this.propertiesCollapsed = !this.propertiesCollapsed;
    }

    handleToggleVehicles() {
        this.vehiclesCollapsed = !this.vehiclesCollapsed;
    }

    handleToggleDrivers() {
        this.driversCollapsed = !this.driversCollapsed;
    }

    /**
     * @description Navigates to the Account record page so the user can manage assets there.
     *              This is the single interception point for any "manage assets" intent.
     */
    handleManageAssets() {
        if (!this.accountId) {
            return;
        }
        this[NavigationMixin.GenerateUrl]({
            type: 'standard__recordPage',
            attributes: {
                recordId: this.accountId,
                objectApiName: 'Account',
                actionName: 'view'
            }
        }).then(url => {
            window.open(url, '_blank');
        });
    }

    // ─── Utility ────────────────────────────────────────────────────────

    reduceError(error) {
        if (typeof error === 'string') {
            return error;
        }
        if (error?.body?.message) {
            return error.body.message;
        }
        if (error?.message) {
            return error.message;
        }
        return 'An unexpected error occurred.';
    }
}
