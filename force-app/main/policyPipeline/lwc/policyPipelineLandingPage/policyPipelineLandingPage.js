import { LightningElement } from 'lwc';
import getPolicyPipelineData from '@salesforce/apex/RI_PolicyPipelineExtractor.getPolicyPipelineData';
import getPolicyPipelineCount from '@salesforce/apex/RI_PolicyPipelineExtractor.getPolicyPipelineCount';

export default class PolicyPipelineLandingPage extends LightningElement {
    policies = [];
    error;
    loading = true;
    pageSize = 10;
    pageNumber = 1;
    totalRecords = 0;
    totalPages = 0;

    connectedCallback() {
        this.init();
    }

    async init() {
        this.loading = true;
        try {
            await  Promise.all([
                this.fetchTotalCount(),
                this.loadData()
            ]);
        } catch (err) {
            this.error = err;
            this.policies = [];
        } finally {
            this.loading = false;
        }
    }

    async fetchTotalCount() {
        const count = await getPolicyPipelineCount();
        this.totalRecords = count;
        this.totalPages = Math.ceil(count / this.pageSize);
    }

    async loadData() {
        const offset = (this.pageNumber - 1) * this.pageSize;
        try {
            const data = await getPolicyPipelineData({
                limitSize: this.pageSize,
                offsetSize: offset
            });    
            this.policies = data.map(policy => {
                return {
                    ...policy,
                    email: policy.VRNA__Account__r?.VRNA__Email__c,
                    phone: policy.VRNA__Account__r?.Phone,
                    accountLink: `/lightning/r/Account/${policy.VRNA__Account__r.Id}/view`,
                    accountName: policy.VRNA__Account__r.Name,
                    policyLink: `/lightning/r/VRNA__Policy__c/${policy.Id}/view`,
                    tag: policy.Tag__c, 
                };
            });
        } catch (error) {
            console.error('Error fetching data:', error); 
        }
    }
    

    async handlePreviousPage() {
        if (this.pageNumber > 1) {
            this.pageNumber--;
            await this.loadData();
        }
    }

    async handleNextPage() {
        if (this.pageNumber < this.totalPages) {
            this.pageNumber++;
            await this.loadData();
        }
    }

    get isPreviousPageDisabled() {
        return this.pageNumber <= 1;
    }

    get isNextPageDisabled() {
        return this.pageNumber >= this.totalPages;
    }
}