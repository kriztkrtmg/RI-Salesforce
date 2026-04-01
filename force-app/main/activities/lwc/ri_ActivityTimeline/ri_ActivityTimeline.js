import { LightningElement, api, track } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import getActivities from '@salesforce/apex/RI_ActivityTimelineController.getActivities';
import TIMEZONE from '@salesforce/i18n/timeZone';

const TYPE_ICONS = {
    Task: 'standard:task',
    Event: 'standard:event',
    Email: 'standard:email_chatter',
    Document: 'standard:drafts',
    Message: 'standard:sms',
    Call: 'standard:call',
    Note: 'standard:note',
    Quote: 'standard:quotes',
    PolicyChange: 'custom:custom56'
};
const PAGE_SIZE = 5;

export default class ActivityTimeline extends NavigationMixin(LightningElement) {
    @api recordId;
    @api objectApiName;
    @track groupedActivities = [];
    @track error;
    @track searchTerm = '';
    @track selectedTags = [];
    allActivities = [];
    @track visibleCount = PAGE_SIZE;
    isLoading = false;
    isRefreshing = false; // Flag to prevent multiple rapid refreshes
    lastRefreshTime = 0; // Track last refresh time
    shouldScrollToBottom = false; // Flag to auto-scroll after "Show More"
    expandedActivityIds = new Set(); // Track which activities are currently expanded
    
    // Modal flags
    @track showCallModal = false;
    @track showEmailModal = false;
    @track showNoteModal = false;
    @track showMoreButton = false;
    
    // Dropdown flag
    @track showDropdown = false;
    @track dropdownMenuStyle = '';

    // Auto-refresh interval (3 seconds)
    AUTO_REFRESH_INTERVAL = 3000;
    refreshIntervalId = null;

    connectedCallback() {
        this.loadActivities();
        this.messageHandler = this.handleMessage.bind(this);
        window.addEventListener('message', this.messageHandler);

        this.globalClickHandler = (event) => {
            if (!this.showDropdown) return;
            const dropdown = this.template.querySelector('.custom-dropdown');
            const menu = this.template.querySelector('.custom-dropdown-menu');
            const clickedInsideDropdown = dropdown && dropdown.contains(event.target);
            const clickedInsideMenu = menu && menu.contains(event.target);
            if (!clickedInsideDropdown && !clickedInsideMenu) {
                this.showDropdown = false;
            }
        };
        window.addEventListener('click', this.globalClickHandler);

        this.startAutoRefresh();
    }

    disconnectedCallback() {
        if (this.messageHandler) {
            window.removeEventListener('message', this.messageHandler);
        }
        if (this.globalClickHandler) {
            window.removeEventListener('click', this.globalClickHandler);
        }
        this.stopAutoRefresh();
    }

    /**
     * Starts the auto-refresh interval to fetch activities every 3 seconds
     */
    startAutoRefresh() {
        // Clear any existing interval first
        this.stopAutoRefresh();
        
        this.refreshIntervalId = setInterval(() => {
            // Only refresh if not currently loading to prevent stacking requests
            if (!this.isLoading && !this.isRefreshing) {
                this.isRefreshing = true;
                this.refreshIntervalActivities();
            }
        }, this.AUTO_REFRESH_INTERVAL);
    }

    /**
     * Stops the auto-refresh interval
     */
    stopAutoRefresh() {
        if (this.refreshIntervalId) {
            clearInterval(this.refreshIntervalId);
            this.refreshIntervalId = null;
        }
    }

    renderedCallback() {
        if (this.shouldScrollToBottom) {
            this.shouldScrollToBottom = false;
            const container = this.template.querySelector('.timeline-scroll');
            if (container) {
                container.scrollTop = container.scrollHeight;
            }
        }
    }

    handleMessage(event) {
        // Only process messages from ri_notes
        if (event.data && (event.data.source === 'ri_notes' 
            || event.data.source === 'ri_documentUploader' 
            || event.data.source === 'ri_email' 
            || event.data.source === 'ri_messages' 
            || event.data.source === 'ri_call'
            || event.data.source === 'ri_activities') && event.data.action === 'refreshActivities' ) {
            // Check if it's for the correct record
            if (event.data.recordId === this.recordId) {
                this.loadActivities();
            }
        }
    }

    @api
    refreshActivities() {
        this.loadActivities();
    }

    async refreshIntervalActivities() {
        try {
            // Only get activities for the current record
            const activities = await getActivities({ recordId: this.recordId });
            this.allActivities = activities;
            this.groupActivities();
        } catch (e) {
            this.error = e;
        } finally {
            this.isRefreshing = false;
        }
    }

    async loadActivities() {
        this.isLoading = true;
        this.allActivities = [];
        try {
            // Only get activities for the current record
            const activities = await getActivities({ recordId: this.recordId });
            this.allActivities = activities;
            this.groupActivities();
        } catch (e) {
            this.error = e;
        } finally {
            this.isLoading = false;
            this.isRefreshing = false; // Reset refreshing flag after load
        }
    }

    filterByTags(event) {
        const tag = event.currentTarget.dataset.type;
        const tagElement = event.currentTarget;
        
        const index = this.selectedTags.indexOf(tag);
        if (index === -1) {
            this.selectedTags.push(tag);
            tagElement.classList.add('selected');
        } else {
            this.selectedTags.splice(index, 1);
            tagElement.classList.remove('selected');
        }
        
        this.searchTerm = '';
        this.groupActivities();
    }

    groupActivities() {
        // Filter by search
        let filtered = this.allActivities;
        if (this.searchTerm) {
            filtered = filtered.filter(activity =>
                (activity.subject 
                    || activity.type 
                    || activity.status 
                    || activity.assignedTo 
                    || activity.relatedToName 
                    || activity.description 
                    || activity.fromName 
                    || activity.toName 
                    || activity.createdDate 
                    || activity.dueDate 
                    || activity.startDateTime 
                    || activity.endDateTime 
                    || activity.priority
                    || activity.whatId
                    || activity.whoId 
                    || activity.contextText
                    || activity.activityType
                    || activity.fromName
                    || activity.toName
                    || activity.displayDateTime).toLowerCase().includes(this.searchTerm)
            );
        }

        // Filter out hidden activity types
        if (!this.showQuotes) {
            filtered = filtered.filter(a => a.activityType !== 'Quote');
        }
        if (!this.showPolicyChanges) {
            filtered = filtered.filter(a => a.activityType !== 'PolicyChange');
        }
        if (!this.showCalls) {
            filtered = filtered.filter(a => a.type !== 'Call');
        }

        // Apply tag filters
        if (this.selectedTags.length > 0) {
            filtered = filtered.filter(activity => {
                return this.selectedTags.some(tag => {
                    switch(tag) {
                        case 'Tasks':
                            return activity.activityType === 'Task';
                        case 'Events':
                            return activity.activityType === 'Event';
                        case 'Calls':
                            return activity.type === 'Call';
                        case 'Emails':
                            return activity.activityType === 'Email';
                        case 'Notes':
                            return activity.activityType === 'Note'; // Only actual RI_Notes__c records, not Events with Type 'E&O Notes'
                        case 'SMS':
                            return activity.type === 'SMS';
                        case 'Quotes':
                            return activity.activityType === 'Quote';
                        case 'PolicyChanges':
                            return activity.activityType === 'PolicyChange';
                        default:
                            return false;
                    }
                });
            });
        }

        // Sort by date descending
        filtered.sort((a, b) => {
            const dateA = this.getActivityDate(a);
            const dateB = this.getActivityDate(b);
            return dateB - dateA;
        });
        // Update show more button based on total filtered count
        this.showMoreButton = filtered.length > this.visibleCount;
        // Only show up to visibleCount
        filtered = filtered.slice(0, this.visibleCount);
        // Group by Month Year
        const groups = {};
        filtered.forEach(activity => {
            const date = this.getActivityDate(activity);
            const monthLabel = date.toLocaleString('default', { month: 'long' });
            const year = date.getFullYear();
            const groupLabel = `${monthLabel} • ${year}`;
            if (!groups[groupLabel]) {
                groups[groupLabel] = {
                    label: groupLabel,
                    open: true,
                    activities: [],
                    lineStyle: ''
                };
            }
            groups[groupLabel].activities.push(this.decorateActivity(activity));
        });
        // Set line color for each group (use first activity type in group)
        Object.values(groups).forEach(group => {
            if (group.activities.length > 0) {
                group.lineStyle = `--timeline-line-color: #d8dde6;`;
            }
        });
        this.groupedActivities = Object.values(groups);
    }

    get showMore() {
        return this.showMoreButton;
    }

    get showQuotes() {
        return this.objectApiName !== 'Partner__c';
    }

    get showPolicyChanges() {
        return this.objectApiName !== 'Partner__c';
    }

    get showCalls() {
        return this.objectApiName !== 'Partner__c';
    }

    handleShowMore() {
        this.visibleCount += PAGE_SIZE;
        this.groupActivities();
        this.shouldScrollToBottom = true;
    }

    decorateActivity(activity) {
        const now = new Date();
        const date = this.getActivityDate(activity);
        let contextText = '';
        let displayDateTime = '';
        if (activity.activityType === 'Task') {
            contextText = date < now ? 'You had a ' + activity.type + ' Task' : 'You have a ' + activity.type + ' Task';
            // Task.ActivityDate is a Date-only field, use formatDateOnly to avoid timezone shift
            displayDateTime = this.formatDateOnly(activity.dueDate);
        } else if (activity.activityType === 'Event') {
            contextText = date < now ? 'You had a ' + activity.type + ' Event' : 'You have a ' + activity.type + ' Event';
            displayDateTime = this.formatDateTime(activity.startDateTime);
        } else if (activity.activityType === 'Email') {
            contextText = 'You had a ' + activity.status + ' email';
            displayDateTime = this.formatDateTime(activity.createdDate);
        } else if (activity.activityType === 'Note') {
            contextText = 'You had an ' + activity.type + ' Note';
            displayDateTime = this.formatDateTime(activity.createdDate);
        } else if (activity.activityType === 'Quote') {
            contextText = 'Quote uploaded' + (activity.carrierName ? ' from ' + activity.carrierName : '');
            displayDateTime = this.formatDateTime(activity.createdDate);
        } else if (activity.activityType === 'PolicyChange') {
            contextText = activity.subject || 'Policy Change';
            displayDateTime = this.formatDateTime(activity.createdDate);
        }
        return {
            ...activity,
            iconName: activity.type == 'E&O Notes'
            ? TYPE_ICONS['Document'] 
            : activity.activityType == 'Note'
                ? TYPE_ICONS['Note'] 
                : activity.type == 'SMS' 
                    ? TYPE_ICONS['Message'] 
                    : activity.type == 'Call' 
                        ? TYPE_ICONS['Call'] 
                        : TYPE_ICONS[activity.activityType] || 'standard:log_a_call',
            // Task.ActivityDate is Date-only, don't apply timezone conversion
            DueDateFormatted: this.formatDateOnly(activity.dueDate),
            StartDateTimeFormatted: this.formatDateTime(activity.startDateTime),
            EndDateTimeFormatted: this.formatDateTime(activity.endDateTime),
            CreatedDateFormatted: this.formatDateTime(activity.createdDate),
            contextText,
            displayDateTime,
            link: `/${activity.id}`,
            relatedToLink: activity.relatedToName ? `/${activity.relatedToId}` : '',
            isTask: activity.activityType === 'Task',
            isEvent: activity.activityType === 'Event',
            isEmail: activity.activityType === 'Email',
            isNote: activity.activityType === 'Note',
            isQuote: activity.activityType === 'Quote',
            isPolicyChange: activity.activityType === 'PolicyChange',
            endorsementEffectiveDateFormatted: this.formatDate(activity.endorsementEffectiveDate),
            appUpdatedDisplay: activity.activityType === 'PolicyChange' ? (activity.appUpdated ? 'Yes' : 'No') : '',
            formattedPremium: activity.premium != null ? new Intl.NumberFormat('en-US', { style: 'currency', currency: 'USD' }).format(activity.premium) : '',
            open: this.expandedActivityIds.has(activity.id),
            chevronIcon: this.expandedActivityIds.has(activity.id) ? 'utility:chevrondown' : 'utility:chevronright',
            policyName: activity.relatedToName || '',
            assignedToLink : activity.assignedToId ? `/${activity.assignedToId}` : '',
            assignedToName: activity.assignedTo || '',
            sanitizedDescription: this.sanitizeHtmlContent(activity.description)
        };
    }

    sanitizeHtmlContent(html) {
        if (!html) return '';
        let result = html.replace(/<\/p>/gi, '.');
        result = result.replace(/<[^>]*>/g, '');
        return result.trim();
    }

    /**
     * Format a datetime string to user's Salesforce timezone
     * @param {string} dateTimeStr - ISO datetime string from Apex
     * @returns {string} Formatted datetime in user's timezone
     */
    formatDateTime(dateTimeStr) {
        if (!dateTimeStr) return '';
        return new Intl.DateTimeFormat('en-US', {
            year: 'numeric',
            month: 'numeric',
            day: 'numeric',
            hour: 'numeric',
            minute: 'numeric',
            second: 'numeric',
            timeZone: TIMEZONE
        }).format(new Date(dateTimeStr));
    }

    /**
     * Format a date string to user's Salesforce timezone (date only)
     * @param {string} dateStr - ISO date string from Apex
     * @returns {string} Formatted date in user's timezone
     */
    formatDate(dateStr) {
        if (!dateStr) return '';
        return new Intl.DateTimeFormat('en-US', {
            year: 'numeric',
            month: 'numeric',
            day: 'numeric',
            timeZone: TIMEZONE
        }).format(new Date(dateStr));
    }

    /**
     * Format a date-only value WITHOUT timezone conversion.
     * Use this for Salesforce Date fields (not DateTime) like Task.ActivityDate.
     * These fields have no time component and should not be shifted by timezone.
     * @param {string} dateStr - Date string from Apex (YYYY-MM-DD format)
     * @returns {string} Formatted date without timezone shift
     */
    formatDateOnly(dateStr) {
        if (!dateStr) return '';
        // For date-only strings (YYYY-MM-DD), parse without timezone conversion
        // by using UTC interpretation to avoid local timezone shift
        const dateOnly = typeof dateStr === 'string' && !dateStr.includes('T') 
            ? dateStr + 'T00:00:00' // Treat as local midnight, not UTC
            : dateStr;
        return new Intl.DateTimeFormat('en-US', {
            year: 'numeric',
            month: 'numeric',
            day: 'numeric'
        }).format(new Date(dateOnly));
    }
    
    getActivityDate(activity) {
        if (activity.activityType === 'Task') {
            return new Date(activity.dueDate);
        } else if (activity.activityType === 'Event') {
            return new Date(activity.startDateTime);
        } else {
            return new Date(activity.createdDate);
        }
    }

    handleSearch(event) {
        this.searchTerm = event.target.value.toLowerCase();
        this.visibleCount = PAGE_SIZE;
        this.groupActivities();
    }

    toggleActivity(event) {
        const activityId = event.currentTarget.dataset.id;
        // Update the persistent expanded state
        if (this.expandedActivityIds.has(activityId)) {
            this.expandedActivityIds.delete(activityId);
        } else {
            this.expandedActivityIds.add(activityId);
        }
        this.groupedActivities = this.groupedActivities.map(group => {
            const updatedActivities = group.activities.map(activity => {
                if (activity.id === activityId) {
                    const open = !activity.open;
                    return {
                        ...activity,
                        open,
                        chevronIcon: open ? 'utility:chevrondown' : 'utility:chevronright'
                    };
                }
                return activity;
            });
            return { ...group, activities: updatedActivities };
        });
    }

    toggleDropdown(event) {
        event.stopPropagation();
        this.showDropdown = !this.showDropdown;

        if (this.showDropdown) {
            const btn = this.template.querySelector('.custom-dropdown-button');
            if (btn) {
                const rect = btn.getBoundingClientRect();
                const menuHeight = 200;
                const spaceBelow = window.innerHeight - rect.bottom;
                const top = spaceBelow < menuHeight
                    ? rect.top - menuHeight     // flip upward
                    : rect.bottom;             // drop downward
                this.dropdownMenuStyle = `top: ${top}px; left: ${rect.left}px;`;
            }
        }
    }

    handleRootClick(event) {
        if (!this.showDropdown) {
            return;
        }
        const dropdown = this.template.querySelector('.custom-dropdown');
        if (dropdown && !dropdown.contains(event.target)) {
            this.showDropdown = false;
        }
    }

    handleMenuSelect(event) {
        const selectedValue = event.currentTarget.dataset.value;
        this.showDropdown = false;
        
        switch(selectedValue) {
            case 'task':
                this.navigateToNewTask();
                break;
            case 'event':
                this.navigateToNewEvent();
                break;
            case 'call':
                this.showCallModal = true;
                break;
            case 'email':
                this.showEmailModal = true;
                break;
            case 'note':
                this.showNoteModal = true;
                break;
            default:
                break;
        }
    }

    navigateToNewTask() {
        this[NavigationMixin.Navigate]({
            type: 'standard__objectPage',
            attributes: {
                objectApiName: 'Task',
                actionName: 'new'
            },
            state: {
                defaultFieldValues: `WhatId=${this.recordId}`
            }
        });
    }

    navigateToNewEvent() {
        this[NavigationMixin.Navigate]({
            type: 'standard__objectPage',
            attributes: {
                objectApiName: 'Event',
                actionName: 'new'
            },
            state: {
                defaultFieldValues: `WhatId=${this.recordId}`
            }
        });
    }

    closeModal() {
        this.showCallModal = false;
        this.showEmailModal = false;
        this.showNoteModal = false;
    }
}