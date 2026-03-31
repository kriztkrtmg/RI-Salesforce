import { LightningElement, api, track } from 'lwc';
import confirmVehicle from '@salesforce/apex/RI_CrossSellController.confirmVehicle';
import confirmDriver from '@salesforce/apex/RI_CrossSellController.confirmDriver';

const BEST_TIME_LABELS = {
    AT_RENEWAL: 'At Renewal',
    IMMEDIATELY: 'Immediately',
    AT_NEXT_CONTACT: 'At Next Contact'
};

const PRIORITY_CLASS_MAP = {
    CRITICAL: 'priority-badge priority-critical',
    HIGH: 'priority-badge priority-high',
    MEDIUM: 'priority-badge priority-medium',
    LOW: 'priority-badge priority-low'
};

export default class RiCrossSellDetailModal extends LightningElement {
    @api recommendation;
    @api showStartQuoting;
    @api accountId;

    @track addedVehicleVins = {};
    @track addedDriverLicenses = {};

    get shouldShowStartQuoting() {
        return this.showStartQuoting !== false;
    }

    get displayCoverageType() {
        const type = this.recommendation ? this.recommendation.coverage_type : '';
        if (!type) {
            return 'Insurance';
        }
        return type
            .split(/[_\s]+/)
            .map((w) => w.charAt(0).toUpperCase() + w.slice(1).toLowerCase())
            .join(' ') + ' Insurance';
    }

    get priorityLabel() {
        const p = this.recommendation ? this.recommendation.priority : '';
        if (!p) {
            return '';
        }
        return p.charAt(0).toUpperCase() + p.slice(1).toLowerCase();
    }

    get priorityClass() {
        const key = this.recommendation ? (this.recommendation.priority || '').toUpperCase() : '';
        return PRIORITY_CLASS_MAP[key] || 'priority-badge priority-low';
    }

    get hasHouseholdInfo() {
        if (!this.recommendation) {
            return false;
        }
        return this.recommendation.household_name || this.recommendation.opportunity_type;
    }

    get householdLabel() {
        if (!this.recommendation) {
            return '';
        }
        const parts = [];
        if (this.recommendation.household_name) {
            parts.push(this.recommendation.household_name);
        }
        if (this.recommendation.opportunity_type) {
            parts.push(this.recommendation.opportunity_type);
        }
        return parts.join(' \u2022 ');
    }

    get likelihoodLabel() {
        const pct = this.recommendation ? this.recommendation.likelihood_to_convert : 0;
        if (pct >= 80) {
            return 'High likelihood to convert';
        }
        if (pct >= 50) {
            return 'Medium likelihood to convert';
        }
        return 'Low likelihood to convert';
    }

    get estAnnualPremiumFormatted() {
        const monthly = this.recommendation ? this.recommendation.estimated_monthly_premium : 0;
        return this.formatCurrency(monthly * 12);
    }

    get estAnnualSavingsFormatted() {
        const savings = this.recommendation ? this.recommendation.estimated_annual_savings : 0;
        return this.formatCurrency(savings);
    }

    get bestTimeLabel() {
        if (!this.recommendation) {
            return '';
        }
        const key = this.recommendation.best_time_to_act;
        const label = BEST_TIME_LABELS[key] || key || '';
        const days = this.recommendation.days_until_best_time;
        if (days > 0) {
            return 'Best Time: ' + label + ' (' + days + ' days)';
        }
        return 'Best Time: ' + label;
    }

    get hasVehicles() {
        return this.recommendation &&
            this.recommendation.vehicles &&
            this.recommendation.vehicles.length > 0;
    }

    get vehiclesWithState() {
        if (!this.recommendation || !this.recommendation.vehicles) {
            return [];
        }
        return this.recommendation.vehicles.map((v) => {
            const confPct = Math.round((v.confidence_score || 0) * 100);
            return {
                year: v.year,
                make: v.make,
                model: v.model,
                vin: v.vin,
                ownership_type: v.ownership_type,
                confidence_score: v.confidence_score,
                displayName: v.year + ' ' + v.make + ' ' + v.model,
                confidenceLabel: '~ ' + confPct + '% confidence',
                confidenceClass: v.confidence_score >= 0.8
                    ? 'confidence-badge confidence-high'
                    : 'confidence-badge confidence-medium',
                isAdded: this.addedVehicleVins[v.vin] === true
            };
        });
    }

    get hasDrivers() {
        return this.recommendation &&
            this.recommendation.drivers &&
            this.recommendation.drivers.length > 0;
    }

    get driversWithState() {
        if (!this.recommendation || !this.recommendation.drivers) {
            return [];
        }
        return this.recommendation.drivers.map((d) => {
            const detailParts = [];
            if (d.gender) {
                detailParts.push(d.gender);
            }
            if (d.age) {
                detailParts.push(d.age + ' yrs');
            }
            if (d.marital_status) {
                detailParts.push(d.marital_status);
            }
            return {
                first_name: d.first_name,
                last_name: d.last_name,
                license_number: d.license_number,
                gender: d.gender,
                age: d.age,
                marital_status: d.marital_status,
                key: d.license_number || (d.first_name + '-' + d.last_name),
                displayName: d.first_name + ' ' + d.last_name,
                detailLine: detailParts.join(' | '),
                isAdded: this.addedDriverLicenses[d.license_number] === true
            };
        });
    }

    get hasHomeDetails() {
        return this.recommendation && this.recommendation.home_details != null;
    }

    get hasBundleDiscount() {
        return this.recommendation && this.recommendation.bundle_discount != null;
    }

    handleAddVehicle(event) {
        const vin = event.currentTarget.dataset.vin;
        this.addedVehicleVins = Object.assign({}, this.addedVehicleVins);
        this.addedVehicleVins[vin] = true;

        confirmVehicle({
            accountId: this.accountId,
            vin: vin,
            coverageType: this.recommendation.coverage_type
        }).catch(() => {
            // Vehicle still visually added - non-blocking
        });
    }

    handleAddDriver(event) {
        const licenseNumber = event.currentTarget.dataset.license;
        this.addedDriverLicenses = Object.assign({}, this.addedDriverLicenses);
        this.addedDriverLicenses[licenseNumber] = true;

        confirmDriver({
            accountId: this.accountId,
            licenseNumber: licenseNumber,
            coverageType: this.recommendation.coverage_type
        }).catch(() => {
            // Driver still visually added - non-blocking
        });
    }

    handleClose() {
        this.dispatchEvent(new CustomEvent('close'));
    }

    handleStartQuoting() {
        var confirmedVehicles = [];
        var confirmedDrivers = [];

        if (this.recommendation && this.recommendation.vehicles) {
            confirmedVehicles = this.recommendation.vehicles.filter(
                (v) => this.addedVehicleVins[v.vin] === true
            );
        }
        if (this.recommendation && this.recommendation.drivers) {
            confirmedDrivers = this.recommendation.drivers.filter(
                (d) => this.addedDriverLicenses[d.license_number] === true
            );
        }

        this.dispatchEvent(
            new CustomEvent('startquoting', {
                detail: {
                    coverageType: this.recommendation.coverage_type,
                    confirmedVehicles: confirmedVehicles,
                    confirmedDrivers: confirmedDrivers
                }
            })
        );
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
}
