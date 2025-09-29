import { LightningElement, api, wire, track } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import getRecentTasks from '@salesforce/apex/RI_TaskController.getRecentTasks';
import { refreshApex } from '@salesforce/apex';

const TRUNCATE_LENGTH = 30;

export default class RiTask extends NavigationMixin(LightningElement) {
    @api recordId;
    @api objectApiName;
    @track tasks = [];
    @track isLoading = false;
    @track error;
    @track wiredTasksResult;

    get isTasksLoaded() {
        return this.tasks.length > 0;
    }

    get hasMoreTasks() {
        return this.tasks.length >= 5;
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