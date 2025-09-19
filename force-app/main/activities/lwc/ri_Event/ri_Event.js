import { LightningElement, api, wire, track } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import getRecentEvents from '@salesforce/apex/RI_EventController.getRecentEvents';
import { refreshApex } from '@salesforce/apex';

const TRUNCATE_LENGTH = 30;

export default class RiEvent extends NavigationMixin(LightningElement) {
    @api recordId;
    @api objectApiName;
    @track events = [];
    @track isLoading = false;
    @track error;
    @track wiredEventsResult;

    get isEventsLoaded() {
        return this.events.length > 0;
    }

    get hasMoreEvents() {
        return this.events.length >= 5;
    }

    @wire(getRecentEvents, { recordId: '$recordId' })
    wiredEvents(result) {
        this.isLoading = true;
        this.wiredEventsResult = result;
        const { data, error } = result;
        if (data) {
            this.events = data.map(event => {
                const isTruncated = event.Description && event.Description.length > TRUNCATE_LENGTH;
                return {
                    ...event,
                    expanded: false,
                    truncatedDescription: isTruncated
                        ? event.Description.substring(0, TRUNCATE_LENGTH) + '...'
                        : event.Description,
                    isTruncated,
                    lastModifiedDateFormatted: event.LastModifiedDate
                        ? new Date(event.LastModifiedDate).toLocaleDateString('en-US', {
                            month: 'short',
                            day: 'numeric',
                            year: 'numeric'
                        })
                        : 'No activity date',
                    formattedSubject: event.Subject || 'Untitled Event',
                    linkName: `/lightning/r/${event.Id}/view`,
                    ownerName: event.Owner?.Name || 'Unassigned',
                    type: event.Type || 'Other',
                    startDateTimeFormatted: event.StartDateTime
                        ? new Date(event.StartDateTime).toLocaleString('en-US', {
                            month: 'short',
                            day: 'numeric',
                            year: 'numeric',
                            hour: 'numeric',
                            minute: '2-digit',
                            hour12: true
                        })
                        : 'No start time',
                    endDateTimeFormatted: event.EndDateTime
                        ? new Date(event.EndDateTime).toLocaleString('en-US', {
                            month: 'short',
                            day: 'numeric',
                            year: 'numeric',
                            hour: 'numeric',
                            minute: '2-digit',
                            hour12: true
                        })
                        : 'No end time',
                    location: event.Location || 'No location'
                };
            });
            this.error = undefined;
        } else if (error) {
            this.error = error.body?.message || 'Error loading events';
            this.events = [];
        }
        this.isLoading = false;
    }

    handleToggleExpand(event) {
        const eventId = event.currentTarget.dataset.id;
        const eventIndex = this.events.findIndex(evt => evt.Id === eventId);
        if (eventIndex !== -1) {
            this.events[eventIndex].expanded = !this.events[eventIndex].expanded;
        }
    }

    handleViewAll() {
        this[NavigationMixin.Navigate]({
            type: 'standard__objectPage',
            attributes: {
                objectApiName: 'Event',
                actionName: 'home'
            },
            state: {
                filterName: 'Recent'
            }
        });
    }

    handleAddEvent() {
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
        refreshApex(this.wiredEventsResult);
    }
}
