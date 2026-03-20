import { LightningElement, track, wire } from 'lwc';
import USER_ID from '@salesforce/user/Id';
import getUserInfo from '@salesforce/apex/RI_GoalSettingController.getUserInfo';
import getAgencyMembers from '@salesforce/apex/RI_GoalSettingController.getAgencyMembers';
import saveGoals from '@salesforce/apex/RI_GoalSettingController.saveGoals';
import getDashboardData from '@salesforce/apex/RI_GoalSettingController.getDashboardData';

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
    targetRenewalRate: null,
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

    @track showToast = false;
    @track toastTitle = '';
    @track toastDescription = '';
    @track toastIsError = false;
    _toastTimer = null;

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
        return this.selectedMemberId === 'all';
    }

    get appliesToOptions() {
        return this.agencyMembers.map(m => ({
            ...m,
            selected: m.id === this.selectedMemberId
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
        return !this.isViewingPastMonth && this.agencyMembers.length > 0;
    }

    get canSetGoals() {
        return !this.isViewingPastMonth && this.agencyMembers.length > 0;
    }

    // ─── Stats getters ────────────────────────────────────────────────────────

    _fmtPremium(val) {
        if (val >= 1000000) return `$${(val / 1000000).toFixed(1)}M`;
        if (val >= 1000) return `$${(val / 1000).toFixed(1)}K`;
        return `$${Math.round(val)}`;
    }

    get formattedTotalPremium() {
        const actual = this._dashboard ? this._dashboard.totalBoundPremium || 0 : 0;
        const target = this._dashboard ? this._dashboard.totalTargetBoundPremium || 0 : 0;
        return `${this._fmtPremium(actual)} / ${this._fmtPremium(target)}`;
    }

    get formattedRenewalRate() {
        const actual = this._dashboard ? this._dashboard.overallRenewalRate || 0 : 0;
        return `${Math.floor(actual)}% / 95%`;
    }

    get formattedCloseRate() {
        const actual = this._dashboard ? this._dashboard.overallCloseRate || 0 : 0;
        return `${Math.floor(actual)}% / 15%`;
    }

    get producersOnTrack() {
        if (!this._dashboard || !this._dashboard.rows) return 0;
        return this._dashboard.rows.filter(row => {
            if (row.status === 'not_set') return false;
            const premiumOk = (row.actualBoundPremium || 0) >= (row.targetBoundPremium || 0);
            const renewalOk = (row.actualRenewalRate || 0) >= (row.targetRenewalRate || 0);
            return premiumOk && renewalOk;
        }).length;
    }

    get producersBehind() {
        if (!this._dashboard || !this._dashboard.rows) return 0;
        return this._dashboard.rows.filter(row => {
            if (row.status === 'not_set') return false;
            const premiumOk = (row.actualBoundPremium || 0) >= (row.targetBoundPremium || 0);
            const renewalOk = (row.actualRenewalRate || 0) >= (row.targetRenewalRate || 0);
            return !(premiumOk && renewalOk);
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
            let statusDetail = '';

            if (noGoal) {
                badgeClass += ' gs-badge--not-set';
                statusLabel = 'Not Set';
                statusDetail = '';
            } else {
                const premiumOk = (row.actualBoundPremium || 0) >= (row.targetBoundPremium || 0);
                const renewalOk = (row.actualRenewalRate || 0) >= (row.targetRenewalRate || 0);

                if (premiumOk && renewalOk) {
                    badgeClass += ' gs-badge--on-track';
                    statusLabel = 'On Track';
                } else {
                    badgeClass += ' gs-badge--behind';
                    statusLabel = 'Behind';
                }
                statusDetail = 'On NB, Renewal';
            }

            // ── Premium progress bar ──────────────────────────────────────────
            const actual = row.actualBoundPremium || 0;
            const target = row.targetBoundPremium || 0;

            let barWidthPct = 0;
            if (target > 0) {
                barWidthPct = Math.min(100, Math.max(0, (actual / target) * 100));
            }

            // Color based on actual vs target
            const barColor = actual >= target ? '#41b658' : '#fe7765';
            const barColorClass = actual >= target ? 'gs-progress__fill--green' : 'gs-progress__fill--red';

            const barStyle = `width: ${barWidthPct.toFixed(1)}%; background: ${barColor};`;

            // ── Premium labels ────────────────────────────────────────────────
            const fmtPremium = val => {
                if (val >= 1000000) return `$${(val / 1000000).toFixed(1)}M`;
                if (val >= 1000) return `$${(val / 1000).toFixed(1)}K`;
                return `$${Math.round(val)}`;
            };

            const premiumLabel = hasGoal ? `${fmtPremium(actual)} / ${fmtPremium(target)}` : '— / —';
            const premiumPctLabel = hasGoal && target > 0 ? `${Math.floor(barWidthPct)}%` : '—';

            // ── Renewal rate display with color ──────────────────────────────
            const actualRenewal = Math.floor(row.actualRenewalRate || 0);
            const targetRenewal = Math.floor(row.targetRenewalRate || 0);
            const renewalActualClass = actualRenewal >= targetRenewal
                ? 'gs-renewal-actual gs-renewal-actual--green'
                : 'gs-renewal-actual gs-renewal-actual--red';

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
                statusDetail,
                premiumLabel,
                premiumPctLabel,
                barStyle,
                barWidthPct,
                barColorClass,
                renewalActual: `${actualRenewal}%`,
                renewalTarget: `${targetRenewal}%`,
                renewalActualClass,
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

    // ─── Modal ────────────────────────────────────────────────────────────────

    handleOpenModal() {
        this.goalForm = { ...EMPTY_GOAL_FORM };
        this.selectedMemberId = 'all';
        this.isEditMode = false;
        this.modalYear = this.selectedYear;
        this.modalMonth = this.selectedMonth;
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

    // ─── Applies To ───────────────────────────────────────────────────────────

    handleAppliesToChange(event) {
        this.selectedMemberId = event.target.value;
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
                targetRenewalRate: row.targetRenewalRate || null,
                targetCloseRate: row.targetCloseRate || null
            }
            : { ...EMPTY_GOAL_FORM };

        this.isModalOpen = true;
    }

    // ─── Set goal for specific member (from table row Set Goal button) ─────────

    handleOpenModalForMember(event) {
        const memberId = event.currentTarget.dataset.id;
        this.goalForm = { ...EMPTY_GOAL_FORM };
        this.selectedMemberId = memberId || 'all';
        this.isEditMode = true;
        this.modalYear = this.selectedYear;
        this.modalMonth = this.selectedMonth;
        this.isModalOpen = true;
    }

    // ─── Submit ───────────────────────────────────────────────────────────────

    handleSetGoals() {
        const goalDate = `${this.modalYear}-${String(parseInt(this.modalMonth, 10)).padStart(2, '0')}-01`;

        const premium = parseFloat(this.goalForm.targetBoundPremium);
        const renewalRate = parseFloat(this.goalForm.targetRenewalRate);
        const closeRate = parseFloat(this.goalForm.targetCloseRate);

        if (isNaN(premium) || isNaN(renewalRate) || isNaN(closeRate)) {
            this.modalError = 'Please fill in all required fields with valid values.';
            return;
        }

        if (renewalRate < 0 || renewalRate > 100) {
            this.modalError = 'Target Renewal Rate must be between 0 and 100.';
            return;
        }

        if (closeRate < 0 || closeRate > 100) {
            this.modalError = 'Target Close Rate must be between 0 and 100.';
            return;
        }

        const candidates =
            this.selectedMemberId === 'all'
                ? [...this.agencyMembers]
                : this.agencyMembers.filter(m => m.id === this.selectedMemberId);

        // Filter out dummy/fallback members that have no real Salesforce ID
        const targetMembers = candidates.filter(m => m.id && !m.id.startsWith('dummy'));

        if (targetMembers.length === 0) {
            this.modalError = 'No valid agency members found. Please ensure agency members are set up in the org.';
            return;
        }

        const goalsPayload = targetMembers.map(member => ({
            agencyMemberId: member.id,
            goalDate,
            targetBoundPremium: premium,
            targetRenewalRate: renewalRate,
            targetCloseRate: closeRate
        }));

        saveGoals({ goalsJson: JSON.stringify(goalsPayload) })
            .then(() => {
                this.handleCloseModal();
                this.loadDashboard();
                this.showSuccessToast(
                    'Goals set for the producers!',
                    'Users can view them from their pipeline'
                );
            })
            .catch(error => {
                const raw = error.body ? error.body.message : error.message;
                const match = raw && raw.match(/FIELD_CUSTOM_VALIDATION_EXCEPTION,\s*(.+?)(?:\s*:\s*\[.*?\])?$/);
                this.modalError = match ? match[1] : raw;
            });
    }
}
