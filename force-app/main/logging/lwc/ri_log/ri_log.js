import { LightningElement, wire, track } from "lwc";
import { getObjectInfo, getPicklistValues } from "lightning/uiObjectInfoApi";
import getAllSObjects from "@salesforce/apex/RI_LoggingController.getAllSObjects";
import fetchLogs from "@salesforce/apex/RI_LoggingController.fetchLogs";
import Action__c from "@salesforce/schema/RI_Log__c.Action__c";
import Status__c from "@salesforce/schema/RI_Log__c.Status__c";
import RI_Log__c from "@salesforce/schema/RI_Log__c";

export default class LogFilterComponent extends LightningElement {
    @track statusOptions = [];
    @track sObjectOptions = [];
    userOptions = [];
    action = "";
    apiPath = "";
    createdById = "";
    lastModifiedById = "";
    ownerId = "";
    recordId = "";
    sObjectType = "";
    status = "";
    user = "";
    logRecordTypeId;
    recordCount = 0;
    hasLogs = false;
    logs = [];
    allLogs = [];
    chunkSize = 10;
    offset = 0;
    isLoading = false;
    @track startDate;
	@track endDate;

    columns = [
        { label: "Action", fieldName: "Action__c" },
        { label: "API Path", fieldName: "API_Path__c" },
        { label: "Created By", fieldName: "CreatedBy_Name" },
        { label: "Last Modified By", fieldName: "LastModifiedBy_Name" },
        { label: "Owner", fieldName: "Owner_Name" },
        { label: "Record ID", fieldName: "Record_ID__c" },
        { label: "SObject Type", fieldName: "SObject_Type__c" },
        { label: "Status", fieldName: "Status__c" },
        { label: "User", fieldName: "User_Name" }
    ];    

    actionPicklistValues = [];
    statusPicklistValues = [];

    selectedActionValue = "";
    selectedStatusValue = "";

    @wire(getObjectInfo, { objectApiName: RI_Log__c })
    results({ error, data }) {
        if (data) {
            this.logRecordTypeId = data.defaultRecordTypeId || null;
        } else if (error) {
            console.error("Error fetching object info:", error);
        }
    }

    @wire(getPicklistValues, { recordTypeId: "$logRecordTypeId", fieldApiName: Action__c })
    actionPicklistValuesHandler({ error, data }) {
        if (data) {
            this.actionOptions = [{ label: "None", value: "" }, ...data.values.map(item => ({ label: item.label, value: item.value }))];
        } else {
            console.error("Error fetching Action picklist values:", error);
        }
    }

    @wire(getPicklistValues, { recordTypeId: "$logRecordTypeId", fieldApiName: Status__c })
    statusPicklistValuesHandler({ error, data }) {
        if (data) {
            this.statusOptions = [{ label: "None", value: "" }, ...data.values.map(item => ({ label: item.label, value: item.value }))];
        } else {
            console.error("Error fetching Status picklist values:", error);
        }
    }

    @wire(getAllSObjects)
    wiredSObjects({ data, error }) {
        if (data) {
            this.sObjectOptions = [{ label: "None", value: "" }, ...data.map(item => ({ label: item, value: item }))];
        } else {
            console.error("Error fetching SObjects:", error);
        }
    }

    handleChange(event) {
        const fieldName = event.target.name;
        if (fieldName) {
            this[fieldName] = event.detail.value || "";
        }
    }

    handleClear() {
        Object.assign(this, {
            action: "",
            apiPath: "",
            createdById: "",
            lastModifiedById: "",
            ownerId: "",
            recordId: "",
            sObjectType: "",
            status: "",
            user: "",
            logs: [],
            allLogs: [],
            offset: 0,
            isLoading: false,
            hasMoreData: false,
            hasLogs: false,
            selectedActionValue: "",
            selectedStatusValue: "",
            recordCount: 0,
            startDate: null,
            endDate: null
        });
    }
    
    searchLogs(resetOffset = true) {
    if (this.isLoading) return;
    this.isLoading = true;

    if (resetOffset) {
        this.offset = 0;
        this.logs = [];
    }

    fetchLogs({
        action: this.action,
        apiPath: this.apiPath,
        createdById: this.createdById,
        lastModifiedById: this.lastModifiedById,
        ownerId: this.ownerId,
        recordId: this.recordId,
        sObjectType: this.sObjectType,
        status: this.status,
        user: this.user,
        startDate: this.startDate,
		endDate: this.endDate,
        offsetValue: this.offset,
        chunkSize: this.chunkSize
    })
    .then((data) => {
        this.recordCount = data.totalCount;
        const newLogs = this.formatLogs(data.logs);
        this.logs = [...this.logs, ...newLogs];
        this.hasMoreData = newLogs.length === this.chunkSize;
        this.hasLogs = this.logs.length > 0;
    })
    .catch(error => {
        console.error("Error fetching logs:", error);
    })
    .finally(() => {
        this.isLoading = false;
    });
}

    
    formatLogs(data) {
        return data.map(log => ({
            ...log,
            CreatedBy_Name: log.CreatedBy?.Name || "",
            LastModifiedBy_Name: log.LastModifiedBy?.Name || "",
            Owner_Name: log.Owner?.Name || "",
            User_Name: log.User__r?.Name || "",
        }));
    }
    
    // Called when the user scrolls to the bottom of the datatable
    loadMoreData(event) {
        if (this.isLoading || !this.hasMoreData) return;
    
        this.offset += this.chunkSize;
        this.searchLogs(false); // Don't reset offset when loading more data
    }
    
    
    
    downloadLogsCSV() {
        const csvData = this.convertToCSV(this.logs);    
        const element = 'data:text/csv;charset=utf-8,' + encodeURIComponent(csvData);
    
        let downloadElement = document.createElement('a');
        downloadElement.href = element;
        downloadElement.target = '_self';
        downloadElement.download = 'logs.csv';
    
        document.body.appendChild(downloadElement);
        downloadElement.click();
        document.body.removeChild(downloadElement);
    }
    
    convertToCSV(data) {
        const header = this.columns.map(col => col.label).join(",");
        const rows = data.map(record => this.columns.map(col => `"${(record[col.fieldName] || "").replace(/"/g, '""')}"`).join(","));
        return [header, ...rows].join("\n");
    }
}
