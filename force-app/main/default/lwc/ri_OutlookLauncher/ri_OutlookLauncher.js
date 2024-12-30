import { LightningElement, api } from 'lwc';

export default class RIOutlookLauncher extends LightningElement {
    @api subject;
    @api body;
    @api to = [];     
    @api cc = [];     
    @api bcc = [];    

    @api
    launchOutlookEmail() {
        // Fallback mailto implementation
        console.log('@@Launching mailto with subject:', this.subject);
        const subject = encodeURIComponent(this.subject || '');
        const to = this.to.join(',');
        const cc = this.cc.join(',');
        const bcc = this.bcc.join(',');
        
        let mailtoLink = `mailto:${to}?subject=${subject}&body=${this.body}`;
        if (this.cc.length > 0) mailtoLink += `&cc=${cc}`;
        if (this.bcc.length > 0) mailtoLink += `&bcc=${bcc}`;
        
        window.location.href = mailtoLink;
    }
}