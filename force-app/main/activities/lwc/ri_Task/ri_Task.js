import { LightningElement, api, wire, track } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import getRecentTasks from '@salesforce/apex/RI_TaskController.getRecentTasks';
import createTask from '@salesforce/apex/RI_TaskController.createTask';
import { getPicklistValues } from 'lightning/uiObjectInfoApi';
import { refreshApex } from '@salesforce/apex';

const TRUNCATE_LENGTH = 30;
const MASTER_RECORD_TYPE_ID = '012000000000000AAA';

export default class RiTask extends NavigationMixin(LightningElement) {
    @api recordId;
    @api objectApiName;
    @api showAddTaskOnly = false;
    @track tasks = [];
    @track isLoading = false;
    @track error;
    @track wiredTasksResult;
    @track showForm = false;
    @track taskData = {
        Subject: '',
        Status: 'Not Started',
        Priority: 'Normal',
        ActivityDate: '',
        Description: '',
        WhatId: '',
        Type: '',
        AssignedTo: '',
        Comment: ''
    };

    // Track picklist options
    @track statusOptions = [];
    @track typeOptions = [];

    get isTasksLoaded() {
        return this.tasks.length > 0;
    }

    get hasMoreTasks() {
        return this.tasks.length >= 5;
    }

    connectedCallback() {
        try {
            if (this.showAddTaskOnly) {
                this.showForm = true;
            }
        } catch (error) {
            console.error('Error in connectedCallback:', error);
        }
    }

    // Wire services for picklists using master record type ID
    @wire(getPicklistValues, { recordTypeId: MASTER_RECORD_TYPE_ID, fieldApiName: 'Task.Status' })
    wiredStatusPicklistValues({ error, data }) {
        if (data) {
            this.statusOptions = data.values;
            console.log('Status options loaded:', this.statusOptions);
        } else if (error) {
            console.error('Error fetching status picklist values', error);
            // Fallback options if wire service fails
            this.statusOptions = [
                { label: 'Not Started', value: 'Not Started' },
                { label: 'In Progress', value: 'In Progress' },
                { label: 'Completed', value: 'Completed' },
                { label: 'Waiting on someone else', value: 'Waiting on someone else' },
                { label: 'Deferred', value: 'Deferred' }
            ];
        }
    }

    @wire(getPicklistValues, { recordTypeId: MASTER_RECORD_TYPE_ID, fieldApiName: 'Task.Type' })
    wiredTypePicklistValues({ error, data }) {
        if (data) {
            this.typeOptions = data.values;
            console.log('Type options loaded:', this.typeOptions);
        } else if (error) {
            console.error('Error fetching type picklist values', error);
            // Fallback options if wire service fails
            this.typeOptions = [
                { label: 'Call', value: 'Call' },
                { label: 'Email', value: 'Email' },
                { label: 'Meeting', value: 'Meeting' },
                { label: 'Follow-up', value: 'Follow-up' },
                { label: 'Review', value: 'Review' },
                { label: 'Document Review', value: 'Document Review' },
                { label: 'Client Contact', value: 'Client Contact' }
            ];
        }
    }

    get taskPriorityOptions() {
        return [
            { label: 'High', value: 'High' },
            { label: 'Normal', value: 'Normal' },
            { label: 'Low', value: 'Low' }
        ];
    }

    @wire(getRecentTasks, { recordId: '$recordId' })
    wiredTasks(result) {
        this.isLoading = true;
        this.wiredTasksResult = result;
        const { data, error } = result;
        if (data) {
            this.tasks = data.map(task => {
                const isTruncated = task.Description && task.Description.length > TRUNCATE_LENGTH;
                return {
                    ...task,
                    expanded: false,
                    truncatedDescription: isTruncated
                        ? task.Description.substring(0, TRUNCATE_LENGTH) + '...'
                        : task.Description,
                    isTruncated,
                    lastModifiedDateFormatted: task.LastModifiedDate
                        ? new Date(task.LastModifiedDate).toLocaleDateString('en-US', {
                            month: 'short',
                            day: 'numeric',
                            year: 'numeric'
                        })
                        : 'No activity date',
                    formattedSubject: task.Subject || 'Untitled Task',
                    linkName: `/lightning/r/${task.Id}/view`,
                    ownerName: task.Owner?.Name || 'Unassigned',
                    status: task.Status || 'Not Started',
                    priority: task.Priority || 'Normal'
                };
            });
            this.error = undefined;
        } else if (error) {
            console.error('Error loading tasks:', error);
            this.error = error.body?.message || 'Error loading tasks';
            this.tasks = [];
        }
        this.isLoading = false;
    }

    handleToggleExpand(event) {
        const taskId = event.currentTarget.dataset.id;
        const taskIndex = this.tasks.findIndex(task => task.Id === taskId);
        if (taskIndex !== -1) {
            this.tasks[taskIndex].expanded = !this.tasks[taskIndex].expanded;
        }
    }

    handleViewAll() {
        this[NavigationMixin.Navigate]({
            type: 'standard__objectPage',
            attributes: {
                objectApiName: 'Task',
                actionName: 'home'
            },
            state: {
                filterName: 'Recent'
            }
        });
    }

    @api
    showTaskForm() {
        this.showForm = true;
        if (this.recordId) {
            this.taskData.WhatId = this.recordId;
        }
    }

    @api
    hideTaskForm() {
        this.showForm = false;
        this.resetForm();
    }

    handleInputChange(event) {
        const { name, value } = event.target;
        console.log('Input change:', name, value);
        
        // Handle record picker for AssignedTo
        if (name === 'AssignedTo' && event.detail && event.detail.recordId) {
            this.taskData[name] = event.detail.recordId;
        } else {
            this.taskData[name] = value;
        }
    }

    handleSubmit() {
        this.isLoading = true;
        this.error = null;

        try {
            createTask({ taskData: this.taskData })
                .then(() => {
                    this.dispatchEvent(new CustomEvent('tasksuccess', {
                        detail: { recordId: this.recordId }
                    }));
                    this.hideTaskForm();
                    refreshApex(this.wiredTasksResult);
                })
                .catch(error => {
                    console.error('Error creating task:', error);
                    this.error = error.body?.message || 'An error occurred while creating the task.';
                })
                .finally(() => {
                    this.isLoading = false;
                });
        } catch (error) {
            console.error('Error in handleSubmit:', error);
            this.error = 'An unexpected error occurred.';
            this.isLoading = false;
        }
    }

    handleCancel() {
        this.hideTaskForm();
    }

    resetForm() {
        this.taskData = {
            Subject: '',
            Status: 'Not Started',
            Priority: 'Normal',
            ActivityDate: '',
            Description: '',
            WhatId: this.recordId || '',
            Type: '',
            AssignedTo: '',
            Comment: ''
        };
        this.error = null;
    }

    handleAddTask() {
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
        refreshApex(this.wiredTasksResult);
    }
}