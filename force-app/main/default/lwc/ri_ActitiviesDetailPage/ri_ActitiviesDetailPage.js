import { LightningElement, wire, api, track } from "lwc";
import getActivities from "@salesforce/apex/RI_ActivityController.getActivities";
import { refreshApex } from "@salesforce/apex";

export default class ActivityList extends LightningElement {
	@api recordId;
	@track openTasks = [];
	@track closedTasks = [];
	@track openEvents = [];
	@track closedEvents = [];
	@track filteredOpenTasks = [];
	@track filteredOpenEvents = [];
	@track filteredClosedTasks = [];
	@track filteredClosedEvents = [];
	@track searchKeyword = "";
	wiredActivitiesResult;
	isLoading = false;

	taskColumns = [
		{
			type: "action",
			typeAttributes: {
				rowActions: [{ label: "Edit", name: "edit" }]
			}
		},
		{
			label: "Subject",
			fieldName: "TaskUrl",
			type: "url",
			typeAttributes: {
				label: { fieldName: "Subject" },
				tooltip: { fieldName: "Subject" },
				target: "_self"
			},
			initialWidth: 250,
			sortable: true
		},
		{
			label: "Type",
			fieldName: "Type",
			type: "text",
			initialWidth: 100,
			sortable: true,
			tooltip: { fieldName: "Type" }
		},
		{
			label: "Due Date",
			fieldName: "ActivityDate",
			type: "date",
			typeAttributes: { year: "numeric", month: "2-digit", day: "2-digit" },
			initialWidth: 100,
			sortable: true,
			tooltip: { fieldName: "ActivityDate" }
		},
		{
			label: "Status",
			fieldName: "Status",
			type: "text",
			hideDefaultActions: true,
			initialWidth: 100,
			sortable: true,
			tooltip: { fieldName: "Status" }
		},
		{
			label: "Priority",
			fieldName: "Priority",
			type: "text",
			hideDefaultActions: true,
			initialWidth: 100,
			sortable: true,
			tooltip: { fieldName: "Priority" }
		},
		{
			label: "Assigned To",
			fieldName: "AssignedToUrl",
			type: "url",
			typeAttributes: {
				label: { fieldName: "OwnerName" },
				target: "_self",
				tooltip: { fieldName: "OwnerName" }
			},
			initialWidth: 150,
			sortable: true
		},
		{
			label: "Comments",
			fieldName: "Description",
			type: "text",
			initialWidth: 300,
			tooltip: { fieldName: "Description" }
		}
	];

	eventColumns = [
		{
			type: "action",
			typeAttributes: {
				rowActions: [{ label: "Edit", name: "edit" }]
			}
		},
		{
			label: "Subject",
			fieldName: "EventUrl",
			type: "url",
			typeAttributes: {
				label: { fieldName: "Subject" },
				target: "_self",
				tooltip: { fieldName: "Subject" }
			},
			initialWidth: 350,
			sortable: true
		},
		{
			label: "Type",
			fieldName: "Type",
			type: "text",
			initialWidth: 100,
			sortable: true,
			tooltip: { fieldName: "Type" }
		},
		{
			label: "Due Date",
			fieldName: "EndDateTime",
			type: "date",
			typeAttributes: {
				year: "numeric",
				month: "2-digit",
				day: "2-digit",
				tooltip: { fieldName: "EndDateTime" }
			},
			initialWidth: 100,
			sortable: true
		},
		{
			label: "Assigned To",
			fieldName: "AssignedToUrl",
			type: "url",
			typeAttributes: {
				label: { fieldName: "OwnerName" },
				target: "_self",
				tooltip: { fieldName: "OwnerName" }
			},
			initialWidth: 150,
			sortable: true
		},
		{
			label: "Comments",
			fieldName: "Description",
			type: "text",
			initialWidth: 300,
			sortable: true,
			typeAttributes: {
				tooltip: { fieldName: "Description" }
			}
		}
	];

	@wire(getActivities, { recordId: "$recordId" })
	wiredActivities(result) {
		this.wiredActivitiesResult = result;
		const { error, data } = result;

		try {
			if (data) {
				this.isLoading = true;
				let openTasks = [];
				let closedTasks = [];
				let openEvents = [];
				let closedEvents = [];

				// Iterate over the returned activities map
				for (let key in data) {
					if (data.hasOwnProperty(key) && Array.isArray(data[key])) {
						let records = data[key]; // List of Task/Event records

						if (key === "Task") {
							this.mapTasks(records, openTasks, closedTasks);
						} else if (key === "Event") {
							this.mapEvents(records, openEvents, closedEvents);
						}
					}
				}

				// Sorting by CreatedDate (latest first)
				this.openTasks = openTasks.sort((a, b) => new Date(b.CreatedDate) - new Date(a.CreatedDate));
				this.closedTasks = closedTasks.sort((a, b) => new Date(b.CreatedDate) - new Date(a.CreatedDate));
				this.openEvents = openEvents.sort((a, b) => new Date(b.CreatedDate) - new Date(a.CreatedDate));
				this.closedEvents = closedEvents.sort((a, b) => new Date(b.CreatedDate) - new Date(a.CreatedDate));

				console.log("Open Tasks:", this.openTasks.length);
				console.log("Closed Tasks:", this.closedTasks.length);
				console.log("Open Events:", this.openEvents.length);
				console.log("Closed Events:", this.closedEvents.length);

				this.filteredOpenTasks = [...this.openTasks];
				this.filteredClosedTasks = [...this.closedTasks];
				this.filteredOpenEvents = [...this.openEvents];
				this.filteredClosedEvents = [...this.closedEvents];
			} else if (error) {
				console.error("Error fetching activities:", error);
			}
		} catch (err) {
			console.error("An unexpected error occurred:", err);
		} finally {
			this.isLoading = false;
		}
	}

	mapTasks(records, openTasks, closedTasks) {
		records.forEach((task) => {
			if (task && task.Id) {
				const formattedTask = {
					Id: task.Id,
					TaskUrl: `/lightning/r/${task.Id}/view`,
					Subject: task.Subject || "No Subject",
					Description: task.Description || "No Description",
					Status: task.Status || "Unknown",
					WhatId: task.WhatId || null,
					Type: task.Type,
					ActivityDate: task.ActivityDate,
					Priority: task.Priority || "Normal",
					OwnerId: task.OwnerId || null,
					OwnerName: task.Owner ? task.Owner.Name : null,
					AssignedToUrl: task.OwnerId ? `/lightning/r/${task.OwnerId}/view` : null,
					CreatedDate: task.CreatedDate || new Date().toISOString(),
					isClosed: task.Status === "Completed"
				};

				if (formattedTask.isClosed) {
					closedTasks.push(formattedTask);
				} else {
					openTasks.push(formattedTask);
				}
			}
		});
	}

	mapEvents(records, openEvents, closedEvents) {
		records.forEach((event) => {
			if (event && event.Id) {
				const formattedEvent = {
					Id: event.Id,
					EventUrl: `/lightning/r/${event.Id}/view`,
					Subject: event.Subject || "No Subject",
					Type: event.Type,
					Description: event.Description || "No Description",
					EndDateTime: event.EndDateTime || null,
					WhatId: event.WhatId || null,
					OwnerId: event.OwnerId || null,
					OwnerName: event.Owner ? event.Owner.Name : null,
					AssignedToUrl: event.OwnerId ? `/lightning/r/${event.OwnerId}/view` : null,
					CreatedDate: event.CreatedDate || new Date().toISOString(),
					isClosed: event.EndDateTime ? new Date(event.EndDateTime).setHours(0, 0, 0, 0) < new Date().setHours(0, 0, 0, 0) : false
				};

				if (formattedEvent.isClosed) {
					closedEvents.push(formattedEvent);
				} else {
					openEvents.push(formattedEvent);
				}
			}
		});
	}

	handleSearch(event) {
		this.searchKeyword = event.target.value.toLowerCase();
		this.search();
	}

	search() {
		const keyword = this.searchKeyword.toLowerCase();

		const filterItems = (items) => {
			return items.filter((item) =>
				["Subject", "Type", "Description", "Status", "OwnerName"].some(
					(key) => item[key] && item[key].toLowerCase().includes(keyword)
				)
			);
		};

		this.filteredOpenTasks = filterItems(this.openTasks);
		this.filteredClosedTasks = filterItems(this.closedTasks);
		this.filteredOpenEvents = filterItems(this.openEvents);
		this.filteredClosedEvents = filterItems(this.closedEvents);
	}

	handleRefresh() {
		this.searchKeyword = "";
		refreshApex(this.wiredActivitiesResult);
		this.search();
	}

	handleRowAction(event) {
		const actionName = event.detail.action.name;
		const rowId = event.detail.row.Id;

		if (actionName === "edit") {
			window.open(`/lightning/r/${rowId}/edit`, "_blank");
		}
	}
}
