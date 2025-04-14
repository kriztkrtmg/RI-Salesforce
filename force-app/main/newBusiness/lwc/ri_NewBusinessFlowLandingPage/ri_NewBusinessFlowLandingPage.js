import { LightningElement, api } from "lwc";
import { NavigationMixin } from "lightning/navigation";
import imageUrl from "@salesforce/resourceUrl/Thumbs_Up";

export default class Ri_NewBusinessFlowLandingPage extends NavigationMixin(LightningElement) {
	@api policyId;
	isAddQuotes = false;
	isLaunchRater = false;
	addMore = false;
	imageUrl = imageUrl;
	exploreMarketsImageUrl = "https://s3.us-east-1.amazonaws.com/ri.sage-image/new_business/explore_markets_sample.png";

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
