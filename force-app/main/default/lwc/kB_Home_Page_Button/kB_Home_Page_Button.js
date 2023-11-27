import { LightningElement } from "lwc";

import knowledgeBaseURL from "@salesforce/label/c.KB_URL";

export default class KB_Home_Page_Button extends LightningElement {
    kB_url = knowledgeBaseURL;

    handleClick(){
        if(this.kB_url !== undefined && this.kB_url !== null){
            window.open(this.kB_url, "_blank");
        }
    }
}