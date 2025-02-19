import { LightningElement, api, wire } from 'lwc';
import getCallLogsByAccountId from "@salesforce/apex/RI_CallLogController.getCallLogsByAccountId";

export default class Ri_CallLogDetails extends LightningElement {
    @api recordId;

    error;
    callLogs;
    isLoading = true;
    noCallLogs = 'Currently, no call details are available for this account.'

    columns = [
		{
			label: "Call Log",
			fieldName: "CallLogUrl",
			type: "url",
			typeAttributes: {
				label: { fieldName: "CallLogName" },
				target: "_self"
			}
		},
		{ label: "Channel Name", fieldName: "Channel_Name__c" },
		{ label: "Duration", fieldName: "Duration__c" },
		{ label: "Direction", fieldName: "Direction__c" },
        { label: "Media Type", fieldName: "Media_Type__c" },
        { label: "CSAT Score", fieldName: "CSAT_Score__c" },
        { label: "Interaction Creation Time", fieldName: "Interaction_Creation_Time__c" }
	];

    @wire(getCallLogsByAccountId, {accountId: "$recordId"})
    wiredRelatedData({ error, data }) {
        if (data) {
            if (data.length === 0) {
                this.callLogs = undefined;
            } else {
                this.callLogs = data.map(record => {
                    let strUtcDt = this.formattedDateTime(record.Interaction_Creation_Time__c);
                    return {
                        CallLogUrl: `/lightning/r/${record.Id}/view`,
                        CallLogName: record.Name,
                        Channel_Name__c: record.Channel_Name__c,
                        Duration__c: record.Duration__c,
                        Direction__c: record.Direction__c,
                        Media_Type__c: record.Media_Type__c,
                        CSAT_Score__c: record.CSAT_Score__c,
                        Interaction_Creation_Time__c : strUtcDt
                    };
                });
                this.error = undefined;
            }
        } else if (error) {
            this.error = error;
            this.callLogs = undefined;
        }
        this.isLoading = false;
    }

    formattedDateTime(utcString) {

        if (!utcString) return null;

        let date = new Date(utcString);
        date.setUTCHours(date.getUTCHours() - 5); // Convert UTC to EST

        let year = date.getUTCFullYear();
        let month = String(date.getUTCMonth() + 1).padStart(2, '0'); // Two-digit month
        let day = String(date.getUTCDate()).padStart(2, '0'); // Two-digit day
        let hours = String(date.getUTCHours()).padStart(2, '0'); // Two-digit hour
        let minutes = String(date.getUTCMinutes()).padStart(2, '0'); // Two-digit minute

        let ampm = hours >= 12 ? 'PM' : 'AM';
        hours = hours % 12 || 12; // Convert 0 to 12-hour format (12 AM)

        return `${year}/${month}/${day}, ${hours}:${minutes} ${ampm}`;
    }
}