import { LightningElement, api } from "lwc";
import { NavigationMixin } from "lightning/navigation";
import imageUrl from "@salesforce/resourceUrl/Thumbs_Up";

export default class Ri_NewBusinessFlowLandingPage extends NavigationMixin(LightningElement) {
	@api policyId;
	isAddQuotes = false;
	isLaunchRater = false;
	addMore = false;
	imageUrl = imageUrl;
	quoteImageUrl = "https://s3.us-east-1.amazonaws.com/ri.sage-image/new_business/proposal_sample.png"

	handleGoToPolicyPage() {
		window.open(`/${this.policyId}`, "_blank");
	}

	handleAddQuotes() {
		this.isAddQuotes = true;
	}

	handleLaunchRater() {
		this.isLaunchRater = true;
	}

	handleAddMore() {
		this.addMore = true;
	}
}
