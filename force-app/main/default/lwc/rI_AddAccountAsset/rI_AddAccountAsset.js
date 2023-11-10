import { LightningElement, track, wire } from "lwc";
import { loadStyle }                     from 'lightning/platformResourceLoader';
import { CurrentPageReference }          from "lightning/navigation";
import { reduceErrors }                  from "c/baseUtils";
import { ShowToastEvent }                from "lightning/platformShowToastEvent";
import { CloseActionScreenEvent }        from "lightning/actions";
import styleSheet                        from "@salesforce/resourceUrl/CSS_Animations";
import getAssetsFromAccount              from "@salesforce/apex/RI_AddAccountAssetController.getAssets";
import addAssetsToPolicy                 from "@salesforce/apex/RI_AddAccountAssetController.addAssets";

const ERROR_TITLE = "An error has occurred.";
const CHECK_MARK = "utility:check";
const ADD_SIGN = "utility:add";
const BRAND_VARIANT = "brand";
const BORDER_VARIANT = "border";
export default class RI_AddAccountAsset extends LightningElement {
    policyId;
    @track assets = [];
    @track loading;
    selectedAssets = [];
    cols;
    showSpinner = false;

    constructor(){
        super();
        this._initCols();
    }
    connectedCallback(){
        loadStyle(this, styleSheet);
    }

    //required for headless actions
    @wire(CurrentPageReference)
    getPolicyId(cpr){
        if(cpr){
            this.policyId = cpr.state.recordId;
            this.loading = true;
            this.loadAssets();
        }
    }

    loadAssets(){
        getAssetsFromAccount({policyId: this.policyId})
        .then(assetsList => {
            this.assets = assetsList;
            this.originalAssets = assetsList;
            this.loading = false;
        })
        .catch(error => {
            this._showError(error);
        });
    }

    handleSave(){
        this.showSpinner = true;
        if(this.selectedAssets !== undefined && this.selectedAssets !== null){
            addAssetsToPolicy({policyId: this.policyId, assetsJson: JSON.stringify(this.selectedAssets)})
            .then(data => {
                this.dispatchEvent(new CloseActionScreenEvent());
                this.showSpinner = false;
            })
            .catch(error => {
                this._showError(error);
                this.showSpinner  = false;
            })
        }
    }

    handleSearchChanged(event){
        const v = event.target.value;
        if(v.length >= 3){
            let assetsCopy = Object.assign([], this.assets);
            this.assets = assetsCopy.filter((assetData) => assetData.data.toLowerCase().indexOf(v.toLowerCase()) > -1);
        }else{
            this.assets = [...this.originalAssets];
        }
    }

    handleRowAction(event){
        const row = event.detail.row;
        const assetId = row.assetId;
        const assetIndex = this.assets.findIndex(
            element => element.assetId === assetId
        );
        if(assetIndex !== -1){
            const iconName = this.assets[assetIndex].iconName;
            let assetsCopy = Object.assign([], this.assets);
            if(iconName === ADD_SIGN){
                assetsCopy[assetIndex].iconName = CHECK_MARK;
                assetsCopy[assetIndex].buttonVariant = BRAND_VARIANT;
                this.selectedAssets.push(assetsCopy[assetIndex]);
            }else{
                assetsCopy[assetIndex].iconName = ADD_SIGN;
                assetsCopy[assetIndex].buttonVariant = BORDER_VARIANT;
                const selectedAssetIndex = this.selectedAssets.findIndex(
                    element => element.assetId === assetId
                );
                if(selectedAssetIndex !== -1){
                    this.selectedAssets.splice(selectedAssetIndex, 1);
                }
            }
            this.assets = [...assetsCopy];
        }
    }

    _initCols(){
        this.cols = [
            {   
                label: "",
                cellAttributes: {
                    class: "slds-align_absolute-center"
                },
                type: "button-icon", 
                typeAttributes: {  
                    iconName: { fieldName: "iconName" },
                    class:  "slds-align_absolute-center",
                    label: "",
                    name: "addAsset",
                    variant: { fieldName: "buttonVariant" },
                    alternativeText: "Add Asset",
                    disabled: false,
                }
            },
            { label: "Name", fieldName: "name", type: "text" },
            //Removed until column fixed
            //{ label: "Covered?", fieldName: "covered", type: "boolean" },
            { 
                label: "Created/Added", 
                fieldName: "createdDate", 
                type: "date", 
                typeAttributes:{
                    year: "numeric"
                }
            },
            {   
                label: "Asset Type",
                type: "text",
                fieldName: "assetType"
            }
        ];
    }

    _showError(error){
        const reducedError = reduceErrors(error);
        this.dispatchEvent(
            new ShowToastEvent({
                title: ERROR_TITLE,
                message: Array.isArray(reducedError) ? reducedError[0] : reducedError,
                variant: "error",
                mode: "sticky",
                duration: 3000 //3 seconds
            })
        );
    }
}