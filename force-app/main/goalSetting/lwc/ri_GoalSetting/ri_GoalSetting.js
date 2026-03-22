import { LightningElement, track, wire } from 'lwc';
import USER_ID from '@salesforce/user/Id';
import getUserInfo from '@salesforce/apex/RI_GoalSettingController.getUserInfo';
import getAgencyMembers from '@salesforce/apex/RI_GoalSettingController.getAgencyMembers';
import saveGoals from '@salesforce/apex/RI_GoalSettingController.saveGoals';
import getDashboardData from '@salesforce/apex/RI_GoalSettingController.getDashboardData';
import { formatPremium, calcBarWidthPct } from 'c/goalUtils';

const MONTH_OPTIONS = [
    { label: 'January', value: '1' },
    { label: 'February', value: '2' },
    { label: 'March', value: '3' },
    { label: 'April', value: '4' },
    { label: 'May', value: '5' },
    { label: 'June', value: '6' },
    { label: 'July', value: '7' },
    { label: 'August', value: '8' },
    { label: 'September', value: '9' },
    { label: 'October', value: '10' },
    { label: 'November', value: '11' },
    { label: 'December', value: '12' }
];

const EMPTY_GOAL_FORM = {
    targetBoundPremium: null,
    targetCloseRate: null
};

const PAGE_SIZE = 25;

export default class Ri_GoalSetting extends LightningElement {
    userId = USER_ID;

    @track isAdmin = false;
    @track isModalOpen = false;
    @track agencyMembers = [];
    @track selectedMemberId = 'all';
    @track currentUserMemberId = null;
    @track isEditMode = false;
    @track goalForm = { ...EMPTY_GOAL_FORM };

    @track selectedYear = String(new Date().getFullYear());
    @track selectedMonth = String(new Date().getMonth() + 1);

    @track modalYear = String(new Date().getFullYear());
    @track modalMonth = String(new Date().getMonth() + 1);

    @track _dashboard = null;
    @track currentPage = 1;

    @track modalError = null;
    @track isSaving = false;

    @track showToast = false;
    @track toastTitle = '';
    @track toastDescription = '';
    @track toastIsError = false;
    _toastTimer = null;

    // ─── Renewal Goal Modal ─────────────────────────────────────────────────
    @track isRenewalModalOpen = false;
    @track renewalRateValue = null;
    @track renewalModalError = null;
    @track renewalYear = String(new Date().getFullYear());
    @track renewalMonth = String(new Date().getMonth() + 1);

    // Stores the renewal goal entered by the manager in JS (no DB record until production goals saved)
    _renewalGoalState = null; // { rate: Decimal, year: String, month: String }

    // ─── Multi-select checkboxes ────────────────────────────────────────────
    @track _selectedMemberIds = [];

    // ─── Numeric year/month for wire ──────────────────────────────────────────

    get selectedYearNum() {
        return parseInt(this.selectedYear, 10);
    }

    get selectedMonthNum() {
        return parseInt(this.selectedMonth, 10);
    }

    // ─── Getters ─────────────────────────────────────────────────────────────

    get yearOptions() {
        const currentYear = new Date().getFullYear();
        return Array.from({ length: 7 }, (_, i) => {
            const yr = String(currentYear - 1 + i);
            return { label: yr, value: yr, selected: yr === this.selectedYear };
        });
    }

    get monthOptions() {
        return MONTH_OPTIONS.map(m => ({ ...m, selected: m.value === this.selectedMonth }));
    }

    get modalYearOptions() {
        const currentYear = new Date().getFullYear();
        return Array.from({ length: 7 }, (_, i) => {
            const yr = String(currentYear + i);
            return { label: yr, value: yr, selected: yr === this.modalYear };
        });
    }

    get modalMonthOptions() {
        return MONTH_OPTIONS.map(m => ({ ...m, selected: m.value === this.modalMonth }));
    }

    get renewalYearOptions() {
        const currentYear = new Date().getFullYear();
        return Array.from({ length: 7 }, (_, i) => {
            const yr = String(currentYear + i);
            return { label: yr, value: yr, selected: yr === this.renewalYear };
        });
    }

    get renewalMonthOptions() {
        return MONTH_OPTIONS.map(m => ({ ...m, selected: m.value === this.renewalMonth }));
    }

    get toastClass() {
        return this.toastIsError ? 'gs-toast gs-toast--error' : 'gs-toast';
    }

    showSuccessToast(title, description) {
        if (this._toastTimer) {
            clearTimeout(this._toastTimer);
        }
        this.toastTitle = title;
        this.toastDescription = description || '';
        this.toastIsError = false;
        this.showToast = true;
        // eslint-disable-next-line @lwc/lwc/no-async-operation
        this._toastTimer = setTimeout(() => {
            this.showToast = false;
        }, 5000);
    }

    showErrorToast(title, description) {
        if (this._toastTimer) {
            clearTimeout(this._toastTimer);
        }
        this.toastTitle = title;
        this.toastDescription = description || '';
        this.toastIsError = true;
        this.showToast = true;
        // eslint-disable-next-line @lwc/lwc/no-async-operation
        this._toastTimer = setTimeout(() => {
            this.showToast = false;
        }, 5000);
    }

    handleCloseToast() {
        this.showToast = false;
        if (this._toastTimer) {
            clearTimeout(this._toastTimer);
        }
    }

    get selectedMemberName() {
        const member = this.agencyMembers.find(m => m.id === this.selectedMemberId);
        return member ? member.name : '';
    }

    get isAllSelected() {
        return this._selectedMemberIds.length === this.agencyMembers.length && this.agencyMembers.length > 0;
    }

    get checkboxMembers() {
        return this.agencyMembers.map(m => ({
            ...m,
            selected: this._selectedMemberIds.includes(m.id)
        }));
    }

    get selectedMonthLabel() {
        const option = MONTH_OPTIONS.find(m => m.value === this.selectedMonth);
        return option ? option.label : '';
    }

    get modalTitle() {
        return `${this.selectedMonthLabel} ${this.selectedYear}`;
    }

    get isViewingPastMonth() {
        const now = new Date();
        const curYear = now.getFullYear();
        const curMonth = now.getMonth() + 1;
        const selYear = parseInt(this.selectedYear, 10);
        const selMonth = parseInt(this.selectedMonth, 10);
        return selYear < curYear || (selYear === curYear && selMonth < curMonth);
    }

    get showQuickActionsColumn() {
        return this.isAdmin && !this.isViewingPastMonth && this.agencyMembers.length > 0;
    }

    get canSetGoals() {
        return this.isAdmin && !this.isViewingPastMonth && this.agencyMembers.length > 0;
    }

    // ─── Stats getters ────────────────────────────────────────────────────────

    get formattedTotalPremium() {
        const actual = this._dashboard ? this._dashboard.totalBoundPremium || 0 : 0;
        const target = this._dashboard ? this._dashboard.totalTargetBoundPremium || 0 : 0;
        return `${formatPremium(actual)} / ${formatPremium(target)}`;
    }

    get formattedRenewalRate() {
        const actual = this._dashboard ? this._dashboard.overallRenewalRate || 0 : 0;
        const target = this._dashboard ? this._dashboard.overallTargetRenewalRate || 0 : 0;
        return `${Math.floor(actual)}% / ${Math.floor(target)}%`;
    }

    get formattedCloseRate() {
        const actual = this._dashboard ? this._dashboard.overallCloseRate || 0 : 0;
        const target = this._dashboard ? this._dashboard.overallTargetCloseRate || 0 : 0;
        return `${Math.floor(actual)}% / ${Math.floor(target)}%`;
    }

    get producersOnTrack() {
        if (!this._dashboard || !this._dashboard.rows) return 0;
        return this._dashboard.rows.filter(row => {
            if (row.status === 'not_set') return false;
            return (row.actualBoundPremium || 0) >= (row.targetBoundPremium || 0);
        }).length;
    }

    get producersBehind() {
        if (!this._dashboard || !this._dashboard.rows) return 0;
        return this._dashboard.rows.filter(row => {
            if (row.status === 'not_set') return false;
            return (row.actualBoundPremium || 0) < (row.targetBoundPremium || 0);
        }).length;
    }

    // ─── Row display helpers ──────────────────────────────────────────────────

    get dashboardRows() {
        if (!this._dashboard || !this._dashboard.rows) {
            return [];
        }

        return this._dashboard.rows.map(row => {
            const hasGoal = row.status !== 'not_set';
            const noGoal = row.status === 'not_set';

            // ── Badge ────────────────────────────────────────────────────────
            let badgeClass = 'gs-badge';
            let statusLabel = '';

            if (noGoal) {
                badgeClass += ' gs-badge--not-set';
                statusLabel = 'Not Set';
            } else {
                const premiumOk = (row.actualBoundPremium || 0) >= (row.targetBoundPremium || 0);

                if (premiumOk) {
                    badgeClass += ' gs-badge--on-track';
                    statusLabel = 'On Track';
                } else {
                    badgeClass += ' gs-badge--behind';
                    statusLabel = 'Behind';
                }
            }

            // ── Premium progress bar ──────────────────────────────────────────
            const actual = row.actualBoundPremium || 0;
            const target = row.targetBoundPremium || 0;

            const barWidthPct = calcBarWidthPct(actual, target);

            // Color based on actual vs target
            const barColor = actual >= target ? '#41b658' : '#fe7765';
            const barColorClass = actual >= target ? 'gs-progress__fill--green' : 'gs-progress__fill--red';

            const barStyle = `width: ${barWidthPct.toFixed(1)}%; background: ${barColor};`;

            // ── Premium labels ────────────────────────────────────────────────
            const premiumLabel = hasGoal ? `${formatPremium(actual)} / ${formatPremium(target)}` : '— / —';
            const premiumPctLabel = hasGoal && target > 0 ? `${Math.floor(barWidthPct)}%` : '—';

            // ── Close rate display with color ─────────────────────────────────
            const actualClose = Math.floor(row.actualCloseRate || 0);
            const targetClose = Math.floor(row.targetCloseRate || 0);
            const closeActualClass = actualClose >= targetClose
                ? 'gs-renewal-actual gs-renewal-actual--green'
                : 'gs-renewal-actual gs-renewal-actual--red';

            const showRowAction = !this.isViewingPastMonth &&
                (this.isAdmin || row.memberId === this.currentUserMemberId);

            return {
                memberId: row.memberId,
                memberName: row.memberName,
                badgeClass,
                statusLabel,
                premiumLabel,
                premiumPctLabel,
                barStyle,
                barWidthPct,
                barColorClass,
                closeActual: `${actualClose}%`,
                closeTarget: `${targetClose}%`,
                closeActualClass,
                hasGoal,
                noGoal,
                showRowAction
            };
        });
    }

    // ─── Pagination ───────────────────────────────────────────────────────────

    get totalPages() {
        const total = this.dashboardRows.length;
        return Math.max(1, Math.ceil(total / PAGE_SIZE));
    }

    get pagedRows() {
        const start = (this.currentPage - 1) * PAGE_SIZE;
        return this.dashboardRows.slice(start, start + PAGE_SIZE);
    }

    get isPrevDisabled() {
        return this.currentPage <= 1;
    }

    get isNextDisabled() {
        return this.currentPage >= this.totalPages;
    }

    get pageLabel() {
        return `${this.currentPage} of ${this.totalPages}`;
    }

    get showingLabel() {
        const total = this.dashboardRows.length;
        if (total === 0) return 'Showing 0 results';
        const start = (this.currentPage - 1) * PAGE_SIZE + 1;
        const end = Math.min(this.currentPage * PAGE_SIZE, total);
        return `Showing ${start} to ${end} of ${total}`;
    }

    handlePrevPage() {
        if (!this.isPrevDisabled) {
            this.currentPage -= 1;
        }
    }

    handleNextPage() {
        if (!this.isNextDisabled) {
            this.currentPage += 1;
        }
    }

    // ─── Wire: user role ──────────────────────────────────────────────────────

    @wire(getUserInfo, { userId: '$userId' })
    wiredUserInfo({ data, error }) {
        if (data) {
            this.isAdmin = data.isAdmin === true;
        } else if (error) {
            console.error('Goal Setting: Failed to load user info.', error);
            this.isAdmin = false;
        }
    }

    // ─── Wire: agency members ─────────────────────────────────────────────────

    @wire(getAgencyMembers, { userId: '$userId' })
    wiredAgencyMembers({ data, error }) {
        if (data) {
            this.agencyMembers = data.map((member, index) => ({
                id: member.id,
                userId: member.userId,
                name: member.name,
                role: member.role,
                checkboxId: `chk-member-${member.id || index}`,
                selected: false
            }));
            const self = this.agencyMembers.find(m => m.userId === this.userId);
            this.currentUserMemberId = self ? self.id : null;
        } else if (error) {
            console.error('Goal Setting: Failed to load agency members.', error);
            this.agencyMembers = [];
        }
    }

    // ─── Lifecycle ────────────────────────────────────────────────────────────

    connectedCallback() {
        this.loadDashboard();
    }

    // ─── Dashboard (imperative) ───────────────────────────────────────────────

    loadDashboard() {
        getDashboardData({ userId: this.userId, year: this.selectedYearNum, month: this.selectedMonthNum })
            .then(data => {
                this._dashboard = data;
                this.currentPage = 1;
            })
            .catch(error => {
                console.error('Goal Setting: Failed to load dashboard data.', error);
                this._dashboard = null;
                const msg =
                    error && error.body && error.body.message
                        ? error.body.message
                        : error && error.message
                            ? error.message
                            : 'Unknown error';
                this.showErrorToast('Failed to load dashboard', msg);
            });
    }

    // ─── Header filters ───────────────────────────────────────────────────────

    handleYearChange(event) {
        this.selectedYear = event.target.value;
        this.currentPage = 1;
        this.loadDashboard();
    }

    handleMonthChange(event) {
        this.selectedMonth = event.target.value;
        this.currentPage = 1;
        this.loadDashboard();
    }

    // ─── Set Goals Modal ────────────────────────────────────────────────────

    handleOpenModal() {
        this.goalForm = { ...EMPTY_GOAL_FORM };
        this._selectedMemberIds = this.agencyMembers.map(m => m.id);
        this.isEditMode = false;
        this.modalYear = this.selectedYear;
        this.modalMonth = this.selectedMonth;
        this.modalError = null;
        this.isModalOpen = true;
    }

    handleCloseModal() {
        this.isModalOpen = false;
        this.modalError = null;
    }

    handleBackdropClick(event) {
        if (event.target === event.currentTarget) {
            this.handleCloseModal();
        }
    }

    // ─── Modal year / month ───────────────────────────────────────────────────

    handleModalYearChange(event) {
        this.modalYear = event.target.value;
    }

    handleModalMonthChange(event) {
        this.modalMonth = event.target.value;
    }

    // ─── Multi-select checkboxes ────────────────────────────────────────────

    handleSelectAllToggle(event) {
        if (event.target.checked) {
            this._selectedMemberIds = this.agencyMembers.map(m => m.id);
        } else {
            this._selectedMemberIds = [];
        }
    }

    handleMemberCheckboxChange(event) {
        const memberId = event.target.dataset.id;
        const checked = event.target.checked;
        if (checked) {
            this._selectedMemberIds = [...this._selectedMemberIds, memberId];
        } else {
            this._selectedMemberIds = this._selectedMemberIds.filter(id => id !== memberId);
        }
    }

    // ─── Goal Form ────────────────────────────────────────────────────────────

    handleFormChange(event) {
        const { name, value } = event.target;
        this.goalForm = { ...this.goalForm, [name]: value };
        this.modalError = null;
    }

    // ─── Edit goal (from table row Edit button) ────────────────────────────────

    handleEditGoal(event) {
        const memberId = event.currentTarget.dataset.id;
        this.selectedMemberId = memberId || 'all';
        this.isEditMode = true;
        this.modalYear = this.selectedYear;
        this.modalMonth = this.selectedMonth;

        // Pre-populate form with existing goal values
        const row = this._dashboard && this._dashboard.rows
            ? this._dashboard.rows.find(r => r.memberId === memberId)
            : null;

        this.goalForm = row
            ? {
                targetBoundPremium: row.targetBoundPremium || null,
                targetCloseRate: row.targetCloseRate || null
            }
            : { ...EMPTY_GOAL_FORM };

        this.modalError = null;
        this.isModalOpen = true;
    }

    // ─── Set goal for specific member (from table row Set Goal button) ─────────

    handleOpenModalForMember(event) {
        const memberId = event.currentTarget.dataset.id;
        this.goalForm = { ...EMPTY_GOAL_FORM };
        this.selectedMemberId = memberId || 'all';
        this._selectedMemberIds = memberId ? [memberId] : [];
        this.isEditMode = true;
        this.modalYear = this.selectedYear;
        this.modalMonth = this.selectedMonth;
        this.modalError = null;
        this.isModalOpen = true;
    }

    // ─── Submit Set Goals ───────────────────────────────────────────────────

    handleSetGoals() {
        // Resolve the renewal rate: prefer JS state matching the modal's month/year.
        // Fall back to the dashboard value only when the modal month equals the dashboard's
        // currently-viewed month (edit scenario — rate is already on the record).
        let renewalRate;
        const rgs = this._renewalGoalState;
        const dashboardRateApplies =
            this._dashboard &&
            this._dashboard.overallTargetRenewalRate > 0 &&
            this.modalYear === this.selectedYear &&
            this.modalMonth === this.selectedMonth;

        if (rgs && rgs.year === this.modalYear && rgs.month === this.modalMonth) {
            renewalRate = rgs.rate;
        } else if (dashboardRateApplies) {
            renewalRate = this._dashboard.overallTargetRenewalRate;
        } else {
            const monthLabel = MONTH_OPTIONS.find(m => m.value === this.modalMonth)?.label || this.modalMonth;
            this.modalError = `Please set the Renewal Goal for ${monthLabel} ${this.modalYear} before creating production goals.`;
            return;
        }

        const goalDate = `${this.modalYear}-${String(parseInt(this.modalMonth, 10)).padStart(2, '0')}-01`;

        const premium = parseFloat(this.goalForm.targetBoundPremium);
        const closeRate = parseFloat(this.goalForm.targetCloseRate);

        if (isNaN(premium) || isNaN(closeRate)) {
            this.modalError = 'Please fill in all required fields with valid values.';
            return;
        }

        if (closeRate < 0 || closeRate > 100) {
            this.modalError = 'Target Close Rate must be between 0 and 100.';
            return;
        }

        let targetMembers;
        if (this.isEditMode) {
            targetMembers = this.agencyMembers.filter(m => m.id === this.selectedMemberId);
        } else {
            targetMembers = this.agencyMembers.filter(m => this._selectedMemberIds.includes(m.id));
        }

        // Filter out dummy/fallback members
        targetMembers = targetMembers.filter(m => m.id && !m.id.startsWith('dummy'));

        if (targetMembers.length === 0) {
            this.modalError = 'Please select at least one member.';
            return;
        }

        const goalsPayload = targetMembers.map(member => ({
            agencyMemberId: member.id,
            goalDate,
            targetBoundPremium: premium,
            targetCloseRate: closeRate,
            targetRenewalRate: renewalRate
        }));

        this.isSaving = true;
        saveGoals({ goalsJson: JSON.stringify(goalsPayload) })
            .then(() => {
                this.isSaving = false;
                this.handleCloseModal();
                this.loadDashboard();
                this.showSuccessToast(
                    'Goals set for the member(s)!',
                    'Users can view them from their pipeline'
                );
            })
            .catch(error => {
                this.isSaving = false;
                const raw = error.body ? error.body.message : error.message;
                const match = raw && raw.match(/FIELD_CUSTOM_VALIDATION_EXCEPTION,\s*(.+?)(?:\s*:\s*\[.*?\])?$/);
                this.modalError = match ? match[1] : raw;
            });
    }

    // ─── Renewal Goal Modal ─────────────────────────────────────────────────

    handleOpenRenewalModal() {
        this.renewalRateValue = null;
        this.renewalModalError = null;
        this.renewalYear = this.selectedYear;
        this.renewalMonth = this.selectedMonth;

        // Pre-populate from JS state first; fall back to dashboard value
        if (
            this._renewalGoalState &&
            this._renewalGoalState.year === this.selectedYear &&
            this._renewalGoalState.month === this.selectedMonth
        ) {
            this.renewalRateValue = this._renewalGoalState.rate;
        } else if (this._dashboard && this._dashboard.overallTargetRenewalRate > 0) {
            this.renewalRateValue = this._dashboard.overallTargetRenewalRate;
        }

        this.isRenewalModalOpen = true;
    }

    handleCloseRenewalModal() {
        this.isRenewalModalOpen = false;
        this.renewalModalError = null;
    }

    handleRenewalBackdropClick(event) {
        if (event.target === event.currentTarget) {
            this.handleCloseRenewalModal();
        }
    }

    handleRenewalYearChange(event) {
        this.renewalYear = event.target.value;
    }

    handleRenewalMonthChange(event) {
        this.renewalMonth = event.target.value;
    }

    handleRenewalRateChange(event) {
        this.renewalRateValue = event.target.value;
        this.renewalModalError = null;
    }

    handleSaveRenewalGoal() {
        const rate = parseFloat(this.renewalRateValue);

        if (isNaN(rate)) {
            this.renewalModalError = 'Please enter a valid renewal rate.';
            return;
        }

        if (rate < 0 || rate > 100) {
            this.renewalModalError = 'Target Renewal Rate must be between 0 and 100.';
            return;
        }

        // Block setting renewal goal for a past month
        const now = new Date();
        const selYear = parseInt(this.renewalYear, 10);
        const selMonth = parseInt(this.renewalMonth, 10);
        const isPast =
            selYear < now.getFullYear() ||
            (selYear === now.getFullYear() && selMonth < now.getMonth() + 1);
        if (isPast) {
            const monthLabel = MONTH_OPTIONS.find(m => m.value === this.renewalMonth)?.label || this.renewalMonth;
            this.handleCloseRenewalModal();
            this.showErrorToast(
                'Cannot set renewal goal for a past month',
                `${monthLabel} ${this.renewalYear} has already passed. Please select the current or a future month.`
            );
            return;
        }

        // Store renewal goal in JS — persisted to DB when production goals are saved
        this._renewalGoalState = { rate, year: this.renewalYear, month: this.renewalMonth };

        const monthLabel = MONTH_OPTIONS.find(m => m.value === this.renewalMonth)?.label || this.renewalMonth;
        this.handleCloseRenewalModal();
        this.showSuccessToast(
            'Renewal goal ready!',
            `${rate}% target set for ${monthLabel} ${this.renewalYear} — save production goals to apply`
        );
    }
}
