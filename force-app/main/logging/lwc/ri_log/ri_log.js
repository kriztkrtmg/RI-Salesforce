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
    @track startDate;
    @track endDate;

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
    selectedActionValue = "";
    selectedStatusValue = "";
    
    columns = [
        { label: "Created Date", fieldName: "CreatedDate" },
        { label: "Action", fieldName: "Action__c" },
        { label: "API Path", fieldName: "API_Path__c" },
        { label: "Created By", fieldName: "CreatedBy_Name" },
        { label: "Last Modified By", fieldName: "LastModifiedBy_Name" },
        { label: "Owner", fieldName: "Owner_Name" },
        { label: "Record ID", fieldName: "Record_ID__c" },
        { label: "SObject Type", fieldName: "SObject_Type__c" },
        { label: "Status", fieldName: "Status__c" },
        { label: "User", fieldName: "User_Name" },
        { label: "Policy", fieldName: "Policy__c" },
        { label: "Account", fieldName: "Account__c" },
        { label: "Contact", fieldName: "Contact__c" }
    ];

    @wire(getObjectInfo, { objectApiName: RI_Log__c })
    wiredObjectInfo({ error, data }) {
        if (data) this.logRecordTypeId = data.defaultRecordTypeId || null;
        else if (error) console.error("Error fetching object info:", error);
    }

    @wire(getPicklistValues, { recordTypeId: "$logRecordTypeId", fieldApiName: Action__c })
    wiredActionPicklist({ error, data }) {
        if (data) this.actionOptions = this.createPicklistOptions(data.values);
        else console.error("Error fetching Action picklist values:", error);
    }

    @wire(getPicklistValues, { recordTypeId: "$logRecordTypeId", fieldApiName: Status__c })
    wiredStatusPicklist({ error, data }) {
        if (data) this.statusOptions = this.createPicklistOptions(data.values);
        else console.error("Error fetching Status picklist values:", error);
    }

    @wire(getAllSObjects)
    wiredSObjects({ error, data }) {
        if (data) this.sObjectOptions = this.createSObjectOptions(data);
        else console.error("Error fetching SObjects:", error);
    }

    createPicklistOptions(values) {
        return [{ label: "None", value: "" }, ...values.map(({ label, value }) => ({ label, value }))];
    }

    createSObjectOptions(data) {
        return [{ label: "None", value: "" }, ...data.map((item) => ({ label: item, value: item }))];
    }

    handleChange(event) {
        this[event.target.name] = event.detail.value || "";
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

        fetchLogs(this.createLogRequest(false, true, true))
            .then(({ totalCount, logs }) => {
				this.recordCount = totalCount;
				const newLogs = this.formatLogs(logs);
				this.logs = [...this.logs, ...newLogs];
				this.hasMoreData = newLogs.length === this.chunkSize;
				this.hasLogs = this.logs.length > 0;
            })
            .catch((error) => console.error("Error fetching logs:", error))
            .finally(() => (this.isLoading = false));
    }

    createLogRequest(fetchAll = false, fetchCount = false, fetchWithLimit = false) {
        return {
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
            chunkSize: this.chunkSize,
            fetchAll,
            fetchCount,
            fetchWithLimit
        };
    }

    formatLogs(data) {
        return data.map((log) => ({
            ...log,
            CreatedBy_Name: log.CreatedBy?.Name || "",
            LastModifiedBy_Name: log.LastModifiedBy?.Name || "",
            Owner_Name: log.Owner?.Name || "",
            User_Name: log.User__r?.Name || ""
        }));
    }

    loadMoreData(event) {
		if (this.isLoading || !this.hasMoreData) return;
		this.offset += this.chunkSize;
		this.searchLogs(false);
	}

    downloadLogsCSV() {
        this.allLogs = [];
        fetchLogs(this.createLogRequest(true, false, false))
            .then(({ allLogs }) => {
                this.allLogs = this.formatLogs(allLogs);
                this.triggerCSVDownload(this.convertToCSV(this.allLogs));
            })
            .catch((error) => console.error("Error fetching logs:", error));
    }

    convertToCSV(data) {
        const header = this.columns.map(({ label }) => label).join(",");
        const rows = data.map((record) => this.columns.map(({ fieldName }) => `"${(record[fieldName] || "").replace(/"/g, '""')}"`).join(","));
        return [header, ...rows].join("\n");
    }

    triggerCSVDownload(csvData) {
        const element = document.createElement("a");
        element.href = "data:text/csv;charset=utf-8," + encodeURIComponent(csvData);
        element.target = "_self";
        element.download = "logs.csv";
        document.body.appendChild(element);
        element.click();
        document.body.removeChild(element);
    }
}
