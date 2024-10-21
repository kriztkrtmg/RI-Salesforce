import { LightningElement, wire, api } from "lwc";
import getContacts from "@salesforce/apex/RI_InternalTeamContactController.getFilteredContacts";
import { NavigationMixin } from "lightning/navigation";

export default class CarrierContactTable extends NavigationMixin(LightningElement) {
	@api recordId;
	contacts;
	error;

	get cardTitle() {
		const count = this.contacts ? this.contacts.length : 0;
		return `Contacts (${count})`;
	}

	columns = [
		{
			fieldName: "rowNumber",
			type: "number",
			initialWidth: 70
		},
		{
			label: "Contact Name",
			fieldName: "ContactUrl",
			type: "url",
			typeAttributes: {
				label: { fieldName: "Name" },
				target: "_self"
			}
		},
		{ label: "Title", fieldName: "Title", type: "text" },
		{ label: "Email", fieldName: "Email", type: "email" },
		{ label: "Phone", fieldName: "Phone", type: "phone" }
	];

	@wire(getContacts, { recordId: "$recordId" })
	wiredUser({ error, data }) {
		if (data) {
			let index = 1;
			this.contacts = data.map((contact) => ({
				rowNumber: index++,
				ContactUrl: `/lightning/r/${contact.Id}/view`,
				Name: contact.Name,
				Title: contact.Title,
				Email: contact.Email,
				Phone: contact.Phone
			}));
		} else if (error) {
			this.error = error;
		}
	}
}
