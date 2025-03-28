import { LightningElement, api } from "lwc";
import { NavigationMixin } from "lightning/navigation";
import imageUrl from "@salesforce/resourceUrl/Thumbs_Up";

export default class Ri_NewBusinessFlowOutreachLandingPage extends NavigationMixin(LightningElement) {
	@api policyId;
	imageUrl = imageUrl;
	exploreMarketsImageUrl = "https://s3.us-east-1.amazonaws.com/ri.sage-image/new_business/explore_markets_sample.png";
	@api email;
	@api policyType;

	handleGoToPolicyPage() {
		window.open(`/${this.policyId}`, "_blank");
	}

	handleGoToTaskCreatePage() {
		// Construct the URL for Lightning
		const taskCreateUrl = `/lightning/o/Task/new?&recordTypeId=012Hn000000ZBDpIAO&defaultFieldValues=WhatId=${this.policyId}`;
	
		// Open the URL in a new tab
		window.open(taskCreateUrl, "_blank");
	}
}
