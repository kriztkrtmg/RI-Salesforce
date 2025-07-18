import { LightningElement, api, track } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import getActivities from '@salesforce/apex/RI_ActivityTimelineController.getActivities';
import getPriorPolicyActivities from '@salesforce/apex/RI_ActivityTimelineController.getPriorPolicyActivities';

const TYPE_ICONS = {
    Task: 'standard:task',
    Event: 'standard:event',
    Email: 'standard:email_chatter',
    Document: 'standard:drafts',
    Message: 'standard:sms',
    Call: 'standard:call',
    Note: 'standard:note'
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

    // Modal properties
    @track showModal = false;
    @track modalTitle = '';
    @track showNotes = false;
    @track showEmail = false;
    @track showMessages = false;
    @track showCall = false;
    @track showTask = false;
    @track showEvent = false;
    @track pendingTaskForm = false;
    @track pendingEventForm = false;

    // Getter to determine object type from recordId if not provided
    get resolvedObjectApiName() {
        if (this.objectApiName) {
            return this.objectApiName;
        }
        
        // Try to determine from recordId prefix
        if (this.recordId) {
            if (this.recordId.startsWith('a0')) {
                return 'VRNA__Policy__c';
            } else if (this.recordId.startsWith('001')) {
                return 'Account';
            } else if (this.recordId.startsWith('003')) {
                return 'Contact';
            } else if (this.recordId.startsWith('006')) {
                return 'Opportunity';
            }
        }
        
        return 'VRNA__Policy__c'; // Default fallback
    }

    connectedCallback() {
        this.loadActivities();
        // Listen for refresh messages from ri_notes
        this.messageHandler = this.handleMessage.bind(this);
        window.addEventListener('message', this.messageHandler);
        
        // Listen for keyboard events to close modal
        this.keyHandler = this.handleKeyDown.bind(this);
        document.addEventListener('keydown', this.keyHandler);
    }

    disconnectedCallback() {
        // Clean up event listeners
        if (this.messageHandler) {
            window.removeEventListener('message', this.messageHandler);
        }
        if (this.keyHandler) {
            document.removeEventListener('keydown', this.keyHandler);
        }
    }

    renderedCallback() {
        // Check if we need to show task form
        if (this.pendingTaskForm) {
            const taskComponent = this.template.querySelector('c-ri-task');
            if (taskComponent) {
                taskComponent.showTaskForm();
                this.pendingTaskForm = false;
            }
        }
        
        // Check if we need to show event form
        if (this.pendingEventForm) {
            const eventComponent = this.template.querySelector('c-ri-event');
            if (eventComponent) {
                eventComponent.showEventForm();
                this.pendingEventForm = false;
            }
        }

        // Check if we need to show email form
        if (this.showEmail) {
            const emailComponent = this.template.querySelector('c-ri-email');
            if (emailComponent) {
                emailComponent.showEmailForm();
            }
        }
    }

    handleMessage(event) {
        // Only process messages from ri_notes
        if (event.data && (event.data.source === 'ri_notes' 
            || event.data.source === 'ri_email' 
            || event.data.source === 'ri_messages' 
            || event.data.source === 'ri_call'
            || event.data.source === 'ri_task'
            || event.data.source === 'ri_activities') && event.data.action === 'refreshActivities' ) {
            // Check if it's for the correct record
            if (event.data.recordId === this.recordId) {
                this.loadActivities();
                // Close modal if it's open
                if (this.showModal) {
                    this.closeModal();
                }
            }
        }
    }

    handleKeyDown(event) {
        // Close modal on Escape key
        if (event.key === 'Escape' && this.showModal) {
            this.closeModal();
        }
    }

    handleDrawerClick(event) {
        // Prevent modal from closing when clicking inside the drawer
        event.stopPropagation();
    }

    @api
    refreshActivities() {
        this.loadActivities();
    }

    async loadActivities() {
        this.isLoading = true;
        this.allActivities = [];
        let activities = [];
        try {
            activities = await getActivities({ recordId: this.recordId });
            // If Policy, get prior activities
            if (this.recordId && this.recordId.startsWith('a0')) {
                const prior = await getPriorPolicyActivities({ policyId: this.recordId });
                activities = activities.concat(prior);
            }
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
                            return activity.type === 'E&O Notes' || activity.activityType === 'Note';
                        case 'SMS':
                            return activity.type === 'SMS';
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
        return this.allActivities.length > this.visibleCount;
    }

    handleShowMore() {
        this.visibleCount += PAGE_SIZE;
        this.groupActivities();
    }

    decorateActivity(activity) {
        const now = new Date();
        const date = this.getActivityDate(activity);
        let contextText = '';
        let displayDateTime = '';
        if (activity.activityType === 'Task') {
            contextText = date < now ? 'You had a ' + activity.type + ' Task' : 'You have a ' + activity.type + ' Task';
            displayDateTime = activity.dueDate ? new Date(activity.dueDate).toLocaleString() : '';
        } else if (activity.activityType === 'Event') {
            contextText = date < now ? 'You had a ' + activity.type + ' Event' : 'You have a ' + activity.type + ' Event';
            displayDateTime = activity.startDateTime ? new Date(activity.startDateTime).toLocaleString() : '';
        } else if (activity.activityType === 'Email') {
            contextText = 'You had a ' + activity.status + ' email';
            displayDateTime = activity.createdDate ? new Date(activity.createdDate).toLocaleString() : '';
        } else if (activity.activityType === 'Note') {
            contextText = 'You had an ' + activity.type + ' Note';
            displayDateTime = activity.createdDate ? new Date(activity.createdDate).toLocaleString() : '';
        }
        return {
            ...activity,
            iconName: activity.type == 'E&O Notes' || activity.activityType == 'Note'
                ? TYPE_ICONS['Document'] 
                : activity.type == 'SMS' 
                    ? TYPE_ICONS['Message'] 
                    : activity.type == 'Call' 
                        ? TYPE_ICONS['Call'] 
                        : TYPE_ICONS[activity.activityType] || 'standard:log_a_call',
            DueDateFormatted: activity.dueDate ? new Date(activity.dueDate).toLocaleString() : '',
            StartDateTimeFormatted: activity.startDateTime ? new Date(activity.startDateTime).toLocaleString() : '',
            EndDateTimeFormatted: activity.endDateTime ? new Date(activity.endDateTime).toLocaleString() : '',
            CreatedDateFormatted: activity.createdDate ? new Date(activity.createdDate).toLocaleString() : '',
            contextText,
            displayDateTime,
            link: `/${activity.id}`,
            relatedToLink: activity.relatedToName ? `/${activity.relatedToId}` : '',
            isTask: activity.activityType === 'Task',
            isEvent: activity.activityType === 'Event',
            isEmail: activity.activityType === 'Email',
            isNote: activity.activityType === 'Note',
            open: false,
            chevronIcon: 'utility:chevronright',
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

    // Modal methods
    openModal(event) {
        event.stopPropagation();
        const type = event.currentTarget.dataset.type;
        
        // Reset all modal states
        this.showNotes = false;
        this.showEmail = false;
        this.showMessages = false;
        this.showCall = false;
        this.showTask = false;
        this.showEvent = false;
        
        // Set modal title and show appropriate component
        switch(type) {
            case 'Tasks':
                this.modalTitle = 'New Task';
                this.openStandardTaskPage();
                break;
            case 'Events':
                this.modalTitle = 'New Event';
                this.openStandardEventPage();
                break;
            case 'Calls':
                this.modalTitle = 'Make a Call';
                this.showCall = true;
                break;
            case 'Emails':
                this.modalTitle = 'Send Email';
                this.showEmail = true;
                break;
            case 'SMS':
                this.modalTitle = 'Send SMS';
                this.showMessages = true;
                break;
            case 'Notes':
                this.modalTitle = 'Add Note';
                this.showNotes = true;
                break;
        }
        
        this.showModal = true;
    }

    closeModal() {
        this.showModal = false;
        // Reset all modal states
        this.showNotes = false;
        this.showEmail = false;
        this.showMessages = false;
        this.showCall = false;
        this.showTask = false;
        this.showEvent = false;
    }

    openStandardTaskPage() {
        // Show task form in modal
        this.showTask = true;
        this.pendingTaskForm = true;
    }

    openStandardEventPage() {
        // Show event form in modal
        this.showEvent = true;
        this.pendingEventForm = true;
    }



    handleTaskSuccess() {
        this.closeModal();
        this.loadActivities();
    }

    handleEventSuccess() {
        this.closeModal();
        this.loadActivities();
    }


}